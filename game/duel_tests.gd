extends SceneTree
# Play the same seeds twice. Both drivers obey the ordinary command, energy and lock rules.
const Battle=preload("res://battle.gd")
const N=120
var failures=0
var actions={"PARRY":0,"BLOCK":0,"DODGE":0}
func check(ok):
	if not ok:failures+=1
func _initialize():
	var sim=Battle.new()
	for i in 3:sim.add(i,"p"+str(i),i)
	sim.begin_round(404)
	sim.state="fight"
	var attacker=sim.fighters[0]
	var victim=sim.fighters[1]
	var bystander=sim.fighters[2]
	attacker.hp=48
	bystander.hp=63
	victim.hp=1
	attacker.p=Vector2(0,0.65)
	victim.p=Vector2(0,-0.65)
	bystander.p=Vector2(5,0)
	sim.command(0,Vector2.ZERO,false,7)
	for n in 110:sim.tick(1.0/60)
	check(attacker.hp==68 and attacker.kills==1 and bystander.hp==63)
	check(victim.hp==0 and victim.motion==11 and victim.sample>1.3 and sim.state=="fight")
	var guest=Battle.new()
	for i in 3:guest.add(i,"p"+str(i),i)
	guest.begin_round(404)
	guest.apply_state(sim.pack_state())
	check(guest.fighters[0].hp==68 and guest.fighters[1].motion==11)
	sim.leave(2)
	check(attacker.hp==68 and attacker.kills==1 and sim.state=="result")
	for n in 64:
		var b=Battle.new()
		for i in 2+n%5:b.add(i,"p"+str(i),i)
		b.begin_round(14+n)
		for f in b.fighters:
			check(f.p.length()<b.RADIUS and is_equal_approx(f.p.length(),b.start_radius))
			for other in b.fighters:
				if other.id!=f.id:check(f.p.distance_to(other.p)>3.9)
		var f=b.fighters[0]
		for pos in [Vector2.ZERO,Vector2(3.0,0),Vector2(7.5,0)]:
			f.p=pos
			f.energy=0
			b.move_actor(f,b.fighters[1],Vector2.ZERO,false,0.1)
			check(is_equal_approx(f.energy,2.3))
		var old=Vector2(b.start_angle,b.start_radius)
		b.generate_board(14+n)
		check(Vector2(b.start_angle,b.start_radius)==old)
		b.generate_board(15+n)
		check(Vector2(b.start_angle,b.start_radius)!=old)
	var spam_wins=0
	for mix in [false,true]:
		var wins=0
		var ties=0
		var hp=0.0
		for n in N:
			var b=Battle.new()
			b.add(0,"Player",n%6)
			b.add(1,"CPU",(n+1+(n/6)%5)%6,true)
			b.begin_round(n+400)
			b.state="fight"
			for tick in 3600:
				var p=b.fighters[0]
				var o=b.fighters[1]
				var diff=o.p-p.p
				var dist=diff.length()
				var move=diff.normalized() if dist>1.38 else Vector2.ZERO
				var key=0
				if not mix:
					if tick%5==0:key=7
				elif p.lock==0:
					if o.lock in [7,8] and not o.hit and dist<b.REACH[o.id]+0.38:
						if o.age>=0.15 and b.contact(o)-o.age<=0.14:key=6
					elif dist<1.53 and o.lock==6:key=9
					elif dist<b.REACH[p.id]-0.08 and o.lock!=6:
						key=8 if o.lock==10 and o.duration>0.72 else 7
				b.command(0,move,false,key)
				var prev=b.event
				b.tick(1.0/60)
				if b.event!=prev and o.note in actions and o.note_time>0.56:actions[o.note]+=1
				if b.state=="result":break
			if b.champion==0:wins+=1
			if b.champion<0:ties+=1
			hp+=b.fighters[0].hp
		print("Mixed" if mix else "Spam"," wins ",wins,"/",N,", unresolved ",ties,", average player health ",snappedf(hp/N,0.1))
		check(ties==0)
		if not mix:
			spam_wins=wins
			check(wins>=N/8 and wins<=N/2)
		else:check(wins>spam_wins+N/5 and wins<N)
	print("Bot defensive contacts ",actions)
	for kind in actions:check(actions[kind]>0)
	print("Board and bot failures ",failures)
	quit(1 if failures else 0)
