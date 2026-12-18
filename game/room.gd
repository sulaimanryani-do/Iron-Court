extends RefCounted
## Game host owns simulation. The optional loopback listener is for tests only.
const Battle=preload("res://battle.gd")
const Link=preload("res://routes.gd")
const PROTOCOL=10
var confirmed_result={}
var motion=preload("res://net_motion.gd").new()
var local_path
var snapshot_no=0
var last_snapshot=-1
var prefer_local=true
var last_remote_time=0.0
var remote_frames=0
var longest_gap=0.0
signal changed
signal dropped(note)
signal notice(note)
var sim=Battle.new()
var listener=TCPServer.new()
var people=[]
var client:WebSocketPeer
var slot=0
var role="offline"
var passcode=""
var code=""
var link
var revision=0
var serial=0
var outbox={}
var delivered={}
var flood={}
signal chat(slot,kind,content)
var age=0.0
var tx=0.0
var alarm=0.0
var last_connect=0.0
var guest_name=""
var guest_skin=0
var joined=false
var sent=false
var last_state=""
var pending=0
var delay=0.0
var ping=0
var closed=false
var port=0
var failed=false

func host(tag,skin,map_id,online=false,test_only=false):
	sim.add(0,tag,skin)
	sim.board=map_id
	joined=true
	if not online:return ""
	role="host"
	if test_only:
		passcode=Crypto.new().generate_random_bytes(16).hex_encode()
		if listener.listen(0,"127.0.0.1")!=OK:return "Cannot start game listener"
		port=listener.get_local_port()
		code="loop-"+str(port)+"."+passcode
		return ""
	passcode=Link.new_key()
	link=Link.new()
	link.open_room(passcode,true)
	return ""
func join(phrase,tag,skin,test_only=false):
	guest_name=tag
	guest_skin=skin
	code=phrase.strip_edges().to_lower()
	role="guest"
	slot=-1
	if test_only:
		var bits=code.split(".")
		if bits.size()!=2 or not bits[0].begins_with("loop-"):return "Invalid test code"
		passcode=bits[1]
		client=socket()
		if client.connect_to_url("ws://127.0.0.1:"+bits[0].trim_prefix("loop-")+"/court")!=OK:return "Could not connect to room"
		return ""
	if code.begins_with("ic4-") or code.begins_with("ic5-"):return "Old invite. Everyone needs V13."
	passcode=Link.clean(phrase)
	if not passcode:return "Enter the 8-character code."
	code=Link.pretty(passcode)
	link=Link.new()
	link.open_room(passcode,false)
	return ""
func channel():
	return str(sim.round_no)+("L" if sim.state=="lobby" else "M")
func reconnecting():
	return link!=null and joined and (not link.online or (role=="guest" and link.selected<0))
func direct():
	return local_path!=null and local_path.active("host")
func poll_local():
	if not joined or not prefer_local or not link or not link.online:return
	if not local_path:
		if role=="host" and people.is_empty():return
		local_path=preload("res://local_path.gd").new()
		local_path.start(link,role=="host")
	for msg in local_path.poll(age,link.via,sim.round_no):
		if role=="guest":server_packet(msg[1])
		else:
			for c in people:
				if c.w==msg[0]:
					receive(c,msg[1])
					break
func valid_chat(kind,v):
	if kind==0:return v is String and v.length()<=110 and not v.strip_edges().is_empty()
	if kind==1:return integer(v) and int(v) in range(6)
	if kind==2:return v is String and v.length()==640 and RegEx.create_from_string("^[A-Za-z0-9+/]+$").search(v)!=null
	return false
func talk(kind,content):
	if not joined or closed or not valid_chat(kind,content):return
	if role=="guest":
		var line=["talk",channel(),kind,content]
		if link and kind!=2:deliver(line)
		else:send(client,line)
	else:route(slot,kind,content)
func route(s,k,v):
	if not valid_chat(k,v) or sim.index_for(s)<0:return
	var id=s*4+k
	if k!=2 and flood.get(id,0)>age:return
	flood[id]=age+[0.24,1.3,0.0][k]
	if k==0:v=v.strip_escapes().strip_edges()
	if k==1:v=int(v)
	if role=="host":
		var line=["talk",channel(),s,k,v]
		if link and k!=2:deliver(line)
		else:broadcast(line)
	chat.emit(s,k,v)
