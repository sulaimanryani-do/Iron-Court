extends "res://sparring.gd"
## Authoritative world. Clients submit axes and actions, never position or damage.
const MAX_PLAYERS=6
const INTRO=2.2
const GROUP=1.0
const COUNTDOWN=3.0
const BOT_NAMES=["Cassian","Liv","Arash","Cedric","Amir","Irene"]
const BRIEF=3.5
var shuffle=false
var teams=false
var state="lobby"
var roster=[]
var champion=-1
var timer=0.0
var board=0
var round_no=0
var message=""
var random=RandomNumberGenerator.new()
const Tactics=preload("res://tactics.gd")
var layout_seed=0
var start_angle=0.0
var start_radius=0.0

# Draw only from a shared round seed. Bot decision rolls use a separate stream.
func generate_board(key):
	layout_seed=key
	var layout=RandomNumberGenerator.new()
	layout.seed=key
	start_angle=layout.randf_range(0,TAU)
	start_radius=layout.randf_range(4.3,5.1)
var trail=0
func capacity():
	return MAX_PLAYERS
func index_for(slot):
	for i in roster.size():
		if roster[i].slot==slot:return i
	return -1
func free_skin(want,ignore=-1):
	for offset in 6:
		var k=posmod(want+offset,6)
		var vacant=true
		for p in roster:
			if p.slot!=ignore and p.skin==k:vacant=false
		if vacant:return k
	return -1
func clean_tag(raw):
	var s=""
	for c in str(raw).strip_edges():
		var code=c.unicode_at(0)
		if code>=32 and code<127 and c not in ["[","]","<",">","\\"] or code>=0x621 and code<=0x64a or code>=192 and code<=382 or code>=0x4e00 and code<=0x9fff:
			s+=c
		if s.length()>=14:break
	return s.strip_edges()
func add(slot,tag,skin,bot=false):
	if state!="lobby" or roster.size()>=capacity() or index_for(slot)>=0:return false
	var k=free_skin(skin)
	if k<0:return false
	var name=clean_tag(tag)
	if name.is_empty():name=ModelName(k)
	for p in roster:
		if p.tag.to_lower()==name.to_lower():name=name.left(10)+" "+str(slot+1)
	var sizes=[0,0,0,0,0,0]
	for p in roster:sizes[p.side]+=1
	var side=0 if sizes[0]<=sizes[1] else 1
	roster.append({"slot":slot,"tag":name,"skin":k,"side":side,"bot":bot,"connected":true,"taken":false})
	return true
func ModelName(k):
	return preload("res://champion.gd").NAMES[k]
func set_teams(on,groups=2):
	teams=on
	for i in roster.size():roster[i].side=i%groups
	return true
func swap_team(slot):
	var j=index_for(slot)
	if j>=0:roster[j].side=(roster[j].side+1)%6
func bots(number):
	var created=0
	for j in 6:
		if created>=number:break
		if index_for(10+j)>=0:continue
		created+=1
		var k=free_skin(j+1)
		if k<0 or not add(10+j,BOT_NAMES[k],k,true):break
func pick(slot,k):
	var i=index_for(slot)
	if state!="lobby" or shuffle or i<0:return false
	if k==-2:
		roster[i].taken=false
		return true
	if k not in range(6):return false
	for p in roster:
		if p.slot!=slot and p.skin==k:
			if p.taken:return false
			p.skin=roster[i].skin
			break
	roster[i].skin=k
	roster[i].taken=true
	return true
func randomize_skins():
	var pool=[0,1,2,3,4,5]
	pool.shuffle()
	for p in roster:
		p.skin=pool.pop_back()
		p.taken=false
