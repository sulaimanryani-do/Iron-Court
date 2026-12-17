extends SceneTree
# Run with Godot --headless -s res://checks.gd
const Match=preload("res://sparring.gd")
var failures=0
var count=0
func check(cond,note):
	count+=1
	if not cond:
		failures+=1
		printerr("FAILED: ",note)
func exchange(a,t,b):
	var d=Match.new()
	d.begin(0,1)
	var p=d.fighters[0]
	var q=d.fighters[1]
	p.p=Vector2(0,0.68)
	q.p=Vector2(0,-0.68)
	d.start(q,b)
	d.start(p,a)
	p.age=t
	d.resolve(1)
	return d
func _initialize():
	for t in [0.032,0.033,0.115,0.217,0.218,0.41]:
		var d=exchange(6,t,7)
		check((d.parries==1)==(t>=0.033 and t<=0.217),"parry window at "+str(t))
		check(d.fighters[0].hp==100,"defense")
	for t in [0.066,0.067,0.201,0.333,0.334]:
		var d=exchange(5,t,8)
		check((d.evades==1)==(t>=0.067 and t<=0.333),"dodge window at "+str(t))
	var broken=exchange(6,0.15,9)
	check(broken.fighters[0].lock==10 and broken.fighters[0].hp==100 and broken.fighters[0].energy==72,"kick vs block")
	check(exchange(5,0.01,9).fighters[0].hp==92,"unguarded kick")
	for k in 6:
		for mode in [0,1,2]:
			var sim=Match.new()
			sim.begin(k,(k+1)%6)
			var a=sim.fighters[0]
			var b=sim.fighters[1]
			a.p=Vector2(0,0.74)
			b.p=Vector2(0,-0.74)
			sim.start(a,9)
			sim.start(b,6)
			for j in 94:
				if j==(56 if mode==1 else 40):sim.queue(0,8 if mode==2 else 7)
				sim.move_actor(a,b,Vector2.ZERO,false,1.0/60)
				sim.move_actor(b,a,Vector2.ZERO,true,1.0/60)
				if a.lock in sim.CONTACT and not a.hit and a.age>=sim.contact(a):
					a.hit=true
					sim.strike(a,b,0)
			check(b.hp==(100-sim.QUICK[k] if mode==0 else 100),"follow-up timing %d mode %d"%[k,mode])
	for k in 6:
		for j in 6:
			if j==k:continue
			var d=Match.new()
			d.begin(k,j)
			d.drill=j%2==0
			for i in 900:
				if i%50==0:d.queue(0,[5,6,7,8,9,4][(i/50)%6])
				d.step(1.0/60,Vector2.from_angle(0.01*i),false)
				for f in d.fighters:
					check(f.p.length()<=7.851 and f.hp>=0 and f.energy>=0,"arena and resources")
	var s=Match.new()
	s.begin(1,2)
	s.next=600
	s.queue(0,7)
	for i in 33:s.step(1.0/60)
	s.queue(0,9)
	for i in 10:s.step(1.0/60)
	check(s.fighters[0].lock==9,"late buffer")
	s.begin(1,2)
	for i in 1300:s.step(1.0/60)
	check(s.clock<21,"automatic restart")
	print(count," checks. Failures: ",failures)
	quit(1 if failures>0 else 0)
