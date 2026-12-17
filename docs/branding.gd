extends SceneTree
# Rebuild the application icons and startup art from the vector master.
func _initialize():
	call_deferred("run")
func run():
	var stem="res://branding/"
	var svg=FileAccess.get_file_as_string(stem+"helm.svg")
	var icon=Image.new()
	if icon.load_svg_from_string(svg)!=OK:quit(1);return
	icon.save_png(stem+"iron-court.png")
	var sizes=[16,24,32,48,64,128,256]
	var images=[]
	var file=FileAccess.open(stem+"iron-court.ico",FileAccess.WRITE)
	file.store_16(0)
	file.store_16(1)
	file.store_16(sizes.size())
	var offset=6+16*sizes.size()
	for n in sizes:
		var frame=Image.new()
		frame.load_svg_from_string(svg,n/512.0)
		var data=frame.save_png_to_buffer()
		images.append(data)
		file.store_8(n%256)
		file.store_8(n%256)
		file.store_16(0)
		file.store_16(1)
		file.store_16(32)
		file.store_32(data.size())
		file.store_32(offset)
		offset+=data.size()
	for data in images:file.store_buffer(data)
	file.close()
	root.content_scale_size=Vector2i(640,398)
	root.size=root.content_scale_size
	var bg=ColorRect.new()
	bg.color=Color("070d16")
	bg.size=root.size
	root.add_child(bg)
	var art=TextureRect.new()
	art.texture=ImageTexture.create_from_image(icon)
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.position=Vector2(184,13)
	art.size=Vector2(272,272)
	root.add_child(art)
	var title=Label.new()
	var font=SystemFont.new()
	font.font_names=PackedStringArray(["Constantia","Georgia","DejaVu Serif"])
	title.add_theme_font_override("font",font)
	title.add_theme_font_size_override("font_size",54)
	title.add_theme_color_override("font_color",Color("ffdaa0"))
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.text="I R O N   C O U R T"
	title.size=Vector2(640,90)
	title.position=Vector2(0,304)
	root.add_child(title)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(stem+"splash.png")
	quit()
