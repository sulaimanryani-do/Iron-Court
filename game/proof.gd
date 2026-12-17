extends SceneTree
func _initialize():
	call_deferred("start")
func start():
	var s=Node3D.new()
	root.add_child(s)
	var c=Camera3D.new()
	s.add_child(c)
	c.position=Vector3(0,1.3,4)
	c.look_at(Vector3(0,1.07,0))
	c.fov=35
	for a in [[-37,34,"ffe0c4",1.3],[-24,-122,"ffcc98",1.9],[-8,-29,"b5e3ff",0.31]]:
		var l=DirectionalLight3D.new()
		s.add_child(l)
		l.rotation_degrees=Vector3(a[0],a[1],0)
		l.light_color=Color(a[2])
		l.light_energy=a[3]
		l.shadow_enabled=a[1]==34
	for k in 6:
		var t=Time.get_ticks_msec()
		var model=load("res://champion.gd").new()
		s.add_child(model)
		model.construct(k)
		model.pose(0,0.61)
		model.position.x=(k%3-1)*1.391
		model.rotation.y=PI+0.29
		print("model ",k," in ",Time.get_ticks_msec()-t)
		if k%3==2:
			if DisplayServer.get_name()!="headless":
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/test"+str(k)+".png")
			for n in s.get_children():
				if n is Node3D and n.get_script(): n.queue_free()
			await process_frame
	quit()