# Only discrete messages get receipts. Voice frames and movement must stay live.
func deliver(payload):
	var targets=["host"] if role=="guest" else link.via.keys()
	if not targets:return
	serial+=1
	var frame=["msg",serial,channel(),payload]
	if outbox.size()>=64:outbox.erase(outbox.keys().front())
	outbox[serial]={"targets":targets,"frame":frame,"next":age+0.42,"expires":age+5.0}
	link.publish_redundant("host" if role=="guest" else "*",frame)
func resend():
	for id in outbox.keys():
		var item=outbox[id]
		if item.frame[2]!=channel() or age>item.expires or item.targets.is_empty():
			outbox.erase(id)
		elif age>=item.next:
			item.next=age+0.58
			for token in item.targets:link.publish_redundant(token,item.frame)
func read_message(token,p):
	if p[0]=="ack":
		if p.size()==2 and integer(p[1]) and outbox.has(int(p[1])):
			outbox[int(p[1])].targets.erase(token)
		return []
	if p[0]!="msg":return p
	if p.size()!=4 or not integer(p[1]) or p[2]!=channel() or p[3] is not Array or p[3].is_empty():return []
	if p[3][0] not in ["talk","c"]:return []
	var id=int(p[1])
	link.publish_redundant(token,["ack",id])
	if not delivered.has(token):delivered[token]=[]
	var log_ids=delivered[token]
	if id in log_ids:return []
	if log_ids.size()>=64:log_ids.pop_front()
	log_ids.append(id)
	return p[3]
func socket():
	var w=WebSocketPeer.new()
	w.max_queued_packets=96
	w.inbound_buffer_size=131072
	w.outbound_buffer_size=131072
	w.heartbeat_interval=5.0
	return w
func poll_relay():
	link.poll(age)
	if link.failed:
		abort("Relay unavailable. Check your connection.")
		return
	if role=="host" and code.is_empty() and link.online:
		code=Link.pretty(passcode)
		changed.emit()
	for mail in link.inbox:
		if role=="guest":guest_message(mail[1],mail[2])
		else:host_message(mail[0],mail[1],mail[2])
		if closed:return
	resend()
	if role=="guest":
		if link.selected>=0 and age-last_connect>4.5:link.seek()
		if link.selected<0:
			link.request_seat(age,["h",PROTOCOL,"",guest_name,guest_skin])
			if (joined and age-last_connect>27) or (not joined and link.first_ready>=0 and age-link.first_ready>19):
				abort("No response from host. Check the code or retry.")
		elif age>=alarm:
			alarm=age+1.6
			send(null,["p",int(1000*age),channel(),revision])
		return
	for c in people.duplicate():
		if age-c.time>32 or c.slot<0:
			people.erase(c)
			link.via.erase(c.w)
			delivered.erase(c.w)
			if c.slot>=0:
				sim.leave(c.slot)
				sync_room()
func guest_message(p,path):
	# Results, snapshots and reliable messages can arrive on the standby path.
	# Only the selected service controls admission, ping and disconnection.
	if link.selected>=0 and link.selected!=path and p[0] not in ["s","msg","ack"]:return
	if p[0]=="bye":
		abort("Room closed, unavailable or full.")
		return
	if link.selected<0:
		# The seat ID and roster are a single reply. A dropped reply is safe to retry.
		if p[0]!="welcome" or p.size()!=3 or not integer(p[1]) or p[2] is not Array:return
		if p[1]<1 or p[1]>5 or (joined and int(p[1])!=slot):return
		slot=int(p[1])
		if not accept_room(p[2]):
			abort("Invalid room data")
			return
		link.selected=path
		last_connect=age
		alarm=age+1.6
		send(null,["p",int(1000*age),channel(),revision])
		return
	var msg=read_message("host",p)
	if msg and msg[0]!="welcome":server_packet(msg)
