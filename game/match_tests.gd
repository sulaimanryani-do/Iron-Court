extends SceneTree
const Room=preload("res://room.gd")
const Battle=preload("res://battle.gd")
var failures=0
var checks=0
var host=Room.new()
var guests=[]
var voices=[]
var calls=[]
var chats=[]
var internet=false
var why=""
var observed={}
var returned={}
func _initialize():
	internet="--relay-check" in OS.get_cmdline_user_args()
	host.prefer_local=false
	call_deferred("main")
func check(v,note):
	checks+=1
	if not v:
		failures+=1
		printerr("FAIL  ",note)
func shutdown():
	for g in guests:g.stop()
	host.stop()
	print("Completed ",checks," checks, ",failures," failures.")
	quit(1 if failures>0 else 0)
func tick(ms):
	var start=Time.get_ticks_msec()
	var last=Time.get_ticks_usec()
	while Time.get_ticks_msec()-start<ms:
		var now=Time.get_ticks_usec()
		var dt=clampf((now-last)*0.000001,0.001,0.05)
		last=now
		host.update(dt)
		for f in host.sim.fighters:
			if f.lock==7 and f.energy<100:observed[f.id]=true
		for g in guests:
			g.update(dt)
			if g.sim.state=="fight" and g.sim.index_for(g.slot)>=0:
				var own=g.sim.fighters[g.sim.index_for(g.slot)]
				if own.motion==7 and own.energy<100:returned[own.id]=true
		await create_timer(0.004).timeout
