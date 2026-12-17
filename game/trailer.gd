extends SceneTree
## Capture the in-engine trailer at a constant 24 fps. Provide an output folder.
const Game=preload("res://game.gd")
var g
var output
var frame=0
var fps=24.0
var dt=1.0/24
func _initialize():
	call_deferred("cut")
func frame_out():
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(output+("/%05d.jpg"%frame),0.962)
	frame+=1
func stage(k):
	g.change_arena(k)
	g.clear("Trailer")
	g.fill.light_energy=0.49
	g.rim.light_energy=0.68
	g.fade(0,177,false,0.66)
	g.fade(597,213,true,0.84)
	g.rect(0,0,1440,50,"03070a")
	g.rect(0,760,1440,50,"03070a")
func actor(k):
	var f=g.faces[k]
	f.position=Vector3.ZERO
	f.rotation.y=PI
	f.visible=true
	f.pose(0,0.34*k)
	return f
func title(line,sub):
	g.txt(line,92,605,1256,79,51,g.PAPER,true)
	g.ribbon(511,694,418)
	g.txt(sub,100,702,1240,50,21,g.GOLD)
func winner_shot():
	# Continue the Palm Souk sequence with its player character.
	stage(4)
	g.fade(458,309,true,0.96)
	var hero=actor(4)
	var rivals=[actor(1),actor(2)]
	for i in 2:
		var side=2*i-1
		rivals[i].position=Vector3(1.86*side,0,-0.98-0.46*i)
		rivals[i].rotation.y=PI-0.6*side
	var caption=g.txt("LAST ONE STANDING WINS",60,623,1320,82,51,g.PAPER,true)
	g.ribbon(517,719,406)
	for n in 72:
		var u=n/71.0
		var pan=1-pow(1-u,2)
		hero.rotation.y=PI-0.13+0.12*pan
		hero.pose(12,(0.085+0.55*smoothstep(0.0,1.0,u))*g.Model.SECONDS[12]/g.Match.SPEED[4],dt)
		for i in 2:
			var other=rivals[i]
			var kneel=0.25+0.22*smoothstep(0.0,0.52,u+0.13*i)
			other.pose(11,kneel*g.Model.SECONDS[11]/g.Match.SPEED[other.kind],1.0 if n==0 else dt)
		var camera_pos=Vector3(0,1.38-0.58*pan,5.75-1.42*pan).rotated(Vector3.UP,-0.32+u*0.49)
		g.aim(camera_pos,Vector3(0,0.95+0.39*pan,0),41.0+2.35*pan)
		caption.modulate.a=smoothstep(0,0.14,u)
		await frame_out()