func host_message(token,item,path):
	var c=null
	for other in people:
		if other.w==token:
			c=other
			break
	if item[0]=="h":
		if item.size()!=5 or not integer(item[1]) or int(item[1])!=PROTOCOL or item[2]!="" or item[3] is not String or not integer(item[4]):
			link.send_on(path,token,["bye"])
			return
		var added=c==null
		if added:
			var place=1
			while sim.index_for(place)!=-1:place+=1
			if not sim.add(place,item[3],clampi(int(item[4]),0,5)):
				link.send_on(path,token,["bye"])
				return
			c={"w":token,"slot":place,"time":age,"count":0,"limit":age+1}
			people.append(c)
			link.via[token]=path
		c.time=age
		if added:sync_room()
		link.send_on(path,token,["welcome",c.slot,room_packet()])
		return
	if not c:return
	if age>c.limit:
		c.limit=age+1
		c.count=0
	c.count+=1
	if c.count>95:return
	# Only a confirmation (never a second hello) can change the return route.
	if item[0]=="p" and item.size()==4 and integer(item[1]) and item[2] is String and integer(item[3]):
		c.time=age
		link.via[token]=path
		link.send_on(path,token,["p",item[1]])
		if item[2]!=channel() or item[3]!=revision:link.send_on(path,token,room_packet())
		return
	if link.via.get(token,-1)!=path and item[0] not in ["msg","ack","i"]:return
	if item[0]=="bye":c.time=-100
	else:
		var msg=read_message(token,item)
		if msg:receive(c,msg)
func abort(reason):
	if failed:return
	failed=true
	stop()
	dropped.emit(reason)
func stop():
	if closed:return
	closed=true
	if local_path:local_path.close()
	if link:
		link.publish("*" if role=="host" else "host",["bye"])
		link.close()
		people.clear()
		return
	if listener.is_listening():listener.stop()
	for p in people:p.w.close()
	people.clear()
	if client:client.close()
func send(w,p):
	if link:
		link.publish("host" if role=="guest" else w,p)
		return
	if w and w.get_ready_state()==WebSocketPeer.STATE_OPEN and w.get_current_outbound_buffered_amount()<90000:w.send_text(JSON.stringify(p))
func broadcast(p):
	if link:
		if people:link.publish("*",p)
		return
	for c in people:
		if c.slot>=0:send(c.w,p)
func room_packet():
	return ["r",sim.roster,sim.teams,sim.board,sim.round_no,sim.state!="lobby",sim.shuffle,revision,sim.layout_seed]
func sync_room():
	if role=="host":
		revision+=1
		broadcast(room_packet())
	changed.emit()
func select(skin=-1,side=-1):
	if role=="guest":
		if link:deliver(["c",skin,side])
		else:send(client,["c",skin,side])
		return
	choice(slot,skin,side)
func choice(s,k,b):
	var i=sim.index_for(s)
	if i<0 or sim.state!="lobby":return
	if k!=-1:sim.pick(s,k)
	if b>=0 and b<6 and sim.teams:sim.roster[i].side=b
	sync_room()
func start():
	if role=="guest":return false
	if sim.shuffle:sim.randomize_skins()
	if not sim.begin_round():return false
	sync_room()
	return true
func back_to_room():
	if role=="guest":return
	sim.reset_room()
	sync_room()
func feed(axis,guard,code_in=0):
	if role=="guest":
		if sim.state!="fight":return
		var packet=motion.input(sim,axis,guard,code_in,delay<=0)
		if packet:
			delay=(0.0332 if direct() else 0.0499) if (axis.length_squared()>0.0 or guard or motion.action) else 0.1499
			if not direct() or not local_path.send_frame("host",packet,sim.round_no):
				if link and code_in!=0:link.publish_redundant("host",packet)
				else:send(client,packet)
	else:sim.command(slot,axis,guard,code_in)
func publish_snapshot():
	snapshot_no+=1
	var packet=sim.pack_state()
	packet.append(sim.round_no)
	packet.append(snapshot_no)
	# Deliver the authoritative result repeatedly until the host resets the room.
	if sim.state=="result":packet.append(sim.match_result())
	if not link:
		broadcast(packet)
		return
	if sim.state!="fight":
		if people:link.publish_redundant("*",packet)
		return
	var required={}
	for c in people:
		if not local_path or not local_path.send_frame(c.w,packet,sim.round_no):
			required[link.via.get(c.w,-1)]=true
	if required.is_empty():return
	# One standby update per four host ticks covers stalls without duplicating
	# the entire stream or adding relay traffic to a fully local fight.
	if snapshot_no%4==0:link.publish_redundant("*",packet)
	else:
		for path in required:link.send_on(path,"*",packet)
