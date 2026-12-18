extends RefCounted
## Deterministic game timing in seconds, stepped at 60 Hz. No outside services.
const RADIUS=7.85
const PARRY_START=0.033
const PARRY_END=0.217
const EVADE_START=0.067
const EVADE_END=0.333
const BUFFER=0.132
const KICK_OPEN=0.85
const TIMING_BONUS=5
const FINISH_HEAL=20
const SPEED=[1.0,0.922,1.073,0.893,1.098,0.94]
const REACH=[1.91,2.1,2.45,2.33,2.05,1.96]
const QUICK=[16,17,13,16,14,15]
const HEAVY=[28,33,26,34,27,32]
const LENGTH={4:0.91,5:0.62,6:0.446,7:0.61,8:1.04,9:0.692,10:0.452,11:2.55,12:2.55}
const CONTACT={7:0.277,8:0.536,9:0.286}
const COST={4:12,5:23,6:10,7:11,8:22,9:17}
const RESULT=["READY","HIT","PARRY","DODGE","GUARD","BREAK","TOO EARLY","INTERRUPT"]
var fighters=[]
var label=""
var event=0
var effect=0.0
var clock=0.0
var next=1.13
var turn=0
var ended=false
var human=0
var enemy=1
var rest=0.0
var drill=true
var parries=0
var evades=0
var kicks=0
var elapsed=0.0
func actor(k,z):
	return {"id":k,"p":Vector2(0,z),"face":Vector2(0,-signf(z)),"velocity":Vector2.ZERO,"push":Vector2.ZERO,"hp":100.0,"energy":100.0,"lock":0,"age":0.0,"duration":0.0,"hit":false,"held":false,"input":0,"grace":0.0,"dash":Vector2.ZERO,"step":0.0,"motion":0,"sample":0.0,"cool":0.0}
func begin(a,b):
	human=a
	enemy=b
	fighters=[actor(a,1.592),actor(b,-1.592)]
	next=1.15
	ended=false
	clock=0
	turn=0
	effect=0
	rest=0
	elapsed=0
	label="Watch the opponent"
func feedback(s):
	label=s
	effect=0.736
	event+=1
func queue(i,code):
	if ended or not COST.has(code):return
	var f=fighters[i]
	f.input=code
	f.grace=BUFFER
static func action_duration(weapon,code):
	return LENGTH[code]/(SPEED[weapon] if code in [7,8] else 1.0)
static func hit_time(weapon,code):
	return CONTACT.get(code,0.0)/(SPEED[weapon] if code in [7,8] else 1.0)
func start(f,code,direction=Vector2.ZERO):
	f.rewarded=false
	f.lock=code
	f.age=0.0
	f.duration=action_duration(f.id,code)
	f.hit=false
	f.input=0
	f.energy=maxf(0,f.energy-COST.get(code,0))
	f.cool=0.35
	if code==5:f.dash=direction.normalized() if direction.length()>0.05 else -f.face
func step(d,axis=Vector2.ZERO,hold=false):
	clock+=d
	effect=maxf(0,effect-d)
	if ended:
		rest+=d
		for f in fighters:
			f.sample=minf(rest*1.12,1.382)/SPEED[f.id]
		if rest>2.65:begin(human,enemy)
		return
	elapsed+=d
	var person=fighters[0]
	var cpu=fighters[1]
	var diff=person.p-cpu.p
	var gap=diff.length()
	var ai_move=Vector2.ZERO
	next-=d
	if gap>1.579 and cpu.lock==0:
		ai_move=diff.normalized()*0.619
	elif next<0 and cpu.lock==0:
		var action=[7,8,7,9,8,7][turn%6] if drill else [7,6,9,7,8,5,8,6][turn%8]
		if action==9 and gap>1.431:
			ai_move=diff.normalized()*0.53
		else:
			queue(1,action)
			turn+=1
			next=(1.87 if drill else 1.152)+0.117*(turn%3)
	for i in 2:
		var f=fighters[i]
		var o=fighters[1-i]
		var steer=axis.limit_length() if i==0 else ai_move
		move_actor(f,o,steer,hold and i==0,d)
	var delta=person.p-cpu.p
	if delta.length()<0.838:
		var correction=(delta.normalized() if delta.length()>0.0001 else Vector2.RIGHT)*(0.838-delta.length())*0.5
		person.p=(person.p+correction).limit_length(RADIUS)
		cpu.p=(cpu.p-correction).limit_length(RADIUS)
	for i in 2:
		var f=fighters[i]
		if f.lock in CONTACT and not f.hit and f.age>=contact(f):
			f.hit=true
			resolve(i)
			if ended:break