func cut():
	output=OS.get_cmdline_user_args()[0]
	g=Game.new()
	root.add_child(g)
	g.recording=true
	g.volume=false
	await process_frame
	if "--winner-only" in OS.get_cmdline_user_args():
		await winner_shot()
		quit()
		return
	stage(1)
	var v=actor(1)
	for i in 72:
		var t=i/72.0
		var distance=1.53+1.96*t*t
		g.aim(Vector3(0,1.79-t*0.49,distance).rotated(Vector3.UP,0.61-0.77*t),Vector3(0,1.69-0.378*t,0),35.0)
		v.pose(0,0.13+i*dt,dt)
		await frame_out()
	stage(0)
	title("S I X    C O U R T S","O N E    L A S T    S I D E    S T A N D I N G")
	for i in 36:
		var t=i/44.0
		g.aim(Vector3(0,13.3-7.7*t,7.23).rotated(Vector3.UP,-0.86+1.63*t),Vector3(0,0.62,0),71.0)
		await frame_out()
	g.hero=0
	g.username="Atlas"
	g.host_local()
	g.current.bots(2)
	g.format_mode(3)
	g.room_screen()
	g.receive_chat(0,0,"Ready?")
	g.receive_chat(10,1,5)
	for j in 36:
		g.crew_pose(dt)
		await frame_out()
	g.menu()
	for k in [0,1,2,3,4,5]:
		stage(k)
		var f=actor(k)
		g.fade(463,304,true,0.84)
		g.txt(g.Model.CULTURE[k].to_upper(),57,584,538,99,52,g.PAPER,true)
		g.ribbon(123,684,406)
		g.txt(g.GEAR[k].to_upper()+"     /     "+g.MAPS[k].to_upper(),52,688,548,55,19,g.GOLD)
		var clip=[6,7,5,8,7,9][k]
		var side=1 if k%2==0 else -1
		for i in 48:
			var u=i/48.0
			var a=side*(-0.68+0.97*u)+k*0.707
			var r=4.94-1.42*u+0.28*sin(PI*u)
			var center=Vector3(0,1.04+0.22*u,0)
			f.rotation.y=PI+k*0.707
			f.pose(clip,clampf((u-0.055)*1.265,0,0.999)*g.Model.SECONDS[clip]/g.Match.SPEED[k],dt)
			g.aim(Vector3(0,1.546-0.632*u,r).rotated(Vector3.UP,a),center+Vector3(-0.74,0,0).rotated(Vector3.UP,a),40.0)
			await frame_out()
	for k in 3:
		stage([3,5,1][k])
		var first=actor([3,2,1][k])
		var second=actor([4,0,5][k])
		first.rotation.y=-PI/2
		second.rotation.y=PI/2
		title(["P A R R Y","D O D G E","B R E A K    G U A R D"][k],"")
		for i in 48:
			var u=i/48.0
			var j=smoothstep(0.18,0.86,u)
			var contact=smoothstep(0.48,0.89,u)
			var ca=[7,8,9][k]
			var cb=[6,5,6][k]
			first.position=Vector3(-1.133+0.467*j-0.37*contact*(1 if k==0 else 0),0,0)
			second.position=Vector3(0.83+(0.76 if k==1 else (0.36 if k==2 else 0.02))*contact,0,0)
			if k==0 and i>24:first.pose(10,(u-0.5)*1.85,dt)
			else:first.pose(ca,clampf(u*1.03,0,0.996)*g.Model.SECONDS[ca]/g.Match.SPEED[first.kind],dt)
			if k==2 and i>23:second.pose(10,(u-0.5)*1.95,dt)
			else:second.pose(cb,clampf(u*1.09-0.121 if k==1 else u*0.71,0.0,0.721)*g.Model.SECONDS[cb]/g.Match.SPEED[second.kind],dt)
			g.aim(Vector3(0,1.37+0.46*u,4.918-0.67*j).rotated(Vector3.UP,-0.49+u*0.95),Vector3(0,0.89,0),40.4)
			await frame_out()
	for mode in [3,0]:
		g.menu()
		g.hero=0 if mode else 4
		g.host_local()
		g.current.bots(2)
		g.format_mode(mode)
		g.choose_location(5 if mode else 4)
		g.begin_match()
		g.current.timer=17.4
		g.current.tick(0.016)
		g.refresh_room()
		g.current.roster[0].bot=true
		for n in 132:
			for z in (2 if n%2==0 else 3):g.current.tick(1.0/60)
			g.draw_battle(dt)
			if n>=36:
				if n==36:
					g.rect(477,591,486,58,"080c11cb")
					g.txt("2    V    2    V    2" if mode else "F R E E    F O R    A L L",482,591,476,58,25,g.GOLD,true)
				await frame_out()
	g.menu()
	await winner_shot()
	stage(0)
	g.fade(0,300,false,0.94)
	g.txt("I R O N    C O U R T",75,61,1290,139,92,g.GOLD,true)
	g.ribbon(407,214,626)
	g.txt("2 – 6    P L A Y E R S        /        F R E E    F O R    A L L        /        C U S T O M    T E A M S",82,648,1276,67,22,g.PAPER)
	for k in 6:
		var f=actor(k)
		f.position=Vector3((k-2.5)*1.42,0,-0.12*absf(k-2.5))
		f.rotation.y=PI-(k-2.5)*0.103
	for n in 96:
		for k in 6:g.faces[k].pose(0,n*dt+0.41*k,dt)
		g.aim(Vector3(0.45-0.93*n/96.0,1.12,6.91+0.791*n/96.0),Vector3(0,1.12,0),43.0)
		await frame_out()
	print("Film frames ",frame)
	quit()