func update(d):
	if closed:return
	age+=d
	delay-=d
	if role=="guest":
		if sim.state=="fight":motion.advance(d)
		elif sim.state in ["intro","result"]:sim.timer+=d
	if link:
		poll_relay()
		if not closed:poll_local()
		if closed or role=="guest":return
	elif role=="host":poll_host()
	elif role=="guest":
		poll_guest()
		return
	sim.tick(d)
	tx-=d
	if role=="host" and sim.state!="lobby" and (tx<=0 or last_state!=sim.state):
		tx=(0.05 if sim.state=="fight" else (0.125 if sim.state=="intro" else 0.45))-0.00001
		last_state=sim.state
		publish_snapshot()
func read(w):
	var bytes=w.get_packet()
	if bytes.size()>6144 or not w.was_string_packet():return []
	var obj=JSON.parse_string(bytes.get_string_from_utf8())
	if obj is Array and obj.size() and obj[0] is String:return obj
	return []
func integer(n):
	return typeof(n) in [TYPE_INT,TYPE_FLOAT] and is_finite(n) and absf(n)<1000000000
func poll_host():
	if listener.is_connection_available():
		var stream=listener.take_connection()
		if stream and people.size()<14:
			if "--relay-check" in OS.get_cmdline_user_args():print("Game listener received a stream")
			stream.set_no_delay(true)
			var w=socket()
			if w.accept_stream(stream)==OK:people.append({"w":w,"slot":-1,"time":age,"limit":age+1,"count":0})
	for c in people.duplicate():
		var w=c.w
		w.poll()
		if age>c.limit:
			c.limit=age+1.0
			c.count=0
		if w.get_ready_state()==WebSocketPeer.STATE_OPEN:
			while w.get_available_packet_count()>0:
				c.count+=1
				var p=read(w)
				if c.count>128 or p.is_empty():
					w.close(1008,"Invalid data")
					break
				receive(c,p)
				if w.get_ready_state()!=WebSocketPeer.STATE_OPEN:break
		if w.get_ready_state()==WebSocketPeer.STATE_CLOSED or (c.slot<0 and age-c.time>6.0) or (c.slot>=0 and age-c.time>16):
			people.erase(c)
			if c.slot>=0:
				sim.leave(c.slot)
				sync_room()
func receive(c,p):
	var w=c.w
	c.time=age
	if c.slot<0:
		if p.size()!=5 or p[0]!="h" or not integer(p[1]) or int(p[1])!=PROTOCOL or p[2]!=passcode or p[3] is not String or not integer(p[4]):
			w.close(1008,"Check code or version")
			return
		var place=1
		while sim.index_for(place)!=-1:place+=1
		if not sim.add(place,p[3],clampi(int(p[4]),0,5)):
			w.close(1008,"Room full or match started")
			return
		c.slot=place
		send(w,["ok",place])
		sync_room()
		return
	if p[0]=="i" and p.size()==8 and sim.state=="fight" and p[7]==sim.round_no:
		if not integer(p[1]) or not integer(p[2]) or p[3] is not bool or not integer(p[4]) or not integer(p[5]) or not integer(p[6]):return
		var i=sim.index_for(c.slot)
		if i<0:return
		var f=sim.fighters[i]
		if p[5]<=f.net_tick:return
		f.net_tick=int(p[5])
		var action=0
		if p[4]!=0 and p[6]>f.net_action and p[6]<=p[5]:
			action=int(p[4])
			f.net_action=int(p[6])
		sim.command(c.slot,Vector2(p[1],p[2]),p[3],action)
	elif p[0]=="talk" and p.size()==4 and p[1]==channel() and integer(p[2]):
		route(c.slot,int(p[2]),p[3])
	elif p[0]=="c" and p.size()==3 and integer(p[1]) and integer(p[2]):
		choice(c.slot,int(p[1]),int(p[2]))
	elif p[0]=="p" and p.size()==2 and integer(p[1]):send(w,p)