func begin_round(key=0):
	if roster.size()<2 or state!="lobby":return false
	var order=[]
	if teams:
		var groups={}
		for i in roster.size():
			var team=roster[i].side
			if not groups.has(team):groups[team]=[]
			groups[team].append(i)
		if groups.size()<2:return false
		for team in groups:order.append_array(groups[team])
	round_no+=1
	generate_board(key if key>0 else randi_range(1,999999999))
	random.seed=layout_seed+round_no*79
	fighters.clear()
	state="intro"
	timer=-BRIEF
	clock=0
	champion=-1
	ended=false
	event=0
	for i in roster.size():
		var p=roster[i]
		var f=actor(p.skin,1)
		var seat=order.find(i) if teams else i
		f.p=Vector2(0,start_radius).rotated(start_angle+TAU*seat/roster.size())
		if p.bot:f.brain=Tactics.new()
		f.face=-f.p.normalized()
		f.axis=Vector2.ZERO
		f.guard=false
		f.target=-1
		f.last_input=0.0
		f.net_tick=0
		f.net_action=0
		f.wait=0.167*i
		f.defeat=0.0
		f.note=""
		f.note_time=0.0
		f.kills=0
		f.damage=0
		fighters.append(f)
	for i in fighters.size():focus(i)
	return true
func foe(i,j):
	return i!=j and fighters[j].hp>0 and (not teams or roster[i].side!=roster[j].side)
func focus(i,manual=false):
	var f=fighters[i]
	var best=-1
	var dist=999.0
	for n in fighters.size():
		var j=(maxi(f.target,0)+1+n)%fighters.size() if manual else n
		if not foe(i,j):continue
		if manual:
			best=j
			break
		var distance=f.p.distance_squared_to(fighters[j].p)
		if distance<dist:
			dist=distance
			best=j
	if best<0:return
	if manual or f.target<0 or not foe(i,f.target) or f.p.distance_to(fighters[f.target].p)>sqrt(dist)+1.66:
		f.target=best
func command(slot,axis,block,code):
	if state!="fight" or not axis.is_finite():return
	var i=index_for(slot)
	if i<0:return
	var f=fighters[i]
	if f.hp<=0:return
	f.axis=axis.limit_length()
	f.guard=block
	f.last_input=clock
	if code==13:focus(i,true)
	elif code in COST:queue(i,code)
func leave(slot):
	var i=index_for(slot)
	if i<0:return
	if state=="lobby":roster.remove_at(i)
	else:
		roster[i].connected=false
		fighters[i].hp=0
		fighters[i].motion=11
		fighters[i].sample=0.0
		if state!="result":check_win()
func reset_room():
	state="lobby"
	timer=0
	for i in range(roster.size()-1,-1,-1):
		if roster[i].bot or not roster[i].connected:roster.remove_at(i)
	fighters.clear()
func check_win():
	var last=-1
	for i in fighters.size():
		if fighters[i].hp>0:
			if last>=0 and (not teams or roster[last].side!=roster[i].side):return false
			last=i
	state="result"
	champion=last
	timer=0
	for f in fighters:
		if f.hp>0:f.motion=12
		elif f.motion!=11:
			f.motion=11
			f.sample=0.0
	return true
func bot_move(i,d):
	fighters[i].brain.decide(self,i,d)
func mark(f,s):
	f.note=s
	f.note_time=0.563
func tick(d):
	if state=="lobby":return
	timer+=d
	clock+=d
	if state=="intro":
		if timer>=INTRO*roster.size()+GROUP+COUNTDOWN:
			timer=0
			state="fight"
		return
	if state=="result":
		for f in fighters:
			if f.hp>0:f.sample=minf(timer,1.49)/SPEED[f.id]
		return
	if check_win():return
	for i in fighters.size():
		var f=fighters[i]
		f.note_time=maxf(0,f.note_time-d)
		if f.hp<=0:
			f.defeat+=d
			f.motion=11
			f.sample=minf(1.35,f.defeat)/SPEED[f.id]
			continue
		focus(i)
		if roster[i].bot:bot_move(i,d)
		elif clock-f.last_input>0.38:
			f.axis=Vector2.ZERO
			f.guard=false
		move_actor(f,fighters[f.target],f.axis,f.guard,d)
	for i in fighters.size():
		var f=fighters[i]
		if f.hp<=0:continue
		for j in range(i+1,fighters.size()):
			var g=fighters[j]
			if g.hp<=0:continue
			var off=f.p-g.p
			if off.length()<0.923:
				var p=(0.923-off.length())*0.5*(off.normalized() if off.length()>0.001 else Vector2.RIGHT)
				f.p=(f.p+p).limit_length(RADIUS)
				g.p=(g.p-p).limit_length(RADIUS)
	for i in fighters.size():
		var a=fighters[i]
		if a.hp<=0 or not a.lock in CONTACT or a.hit or a.age<contact(a):continue
		var j=a.target
		a.hit=true
		if j<0 or not foe(i,j):continue
		var other=fighters[j]
		var hp=other.hp
		var cmd=a.lock
		var count=event
		strike(a,other,0)
		ended=false
		if other.hp<hp:
			a.damage+=int(hp-other.hp)
			mark(other,"−"+str(int(hp-other.hp)))
			mark(a,"KICK" if cmd==9 else "HIT")
			if other.hp<=0:
				a.kills+=1
				mark(a,"ELIMINATION")
				if check_win():return
		elif event>count:
			mark(a,label)
			if label=="COUNTERED":mark(other,"PARRY")
			elif label=="GUARD BREAK":mark(other,"GUARD BREAK")
			elif label=="EVADED":mark(other,"DODGE")
			elif label=="BLOCKED":mark(other,"BLOCK")