func move_actor(f,o,steer,hold,d):
	f.step+=d
	f.age+=d
	f.cool=maxf(0,f.cool-d)
	f.held=hold
	if f.lock!=0 and f.age>=f.duration:
		if f.lock==6 and f.held and f.energy>0:
			f.energy=maxf(0.0,f.energy-6.0*d)
		else:
			f.lock=0
	if f.lock==0 or (f.lock==6 and f.age>0.224 and f.input in [5,9]):
		if f.input and f.grace>=0 and f.energy>=COST[f.input]:
			start(f,f.input,steer)
		elif f.lock==0 and f.held and f.energy>12:
			start(f,6)
	f.grace-=d
	if f.grace<0:f.input=0
	if f.lock==0 and f.cool<=0:f.energy=minf(100,f.energy+23*d)
	if f.lock in [0,6] or f.age<0.121:
		var dir=(o.p-f.p).normalized()
		if dir.length_squared()>0.4:f.face=dir
	var m={0:1.0,4:0.81,6:0.415,7:0.19,8:0.106,9:0.137}.get(f.lock,0.0)
	f.velocity=f.velocity.move_toward(steer*3.955*m,25.9*d)
	var drift=f.velocity+f.push
	f.push=f.push.move_toward(Vector2.ZERO,21*d)
	if f.lock==5:drift+=f.dash*6.79*sin(PI*clampf(f.age/0.442,0,1))
	if f.lock in [7,8,9]:drift+=f.face*0.805*sin(PI*clampf(f.age/(f.duration*0.56),0,1))
	f.p=(f.p+drift*d).limit_length(RADIUS)
	if f.lock!=0:
		f.motion=f.lock
		var u=clampf(f.age/f.duration,0,0.995)
		if f.lock==6:u=minf(f.age*3.4,0.54)
		f.sample=u*preload("res://champion.gd").SECONDS[f.motion]/SPEED[f.id]
	else:
		f.motion=0 if f.velocity.length()<0.25 else (3 if absf(f.velocity.normalized().dot(f.face))<0.61 else (2 if f.velocity.length()>2.97 else 1))
		f.sample=f.step
func contact(f):
	return hit_time(f.id,f.lock)
func resolve(i):
	var a=fighters[i]
	var b=fighters[1-i]
	strike(a,b,i)
func timed_defense(b,refund=0):
	if b.get("rewarded",false):return
	b.rewarded=true
	b.energy=minf(100,b.energy+refund+TIMING_BONUS)
func strike(a,b,i):
	if a.hp<=0 or b.hp<=0:return
	var diff=b.p-a.p
	var r=1.611 if a.lock==9 else REACH[a.id]
	if diff.length()>r or diff.normalized().dot(a.face)<0.37:
		if i==0:feedback("OUT OF RANGE")
		return
	if (b.lock==5 and b.age>=EVADE_START and b.age<=EVADE_END) or (a.lock==9 and b.lock==4 and b.age>0.224 and b.age<0.548):
		if (b.lock==5 and absf(b.age-0.20)<=0.06) or (b.lock==4 and absf(b.age-0.386)<=0.06):
			timed_defense(b)
		if i==1:
			evades+=1
			feedback("DODGE   +1")
		else:feedback("EVADED")
		return
	if b.lock==6 and a.lock!=9:
		if b.age>=PARRY_START and b.age<=PARRY_END:
			start(a,10)
			a.duration=0.689
			a.push=-a.face*3.87
			timed_defense(b,COST[6])
			b.duration=b.age+0.078
			if i==1:parries+=1
			feedback(("PARRY    %d ms"%int(b.age*1000)) if i==1 else "COUNTERED")
			return
		if b.energy>16:
			b.energy-=16
			b.push=a.face*1.94
			feedback(("EARLY   /   BLOCK" if b.age>PARRY_END else "LATE   /   BLOCK") if i==1 else "BLOCKED")
			return
	var broken=(b.lock==6)
	if a.lock==9 and i==0:kicks+=1
	if broken and a.lock==9:
		# A guarded kick creates a punish opportunity instead of a health hit.
		b.energy=maxf(0.0,b.energy-18.0)
		b.push=a.face*2.35
		start(b,10)
		b.duration=KICK_OPEN
		feedback("GUARD BREAK")
		return
	var amount={7:QUICK[a.id],8:HEAVY[a.id],9:8}[a.lock]
	b.hp=maxf(0,b.hp-amount)
	b.push=a.face*(5.68 if a.lock==9 else 2.92)
	feedback("GUARD BREAK" if broken else (("KICK" if a.lock==9 else "HIT")+"   +"+str(amount) if i==0 else "HIT TAKEN   −"+str(amount)))
	if b.hp<=0:
		a.hp=minf(100,a.hp+FINISH_HEAL)
		ended=true
		b.motion=11
		b.sample=0.0
		b.lock=11
		b.velocity=Vector2.ZERO
		b.push=Vector2.ZERO
		a.motion=12
		feedback("ROUND WON" if i==0 else "TRY AGAIN")
		return
	start(b,10)
	if broken:b.duration=0.735