func poll_guest():
	client.poll()
	if client.get_ready_state()==WebSocketPeer.STATE_OPEN:
		if not sent:
			sent=true
			client.set_no_delay(true)
			send(client,["h",PROTOCOL,passcode,guest_name,guest_skin])
		if age>=alarm:
			alarm=age+2.0
			send(client,["p",int(1000*age)])
		while client.get_available_packet_count()>0:
			var p=read(client)
			if p.is_empty():continue
			server_packet(p)
			if closed:return
	if client.get_ready_state()==WebSocketPeer.STATE_CLOSED or age-last_connect>16:
		if "--relay-check" in OS.get_cmdline_user_args():print("State ",client.get_ready_state()," sent hello: ",sent," joined: ",joined)
		var note="Room unavailable. Check the code or retry."
		if client.get_ready_state()==WebSocketPeer.STATE_CLOSED and client.get_close_reason() in ["Room full or match started","Check code or version"]:
			note=client.get_close_reason()
		abort(note)
func accept_room(p):
	if p.size()!=9 or not integer(p[7]) or p[6] is not bool or p[1] is not Array or p[1].size()>6 or p[2] is not bool or not integer(p[3]) or not integer(p[4]) or p[5] is not bool:return false
	if not integer(p[8]) or p[8]!=int(p[8]) or (p[5] and p[8]<1):return false
	if joined and int(p[7])<revision:return true
	var seen=[]
	var rows=[]
	for r in p[1]:
		if r is not Dictionary or not r.has_all(["slot","tag","skin","side","bot","connected"]):return false
		if not integer(r.slot) or not integer(r.skin) or not integer(r.side) or r.bot is not bool or r.connected is not bool or r.tag is not String:return false
		if int(r.skin) in seen or int(r.skin) not in range(6) or int(r.side) not in range(6):return false
		seen.append(int(r.skin))
		rows.append({"slot":int(r.slot),"tag":sim.clean_tag(r.tag),"skin":int(r.skin),"side":int(r.side),"bot":r.bot,"connected":r.connected,"taken":r.get("taken",false)==true})
	sim.roster=rows
	sim.teams=p[2]
	sim.shuffle=p[6]
	sim.board=clampi(int(p[3]),0,5)
	if sim.index_for(slot)<0:return false
	if p[5]:
		if sim.state=="lobby" or sim.round_no!=int(p[4]):
			sim.state="lobby"
			sim.round_no=int(p[4])-1
			confirmed_result={}
			if not sim.begin_round(int(p[8])):return false
	else:
		confirmed_result={}
		sim.state="lobby"
		sim.fighters=[]
	sim.round_no=int(p[4])
	revision=int(p[7])
	joined=true
	changed.emit()
	return true
func server_packet(p):
	last_connect=age
	if p[0]=="ok" and p.size()==2 and integer(p[1]):
		slot=int(p[1])
	elif p[0]=="talk" and p.size()==5 and p[1]==channel() and integer(p[2]) and integer(p[3]) and sim.index_for(int(p[2]))>=0:
		if valid_chat(int(p[3]),p[4]):chat.emit(int(p[2]),int(p[3]),p[4])
	elif p[0]=="r" and slot>=0:
		if not accept_room(p):
			abort("Invalid room data")
			return
	elif p[0]=="s" and joined and p.size() in [8,9] and integer(p[2]) and integer(p[3]) and integer(p[5]) and integer(p[7]):
		if sim.state=="lobby" or p[6]!=sim.round_no or p[7]<=last_snapshot:return
		if p[1]=="result":
			if p.size()!=9 or p[8] is not Dictionary or not p[8].has_all(["round","side","winners"]):return
			if p[8].round!=sim.round_no or p[8].winners is not Array or p[8].winners.size()>6:return
		last_snapshot=int(p[7])
		sim.apply_state(p.slice(0,6))
		if sim.state=="result" and p[1]=="result":
			var expected=sim.match_result()
			# JSON decodes numbers as floats. Compare seat values, not array types.
			if expected.side!=p[8].side or expected.winners.size()!=p[8].winners.size():return
			for j in expected.winners.size():
				if not integer(p[8].winners[j]) or expected.winners[j]!=p[8].winners[j]:return
			confirmed_result=expected
		if sim.state=="fight":
			if last_remote_time>0:longest_gap=maxf(longest_gap,age-last_remote_time)
			last_remote_time=age
			remote_frames+=1
			motion.snapshot(sim,sim.index_for(slot))
		else:last_remote_time=0
	elif p[0]=="p" and p.size()==2 and integer(p[1]):ping=maxi(0,int(age*1000)-int(p[1]))
