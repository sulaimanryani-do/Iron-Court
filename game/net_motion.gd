extends RefCounted
## Guest presentation only. The authoritative Battle still decides contact,
## health, knockback, targets and the result. Histories reset on each round.
const DT=1.0/60.0
# Cover brief relay stalls without previewing unconfirmed input indefinitely.
const MAX_HISTORY=72
const LAG=0.075
var history=[]
var buffer=[]
var predicted={}
var frame=0
var me=-1
var round_id=-1
var cursor=0.0
var offset=Vector2.ZERO
var last_axis=Vector2.ZERO
var held=false
var action=0
var action_tick=0
var previous=-1.0
var gaps=0
var local_steps=0

func replay(sim,cmd):
	if predicted.hp<=0:return
	var target=predicted.target
	if target<0 or target>=sim.fighters.size():return
	if cmd[3] in sim.COST:
		predicted.input=cmd[3]
		predicted.grace=sim.BUFFER
	sim.move_actor(predicted,sim.fighters[target],cmd[1],cmd[2],DT)
	# Keep the preview out of overlapping bodies. Knockback is host-only.
	for i in sim.fighters.size():
		if i==me or sim.fighters[i].hp<=0:continue
		var gap=predicted.p-sim.fighters[i].p
		if gap.length_squared()<0.923*0.923 and gap.length_squared()>0.0001:
			predicted.p=(predicted.p+gap.normalized()*(0.923-gap.length())*0.5).limit_length(sim.RADIUS)
func input(sim,axis,guard,code,send_due):
	frame+=1
	var cmd=[frame,axis.limit_length(),guard,code]
	history.append(cmd)
	if history.size()>MAX_HISTORY:history.pop_front()
	if predicted and buffer and frame-predicted.net_tick<=MAX_HISTORY:
		replay(sim,cmd)
		local_steps+=1
	if code:
		action=code
		action_tick=frame
	if frame-action_tick>9:action=0
	var send_now=send_due or guard!=held or code!=0 or axis.distance_squared_to(last_axis)>0.0225
	if not send_now:return []
	held=guard
	last_axis=axis
	return ["i",snappedf(axis.x,0.001),snappedf(axis.y,0.001),guard,action,frame,action_tick,sim.round_no]
func snapshot(sim,index):
	if sim.state!="fight" or index<0 or index>=sim.fighters.size():return
	var fresh=round_id!=sim.round_no or index!=me or buffer.is_empty()
	if fresh:
		round_id=sim.round_no
		me=index
		history.clear()
		buffer.clear()
		frame=0
		action=0
		action_tick=0
		offset=Vector2.ZERO
		cursor=sim.timer
		previous=-1
	if sim.timer<=previous:return
	if previous>=0 and sim.timer-previous>0.15:gaps+=1
	previous=sim.timer
	var auth=sim.fighters[me]
	var before=predicted.p+offset if predicted else auth.p
	predicted=auth.duplicate()
	if action and auth.net_action>=action_tick:action=0
	while history and history[0][0]<=auth.net_tick:history.pop_front()
	for cmd in history:
		replay(sim,cmd)
	var diff=before-predicted.p
	offset=Vector2.ZERO if fresh or auth.hp<=0 or diff.length()>1.4 else diff.limit_length(0.65)
	var states=[]
	for f in sim.fighters:
		states.append([f.p,f.face.angle(),f.motion,f.sample,f.velocity])
	buffer.append([sim.timer,states])
	if buffer.size()>12:buffer.pop_front()
func advance(d):
	if buffer.is_empty():return
	offset*=exp(-d*14.0)
	var time=buffer.back()[0]
	var skew=time-LAG-cursor
	if absf(skew)>0.24:cursor=time-LAG
	cursor=minf(time+0.115,cursor+d*clampf(1.0+skew*3.0,0.82,1.14))
	while buffer.size()>2 and buffer[1][0]<=cursor:buffer.pop_front()
func view(sim):
	if buffer.is_empty() or sim.state!="fight" or round_id!=sim.round_no:return sim.fighters
	var a=buffer[0]
	var b=buffer[1] if buffer.size()>1 else a
	var u=clampf((cursor-a[0])/maxf(0.001,b[0]-a[0]),0.0,1.0)
	var extra=clampf(cursor-b[0],0.0,0.115)
	var rendered=[]
	for i in sim.fighters.size():
		var f=sim.fighters[i].duplicate()
		if f.hp>0 and i==me:
			f.p=(predicted.p+offset).limit_length(sim.RADIUS)
			f.face=predicted.face
			f.motion=predicted.motion
			f.sample=predicted.sample
		elif f.hp>0:
			var x=a[1][i]
			var y=b[1][i]
			f.p=(x[0].lerp(y[0],u)+y[4]*extra).limit_length(sim.RADIUS)
			f.face=Vector2.from_angle(lerp_angle(x[1],y[1],u))
			if x[2]==y[2] and absf(x[3]-y[3])<0.7:
				f.motion=y[2]
				f.sample=lerpf(x[3],y[3],u)
			else:
				var chosen=x if u<0.5 else y
				f.motion=chosen[2]
				f.sample=chosen[3]
			if f.motion<=3:f.sample+=extra
		rendered.append(f)
	return rendered
