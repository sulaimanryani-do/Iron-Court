extends RefCounted
## Optional low-latency transport for peers already in an online room.
## No addresses are sent to the relay. Discovery covers only the local LAN.
const PORT=39682
const Transport=preload("res://relay.gd")
var codec=Transport.new()
var sock=PacketPeerUDP.new()
var owner=false
var peers={}
var enabled=false
var next_probe=0.0
var tries=0
var next_beat=0.0
var rtt=0
var frames_in=0
var frames_out=0
var now=0.0
func start(link,host):
	owner=host
	codec.mine=link.peer_id
	codec.set_keys("local-v1:"+link.key)
	if sock.bind(PORT if owner else 0,"0.0.0.0")!=OK:return
	enabled=true
	if not owner:sock.set_broadcast_enabled(true)
func active(token):
	return enabled and peers.has(token) and now-peers[token].ack<0.82
func send_to(ip,port,token,body):
	codec.sequence+=1
	var data=codec.seal([codec.mine,token,codec.sequence,body])
	if data.size()>1376 or sock.set_dest_address(ip,port)!=OK:return false
	return sock.put_packet(data)==OK
func send_frame(token,pkt,round_id):
	if not active(token):return false
	var peer=peers[token]
	if not send_to(peer.ip,peer.port,token,["frame",round_id,pkt]):return false
	frames_out+=1
	return true
func poll(age,members,round_id):
	now=age
	var result=[]
	if not enabled:return result
	if not owner and not active("host") and now>=next_probe and tries<5:
		next_probe=now+1.25
		tries+=1
		send_to("255.255.255.255",PORT,"host",["find",Time.get_ticks_msec()])
	for count in mini(96,sock.get_available_packet_count()):
		var raw=sock.get_packet()
		if raw.size()>1376:continue
		var msg=codec.unpack(raw)
		if msg.is_empty():continue
		var token=msg[0]
		if owner and not members.has(token):continue
		var body=msg[1]
		var ip=sock.get_packet_ip()
		var port=sock.get_packet_port()
		if body.size()==2 and body[1] is float and body[0] in ["find","beat","pong"]:
			if body[0]=="find" and not owner:continue
			if not peers.has(token):
				peers[token]={"ip":ip,"port":port,"ack":-10.0,"seen":now}
			var peer=peers[token]
			if peer.ip!=ip or peer.port!=port:continue
			peer.seen=now
			if body[0]=="pong":
				var latency=Time.get_ticks_msec()-int(body[1])
				if latency>=0 and latency<250:
					peer.ack=now
					rtt=latency
			else:
				send_to(ip,port,token,["pong",body[1]])
		elif body.size()==3 and body[0]=="frame" and body[1]==round_id and body[2] is Array and body[2] and peers.has(token):
			var peer=peers[token]
			if peer.ip!=ip or peer.port!=port or now-peer.seen>1:continue
			if body[2][0]!=("i" if owner else "s"):continue
			frames_in+=1
			result.append([token,body[2]])
	if now>=next_beat:
		next_beat=now+0.24
		for token in peers.keys():
			var peer=peers[token]
			if (owner and not members.has(token)) or now-peer.seen>2.0:
				peers.erase(token)
				continue
			send_to(peer.ip,peer.port,token,["beat",Time.get_ticks_msec()])
	return result
func close():
	if enabled:sock.close()
	enabled=false
	peers.clear()