func match_result():
	if state!="result":return {}
	var winners=[]
	var side=roster[champion].side if teams and champion>=0 else -1
	for i in roster.size():
		if i==champion or (side>=0 and roster[i].side==side):
			winners.append(roster[i].slot)
	return {"round":round_no,"side":side,"winners":winners}
func pack_state():
	var frames=[]
	for f in fighters:
		var row=[snappedf(f.p.x,0.001),snappedf(f.p.y,0.001),snappedf(f.face.angle(),0.001),f.hp,snappedf(f.energy,0.01),f.motion,snappedf(f.sample,0.001),f.target,f.note if f.note_time>0 else "",f.kills,f.damage]
		row.append_array([f.net_tick,f.net_action,f.lock,roundi(f.age*1000),roundi(f.duration*1000),roundi(f.velocity.x*1000),roundi(f.velocity.y*1000),roundi(f.push.x*1000),roundi(f.push.y*1000),roundi(f.dash.x*1000),roundi(f.dash.y*1000),roundi(f.cool*1000),roundi(f.step*1000),f.input,roundi(f.grace*1000)])
		frames.append(row)
	return ["s",state,snappedf(timer,0.001),champion,frames,event]
func apply_state(pkt):
	if pkt.size()!=6 or pkt[4] is not Array or pkt[4].size()!=fighters.size() or not str(pkt[1]) in ["intro","fight","result"]:return
	for row in pkt[4]:
		if row is not Array or row.size()!=26:return
		for j in row.size():
			if j==8:continue
			if typeof(row[j]) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(row[j]) or absf(row[j])>1e9:return
		if int(row[13])!=0 and int(row[13]) not in LENGTH:return
		if int(row[24])!=0 and int(row[24]) not in COST:return
	for i in fighters.size():
		var row=pkt[4][i]
		var f=fighters[i]
		f.p=Vector2(row[0],row[1]).limit_length(RADIUS)
		f.face=Vector2.from_angle(row[2])
		f.hp=clampf(row[3],0,100)
		f.energy=clampf(row[4],0,100)
		f.motion=clampi(int(row[5]),0,12)
		f.sample=clampf(row[6],0,360000)
		f.target=clampi(int(row[7]),-1,fighters.size()-1)
		f.note=clean_tag(row[8])
		f.note_time=0.11 if f.note else 0
		f.kills=clampi(int(row[9]),0,6)
		f.damage=clampi(int(row[10]),0,600)
		f.net_tick=int(row[11])
		f.net_action=int(row[12])
		f.lock=int(row[13])
		f.age=maxf(0.0,row[14]*0.001)
		f.duration=maxf(0.001,row[15]*0.001)
		f.velocity=Vector2(row[16],row[17])*0.001
		f.push=Vector2(row[18],row[19])*0.001
		f.dash=Vector2(row[20],row[21])*0.001
		f.cool=row[22]*0.001
		f.step=row[23]*0.001
		f.input=int(row[24])
		f.grace=row[25]*0.001
	state=str(pkt[1])
	timer=clampf(float(pkt[2]),-BRIEF,360000)
	champion=clampi(int(pkt[3]),-1,roster.size()-1)
	event=int(pkt[5])
