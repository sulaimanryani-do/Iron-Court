extends SceneTree
func _initialize():
	call_deferred("start")
func start():
	var s=Node3D.new()
	root.add_child(s)
	root.msaa_3d=Viewport.MSAA_4X
	var c=Camera3D.new()
	s.add_child(c)
	var models=[]
	for i in 6:
		var model=load("res://champion.gd").new()
		s.add_child(model)
		model.construct(i)
		model.visible=false
		models.append(model)
	for i in range(6):
		var t=Time.get_ticks_msec()
		var scene=load("res://arena.gd").new()
		s.add_child(scene)
		scene.scene(i)
		var folder=OS.get_cmdline_user_args()[0]
		print("Arena ",i," in ",Time.get_ticks_msec()-t)
		var hero=models[[0,1,2,3,4,5][i]]
		var other=models[[4,5,0,1,2,3][i]]
		for j in 2:
			if j==0:
				c.position=Vector3(0.0,9.75,11.23).rotated(Vector3.UP,[0.126,0.11,0,0.103,0.1,0.035][i])
				c.look_at(Vector3(0,0.883,0))
				c.fov=64.0
				if i==4:
					c.position=Vector3(0,11.16,7.53)
					c.look_at(Vector3(0,0.11,0))
					c.fov=73.0
			else:
				hero.visible=true
				other.visible=true
				hero.position=Vector3(-0.818,0,2.025)
				other.position=Vector3(0.92,0,-1.082)
				hero.rotation.y=-0.67
				other.rotation.y=PI-0.44
				hero.pose(2,0.132)
				other.pose(6,0.627)
				c.position=Vector3(0.579,1.602,5.769)
				c.look_at(Vector3(0,1.246,0.623))
				c.fov=47
				if i==5:
					c.look_at(Vector3(0,2.214,0.623))
					c.fov=64
			if DisplayServer.get_name()!="headless":
				for _f in 3:
					await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(folder+"/"+["Sun-Court","Frosthold","Peacock-Gate","Lion-Keep","Palm-Souk","Golden-Portico"][i]+["","-floor"][j]+".png")
		hero.visible=false
		other.visible=false
		scene.free()
		await process_frame
	quit()
