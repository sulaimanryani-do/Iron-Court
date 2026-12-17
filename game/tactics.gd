extends RefCounted
## One decision per visible wind-up. No access to queued buttons or hidden inputs.
var opponent=-1
var last_swing=-1
var previous_age=0.0
var light_chain=0
var memory=0.0
var reaction=0.0
var response=0
var hold_until=0.0
var counter_until=0.0
var turn=1.0

func observe(sim,i,f,o,dist):
	var rng=sim.random
	if opponent!=f.target or sim.clock>memory:
		light_chain=0
		last_swing=-1
		opponent=f.target
	var swing=o.lock if o.lock in sim.CONTACT and not o.hit and o.target==i else 0
	if not swing:
		last_swing=0
		response=0
		return
	if swing!=last_swing or o.age<previous_age:
		last_swing=swing
		light_chain=mini(3,light_chain+1) if swing==7 else 0
		memory=sim.clock+1.12
		reaction=rng.randf_range(0.135,0.29)-0.02*maxi(0,light_chain-1)
		var chance=0.42+0.105*maxi(0,light_chain-1)
		if swing==8:chance=0.56
		if swing==9:chance=0.30
		var reach=1.611 if swing==9 else sim.REACH[o.id]
		response=0
		if dist<reach+1.1 and rng.randf()<chance:
			var roll=rng.randf()
			if swing==9 or (roll<0.32 and f.energy>35):
				response=5
			elif roll<0.65:
				response=6 # Early guard, vulnerable to kicks.
			else:
				response=1 # Timed parry, can miss.
				reaction=maxf(reaction,sim.contact(o)-rng.randf_range(0.06,0.16))
	previous_age=o.age

func decide(sim,i,d):
	var f=sim.fighters[i]
	var o=sim.fighters[f.target]
	var delta=o.p-f.p
	var gap=delta.length()
	var dir=delta.normalized()
	var rng=sim.random
	var reach=sim.REACH[f.id]
	f.wait-=d
	observe(sim,i,f,o,gap)
	f.guard=sim.clock<hold_until and f.energy>15
	f.axis=dir*0.81 if gap>reach-0.34 else dir.orthogonal()*turn*0.34
	if f.energy<19 and gap<2.8 and f.p.length()<6.7:
		f.axis=-dir*0.64
	if f.lock==10:
		hold_until=0.0
		counter_until=0.0
		f.guard=false
		return
	if f.lock==6 and o.lock==10 and o.duration>0.67 and o.duration<0.71:
		hold_until=0.0
		f.guard=false
		counter_until=sim.clock+0.43
		f.wait=minf(f.wait,0.12)
	if response and f.lock in [0,6] and f.energy>=sim.COST[6]:
		if o.age<reaction:return
		if response==5 and f.energy>=sim.COST[5]:
			turn=1.0 if rng.randf()<0.5 else -1.0
			f.axis=dir.orthogonal()*turn
			if (f.p+f.axis*1.7).length()>sim.RADIUS:f.axis=-f.axis
			sim.queue(i,5)
		elif o.lock!=9 and f.lock==0:
			hold_until=sim.clock+(rng.randf_range(0.52,0.78) if response==6 else 0.11)
			f.guard=true
			sim.queue(i,6)
		response=0
		f.wait=rng.randf_range(0.36,0.64)
		return
	if f.lock!=0 or f.guard or f.wait>0 or f.energy<sim.COST[7]:return
	if light_chain>0 and gap<reach+0.12 and o.lock==0 and f.energy>36 and rng.randf()<0.17:
		f.guard=true
		hold_until=sim.clock+rng.randf_range(0.45,0.66)
		f.wait=0.64
		return
	if o.lock==6 and gap>1.46:
		f.axis=dir*0.78
		return
	if gap>reach-0.06:return
	var attack=7
	if o.lock==6 and f.energy>=17 and rng.randf()<0.69:attack=9
	elif sim.clock>=counter_until and f.energy>=35 and rng.randf()<0.26:attack=8
	sim.queue(i,attack)
	f.wait=sim.LENGTH[attack]+rng.randf_range(0.22,0.61)
	turn=-turn