func main():
	for teams in [[0,1],[0,1,2],[0,0,1,1],[0,0,1,1,2,2],[0,0,0,1,1,1],[0,1,1,1,1,1],[0,0,1,1,1,1],[0,1,1,1],[0,1,1,1,1],[0,1,2,3,4,5]]:
		var sim=Battle.new()
		sim.teams=teams.count(0)+teams.count(1)>2
		for i in teams.size():
			sim.add(i,"Bot "+str(i),i,true)
			sim.roster[i].side=teams[i]
		check(sim.begin_round(917+checks),"start "+str(teams))
		check(sim.fighters.size()==teams.size(),"slots")
		sim.tick(sim.INTRO*teams.size()+sim.GROUP+sim.COUNTDOWN+0.01)
		for j in 10800:
			sim.tick(1.0/60)
			if sim.state=="result":break
		check(sim.state=="result" and sim.champion>=0,"winner "+str(teams))
		for i in sim.fighters.size():
			if sim.fighters[i].hp>0:check(teams[i]==teams[sim.champion],"last survivor")
	var all=Battle.new()
	for i in 6:
		all.add(i,"one "+str(i),i)
	check(all.pick(0,4),"claim Arab kit")
	check(not all.pick(2,4),"duplicate blocked")
	check(all.pick(0,-2) and all.pick(2,4),"release then claim")
	for n in 40:
		all.randomize_skins()
		var used=[]
		for p in all.roster:
			check(p.skin not in used,"unique random")
			used.append(p.skin)
	var bad=Battle.new()
	bad.teams=true
	bad.add(0,"ONE",0)
	bad.add(1,"TWO",0)
	bad.roster[1].side=0
	check(not bad.begin_round(),"reject one team")
	check(bad.roster[1].skin!=bad.roster[0].skin,"resolve duplicate")
	print("Simulation done")
	host.dropped.connect(func(m):why=m)
	var err=host.host("TestHost",0,3,true,not internet)
	check(err.is_empty(),"listen "+err)
	if err:shutdown();return
	var until=Time.get_ticks_msec()+54000
	while host.code.is_empty() and not host.closed and Time.get_ticks_msec()<until:await tick(60)
	if host.code.is_empty():
		check(false,"relay startup "+why)
		shutdown()
		return
	print("Endpoint ready")
	if internet:
		check(host.code.length()==9 and host.code[4]=="-","short invite")
		check(Room.Link.clean(host.code.to_lower().replace("-"," "))==host.passcode,"case and spaces")
		check(Room.Link.clean(host.code+"Q").is_empty(),"malformed invite")
	for i in (1 if internet and "--six" not in OS.get_cmdline_user_args() else 5):
		var g=Room.new()
		g.prefer_local=false
		guests.append(g)
		g.dropped.connect(func(msg):why=msg)
		g.chat.connect(func(s,k,val):
			if k==0:chats.append(val)
			if k==1:calls.append(int(val))
			if k==2:voices.append(val))
		var invite=host.code.to_lower().replace("-","") if internet and i%2==0 else host.code
		check(g.join(invite,"Player"+str(i+1),i+1,not internet).is_empty(),"client init")
	until=Time.get_ticks_msec()+32000
	while guests.any(func(x):return not x.joined and not x.closed) and Time.get_ticks_msec()<until:await tick(40)
	await tick(900 if internet else 300)
	check(host.sim.roster.size()==guests.size()+1,"admission "+why)
	if host.sim.roster.size()!=guests.size()+1:shutdown();return
	for g in guests:
		if internet:print("Seat ",g.slot," via ",g.link.selected," roster ",g.sim.roster.size()," revision ",g.revision,"/",host.revision)
		check(g.sim.roster.size()==guests.size()+1,"roster")
	var radio=preload("res://voice.gd").new()
	var frames=PackedVector2Array()
	for i in 2646:frames.append(Vector2.ONE*sin(i*0.063)*0.18)
	var pcm=radio.encode(frames)
	radio.free()
	guests[0].talk(0,"Test سلام 你好")
	guests[0].talk(1,3)
	guests[0].talk(2,pcm)
	await tick(1700 if internet else 250)
	check(chats.count("Test سلام 你好")==guests.size(),"text relay")
	check(calls.count(3)==guests.size(),"voice line relay")
	check(voices.count(pcm)==guests.size(),"synthetic voice round trip")
	print("Received chat / calls / synthetic voice ",chats.size()," / ",calls.size()," / ",voices.size())
	host.sim.set_teams(true,3)
	host.sync_room()
	await tick(380)
	guests[0].select(-1,4)
	await tick(1000 if internet else 480)
	check(host.sim.roster[host.sim.index_for(guests[0].slot)].side==4,"choose side")
	check(host.start(),"host launch")
	await tick(980 if internet else 680)
	for g in guests:
		check(g.sim.state=="intro","intro replicated")
		check(g.sim.layout_seed==host.sim.layout_seed and g.sim.start_angle==host.sim.start_angle and g.sim.start_radius==host.sim.start_radius,"identical generated board")
	host.sim.timer=host.sim.INTRO*host.sim.roster.size()+5
	await tick(1250 if internet else 630)
	guests[0].talk(0,"In game")
	for g in guests:
		check(g.sim.state=="fight","fight replicated")
		g.feed(Vector2.RIGHT,false,7)
	await tick(1650 if internet else 680)
	for g in guests:
		var id=g.sim.roster[g.sim.index_for(g.slot)].skin
		check(observed.has(id),"host received action "+str(id))
		check(returned.has(id),"action returned to guest "+str(id))
	check(chats.count("In game")==guests.size(),"match chat "+str(chats.count("In game")))
	print("Actions on host ", observed.keys(), " / returned ",returned.keys())
	for i in range(1,host.sim.fighters.size()):host.sim.fighters[i].hp=0
	await tick(1300 if internet else 640)
	for g in guests:
		check(g.sim.state=="result" and g.sim.champion==0,"result")
		check(g.confirmed_result==host.sim.match_result(),"host result with winning seats")
	host.back_to_room()
	await tick(1100 if internet else 500)
	for g in guests:check(g.sim.state=="lobby" and g.confirmed_result.is_empty(),"return")
	guests[0].stop()
	await tick(1040 if internet else 540)
	check(host.sim.roster.size()==guests.size(),"disconnect")
	print("Guest round trip (ms) ",guests[0].ping)
	print("Secure relay check" if internet else "Six WebSocket peers on loopback")
	shutdown()
