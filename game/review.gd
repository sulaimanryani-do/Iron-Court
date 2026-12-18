extends Node3D
const Model=preload("res://champion.gd")
const Arena=preload("res://arena.gd")
const Match=preload("res://sparring.gd")
const NAMES=Model.NAMES
const MAPS=Arena.NAMES
const GEAR=Model.GEAR
const GOLD="f2c583"
const INK="0b121b"
const PAPER="fff0d4"
var camera=Camera3D.new()
var theatre=Node3D.new()
var scene_ui=CanvasLayer.new()
var ui=Control.new()
var faces=[]
var serif=SystemFont.new()
var sans=SystemFont.new()
var hero=0
var opponent=1
var field=0
var mode=0
var page="Lobby"
var view_all=true
var act=0
var time=0.0
var stopped=false
var rate=1.0
var heading=-0.26
var spinning=false
const LANGS=["English","العربية","Español","Français","Català","中文"]
var lang=0
func trc(msg):
	if lang==0 or not msg is String:return msg
	var data=preload("res://language.gd").TABLE
	var key=msg.strip_edges().to_lower()
	if key.begins_with("‹"):return "‹  "+trc(key.substr(1).strip_edges())
	if data.has(key):return data[key][lang-1]
	return msg
var training_meter
var volume=true
var music=AudioStreamPlayer.new()
var sound=AudioStreamWAV.new()
var cursor:ColorRect
var caption:Label
var status:Label
var play_button:Button
var timeline=false
var drag=false
var args=[]
var out=""
var frame=0
var arena
var sun
var fill
var rim
var skytime=0.0
var cam_angle=0.0
var focus=false
var duel=Match.new()
var meters=[]
var info
var hint
var cue
var spark
var flash
var lock_angle=0.0
var old_event=0
var playing=false
var recording=false
var map_low=false
var lineup=[0,1,2,3]
var positions=[]
var fx=[]
var tap=false
var solo=false
var solo_p=Vector2.ZERO
var solo_v=Vector2.ZERO
var solo_anim=0
var solo_timer=0.0
var body_yaw=0.0
var turncam=0.0
var selected=false
var target_title
var roll=0.0

func _ready():
	args=OS.get_cmdline_user_args()
	if args.size()>1:out=args[1]
	serif.font_names=PackedStringArray(["Constantia","Georgia","DejaVu Serif"])
	sans.font_names=PackedStringArray(["Segoe UI","Tahoma","Microsoft YaHei","Arial","DejaVu Sans"])
	sans.font_weight=600
	add_child(theatre)
	add_child(camera)
	add_child(scene_ui)
	scene_ui.add_child(ui)
	ui.size=Vector2(1440,810)
	camera.current=true
	camera.near=0.073
	camera.far=105
	setup_sound()
	for i in 6:
		var f=Model.new()
		theatre.add_child(f)
		f.construct(i)
		faces.append(f)
	fill=DirectionalLight3D.new()
	add_child(fill)
	fill.light_color=Color("f7dfca")
	rim=DirectionalLight3D.new()
	add_child(rim)
	rim.light_color=Color("ffb365")
	change_arena(0)
	menu()
	if "--test" in args:call_deferred("test_show")
	if "--proof" in args or "--film" in args:
		volume=false
		recording=true
		call_deferred("record")

func setup_sound():
	add_child(music)
	var pcm=PackedByteArray()
	for i in 12000:
		var t=float(i)/24000.0
		var v=(sin(TAU*329.63*t)+0.4*sin(TAU*493.88*t)+0.17*sin(TAU*1007*t))*exp(-12*t)*minf(1,270*t)
		pcm.append(int(clampf(128+v*60,0,255)))
	sound.mix_rate=24000
	sound.format=AudioStreamWAV.FORMAT_8_BITS
	for i in pcm.size():
		pcm[i]=(pcm[i]+128)%256
	sound.data=pcm
	music.stream=sound
	music.volume_db=-14


func change_arena(i):
	if is_instance_valid(arena) and arena.k==i:return
	if is_instance_valid(arena):arena.free()
	field=i
	arena=Arena.new()
	add_child(arena)
	arena.scene(i)
func clear(p):
	page=p
	for c in ui.get_children():
		ui.remove_child(c)
		c.queue_free()
	for f in faces:f.visible=false
	camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	drag=false
	timeline=false
	playing=false
	fill.light_energy=0.36 if p in ["Lobby","Motion"] else 0.175
	rim.light_energy=0.48 if p in ["Lobby","Motion"] else 0.121
func aim(pos,target,fov):
	camera.position=pos
	camera.look_at(target)
	camera.fov=fov
	fill.rotation=Vector3(-0.49,camera.rotation.y+0.481,0)
	rim.rotation=Vector3(-0.26,camera.rotation.y-2.85,0)

func place(node,x,y,w,h):
	ui.add_child(node)
	node.position=Vector2(x,y)
	node.size=Vector2(w,h)
	return node

func rect(x,y,w,h,c):
	var r=place(ColorRect.new(),x,y,w,h)
	r.color=Color(c)
	r.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return r

func txt(s,x,y,w,h,sz=19,col=PAPER,book=false):
	var lab=place(Label.new(),x,y,w,h)
	lab.text=trc(s)
	lab.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	lab.add_theme_font_override("font",serif if book and lang not in [1,5] else sans)
	lab.add_theme_color_override("font_color",Color(col))
	lab.add_theme_font_size_override("font_size",sz)
	lab.add_theme_constant_override("outline_size",4)
	lab.add_theme_color_override("font_outline_color",Color("08131baf"))
	lab.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return lab

func style(fill,edge,weight=1):
	var b=StyleBoxFlat.new()
	b.bg_color=Color(fill)
	b.border_color=Color(edge)
	b.set_border_width_all(weight)
	b.set_corner_radius_all(3)
	return b

func action(cb):
	if volume:
		music.play()
	cb.call()

func btn(s,x,y,w,h,cb,selected=false):
	var b=place(Button.new(),x,y,w,h)
	b.text=trc(s)
	b.add_theme_font_override("font",sans)
	b.add_theme_font_size_override("font_size",14 if b.text.length()*9>w-7 else 16)
	b.add_theme_color_override("font_color",Color(PAPER if selected else "cdd3d6"))
	b.add_theme_color_override("font_hover_color",Color("fff0ca"))
	b.add_theme_stylebox_override("normal",style("923421" if selected else "101c25eb","e9ba76" if selected else "485459"))
	b.add_theme_stylebox_override("hover",style("613329ec","ecc88a"))
	b.add_theme_stylebox_override("pressed",style("411d1a","dab262"))
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.pressed.connect(action.bind(cb))
	return b

func hotspot(x,y,w,h,cb,tip):
	var b=btn("",x,y,w,h,cb)
	b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover",style("ffdf9310","e4b57196",2))
	b.add_theme_stylebox_override("pressed",style("ffdf932f","eac18a"))
	b.tooltip_text=tip
	return b


func nav(s,go):
	rect(0,0,1440,63,"09111aef")
	rect(0,62,1440,1,"986538")
	btn("‹    BACK",25,12,119,38,go)
	txt(s,179,6,1082,51,21,GOLD,true)
	btn("LOBBY",1295,12,120,38,menu)



func fade(y,h,up=false,strength=0.9):
	var a=GradientTexture2D.new()
	var g=Gradient.new()
	g.colors=PackedColorArray([Color(0.018,0.038,0.06,strength),Color(0.018,0.038,0.06,0.0)])
	a.gradient=g
	a.fill_from=Vector2(0,1 if up else 0)
	a.fill_to=Vector2(0,0 if up else 1)
	var tr=place(TextureRect.new(),0,y,1440,h)
	tr.texture=a
	tr.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	tr.mouse_filter=Control.MOUSE_FILTER_IGNORE

func select_line():
	var start=3 if hero>=4 else 0
	lineup=[start,(start+1)%6,(start+2)%6,(start+3)%6]
func menu():
	clear("Lobby")
	select_line()
	menu_pose(0.0,true)
	fade(0,216,false,0.94)
	fade(489,321,true,1.0)
	rect(0,680,1440,131,"091019e5")
	rect(0,680,1440,1,"b99055")
	txt("I R O N   C O U R T",336,18,768,78,56,GOLD,true)
	txt("C H A M P I O N S     /     "+MAPS[field].to_upper(),317,92,806,29,15)
	btn("‹   ROSTER",39,44,154,44,cycle_roster)
	btn("ARENAS   ›",1247,44,154,44,maps)
	for i in 4:
		var index=lineup[i]
		var x=69+i*334
		hotspot(x-14,142,305,516,open_hero.bind(index),NAMES[index]+"   /   "+GEAR[index])
		txt(NAMES[index].to_upper(),x,591,294,40,26,GOLD if index==hero else PAPER,true)
		txt(Model.CULTURE[index]+"    /    "+GEAR[index],x,629,294,30,16,"ebdcc2")
		if index==hero:rect(x+76,665,142,3,GOLD)
	btn("ARMORY",66,715,172,54,open_hero.bind(hero))
	btn("GUIDE",255,715,159,54,guide)
	var p=btn("P L A Y",478,702,484,78,setup,true)
	p.add_theme_font_override("font",serif)
	p.add_theme_font_size_override("font_size",32)
	btn("SETTINGS",1026,715,162,54,settings)
	btn("EXIT",1205,715,164,54,get_tree().quit)
	txt("LOCAL TRAINING  •  3D PREVIEW",410,781,620,26,12,"c5aa83")
func cycle_roster():
	hero=0 if hero>=4 else 4
	menu()
func menu_pose(dt,reset=false):
	time+=dt
	aim(Vector3(0,1.34,6.604),Vector3(0,0.974,0),33.6)
	for i in 4:
		var id=lineup[i]
		var f=faces[id]
		f.visible=true
		f.position=Vector3((i-1.5)*1.624,0,0)
		f.rotation.y=PI+(i-1.5)*0.103-0.155
		f.pose(0,time+id*0.52,1.0 if reset else dt)

func open_hero(i):
	hero=i
	view_all=false
	focus=false
	heading=-0.32
	stopped=false
	act=0
	time=0.0
	rebuild_motion()
func show_all():
	view_all=true
	focus=false
	select_line()
	rebuild_motion()
func zoom():
	focus=not focus
	view_all=false
	if focus:act=0
	rebuild_motion()
func weapon_panel():
	# All numbers use the same weapon and timing functions as the simulation.
	rect(32,169,378,392,"07111cef")
	rect(32,169,378,3,GOLD)
	txt(NAMES[hero].to_upper(),42,182,358,43,30,GOLD,true)
	txt(trc(Model.CULTURE[hero])+"   /   "+trc(GEAR[hero]),40,226,362,34,19)
	var reach="%.2f"%Match.REACH[hero]
	if lang in [2,3,4]:reach=reach.replace(".",",")
	var defense="Shield guard" if Model.SHIELD[hero] else "Weapon guard"
	txt(trc("Reach")+"  "+reach+" m     •     "+trc(defense),42,261,358,32,17,"c2d3d9")
	rect(53,302,336,1,"b49262")
	for i in 2:
		var attack=7+i
		var x=196+99*i
		var col=GOLD if act==attack else PAPER
		if act==attack:rect(x,307,94,241,"b27b3740")
		var title=("Quick" if i==0 else "Heavy") if lang==0 else ("Light" if i==0 else "Strong")
		txt(title,x,308,94,39,18,GOLD,true)
		var contact_ms=roundi(1000*Match.hit_time(hero,attack))
		var duration_ms=roundi(1000*Match.action_duration(hero,attack))
		var damage=Match.QUICK[hero] if i==0 else Match.HEAVY[hero]
		var values=[str(damage),str(Match.COST[attack]),str(contact_ms)+" ms",str(duration_ms-contact_ms)+" ms",str(duration_ms)+" ms"]
		for row in values.size():
			txt(values[row],x,346+row*40,94,40,18,col)
	var labels=["Damage","Stamina cost","Time to hit","Recovery","Total time"]
	for row in labels.size():
		var lab=txt(labels[row],52,346+row*40,140,40,16,"d0dde2")
		lab.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT if lang==1 else HORIZONTAL_ALIGNMENT_LEFT
		rect(52,346+row*40,337,1,"d4c39736")
	btn(trc("Train")+"   /   "+NAMES[hero].to_upper(),32,573,378,49,setup,true)

func rebuild_motion():
	clear("Motion")
	nav("Armory",menu)
	fade(63,142,false,0.88)
	fade(550,128,true,0.84)
	btn("LINEUP",88,79,132,46,show_all,view_all)
	for i in 6:btn(NAMES[i].to_upper(),234+i*162,79,151,46,open_hero.bind(i),not view_all and hero==i)
	btn("BODY" if focus else "FACE",1215,79,133,46,zoom,focus)
	if not view_all:weapon_panel()
	caption=txt("",386,130,668,46,18,GOLD)
	rect(0,660,1440,150,"09111aff")
	rect(24,661,1392,6,"4a5358")
	cursor=rect(24,661,1,6,"fac26a")
	if not view_all and act in [7,8]:
		var moment=Match.hit_time(hero,act)/duration()
		rect(22+1392*moment,656,4,16,"96f4d0")
	for i in Model.LABELS.size():btn(Model.LABELS[i],25+i*107,685,101,43,select_clip.bind(i),i==act)
	play_button=btn("RESUME" if stopped else "PAUSE",24,748,128,40,pause)
	btn(str(rate)+"×",166,748,88,40,change_speed)
	btn("ORBIT",268,748,97,40,orbit,spinning)
	txt("Drag to rotate   /   Space to pause   /   Drag the timeline to scrub",377,743,704,48,16,"b8c5c6")
	btn("FRONT",1108,748,92,40,look.bind(0.0))
	btn("SIDE",1215,748,92,40,look.bind(PI/2))
	btn("BACK",1322,748,92,40,look.bind(PI))
	animate(1.0)
func orbit():
	spinning=not spinning
	rebuild_motion()
func look(a):
	spinning=false
	heading=a
	rebuild_motion()
func select_clip(i):
	act=posmod(i,13)
	time=0.0
	stopped=false
	focus=false
	rebuild_motion()
func pause():
	stopped=not stopped
	play_button.text="RESUME" if stopped else "PAUSE"
func duration():
	if not view_all and act in [7,8]:return Match.action_duration(hero,act)
	return Model.SECONDS[act]/(1 if view_all else Match.SPEED[hero])
func scrub(x):
	if not stopped:pause()
	time=duration()*clampf((x-24)/1392.0,0,0.999)
	animate(1.0)
func animate(d):
	var deep=act in [4,8,12] or (hero==2 and act==6)
	if focus:
		aim(Vector3(0,1.748,1.51),Vector3(0,1.66,0),30.7)
	elif view_all:
		aim(Vector3(0,1.514,7.53),Vector3(0,1.03,0),38 if deep else 35)
	else:
		aim(Vector3(0,1.31,5.336),Vector3(0,1.05,0),55 if deep else 40.1)
	for i in (4 if view_all else 1):
		var id=lineup[i] if view_all else hero
		var f=faces[id]
		f.visible=true
		f.position=Vector3((i-1.5)*1.91 if view_all else 0,0,0)
		f.rotation.y=PI+heading
		var clip_time=time
		if not view_all and act in [7,8]:
			clip_time=time/duration()*Model.SECONDS[act]/Match.SPEED[id]
		f.pose(act,clip_time,d)
	if is_instance_valid(cursor):
		cursor.size.x=1392*fposmod(time/duration(),1.0)
		caption.text=("%02d / 13     "+trc(Model.LABELS[act]))%(act+1)

func maps():
	clear("Maps")
	nav(trc("Arena")+"     /     "+trc(MAPS[field]),menu)
	fade(605,206,true)
	btn("GROUND" if not map_low else "AERIAL",42,83,147,44,reverse_cam)
	btn("EXPLORE",1251,83,147,44,roam,true)
	for i in 6:btn(MAPS[i].to_upper(),33+230*i,730,221,55,show_map.bind(i),i==field)
	txt("Drag to rotate   /   Arrows to switch   /   Explore to walk inside the fence",180,675,1080,42,18)
	view_map()
func show_map(i):
	change_arena(posmod(i,6))
	cam_angle=0
	maps()
func reverse_cam():
	map_low=not map_low
	maps()
func view_map():
	if map_low:
		aim(Vector3(0,1.832,5.817).rotated(Vector3.UP,cam_angle),Vector3(0,2.4,0),64)
	else:
		aim(Vector3(0,11.475,7.15).rotated(Vector3.UP,cam_angle),Vector3(0,0.625,0),76)
func setup():
	clear("Setup")
	menu_pose(0,true)
	rect(0,0,1440,810,"070e18e9")
	nav("Training",menu)
	txt("Your champion",130,102,1180,67,35,GOLD,true)
	for i in 6:
		btn(NAMES[i].to_upper(),65+i*219,192,209,59,choose.bind(i),i==hero)
		txt(GEAR[i],65+i*219,253,209,41,17)
	txt("Arena",130,309,1180,62,35,GOLD,true)
	for i in 6:btn(MAPS[i].to_upper(),65+i*219,398,209,56,choose_map.bind(i),i==field)
	txt("Opponent",130,493,1180,46,29,GOLD,true)
	btn("‹   "+NAMES[opponent].to_upper()+"   ›",406,555,306,52,cycle_enemy)
	btn("TIMING DRILL" if duel.drill else "SPARRING",725,555,305,52,drill_toggle)
	btn("EXPLORE",339,668,285,66,roam)
	btn("START TRAINING",638,668,463,66,train,true)
	txt("A kick breaks guard",140,750,1160,33,16,"d0c2ae")
func choose(i):
	hero=i
	if opponent==hero:opponent=(hero+1)%6
	select_line()
	setup()
func choose_map(i):
	change_arena(i)
	setup()
func cycle_enemy():
	opponent=(opponent+1)%6
	if opponent==hero:opponent=(opponent+1)%6
	setup()
func drill_toggle():
	duel.drill=not duel.drill
	setup()

func switch_volume():
	volume=not volume
	if page=="Settings":
		settings()
	else:
		menu()

func toggle_window():
	var win=get_window()
	win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	settings()

func settings():
	clear("Settings")
	menu_pose(0,true)
	rect(0,0,1440,810,"080e18ea")
	nav("SETTINGS",menu)
	txt("Iron Court",184,160,1072,90,45,PAPER,true)
	btn("MENU SOUND      /      "+("ON" if volume else "OFF"),468,296,504,59,switch_volume)
	btn("DISPLAY      /      "+("FULLSCREEN" if get_window().mode==Window.MODE_FULLSCREEN else "WINDOWED"),468,373,504,59,toggle_window)
	btn("MOTION SPEED      /      "+str(rate)+"×",468,450,504,59,change_speed)
	btn("RETURN",565,577,310,55,menu,true)

func change_speed():
	rate=0.5 if rate==1.0 else (0.25 if rate==0.5 else 1.0)
	if page=="Settings":
		settings()
	else:
		rebuild_motion()


func guide():
	clear("Guide")
	menu_pose(0,true)
	rect(0,0,1440,810,"070d16eb")
	nav("GUIDE     /     TRAINING",menu)
	txt("Movement & timing",180,95,1080,74,38,GOLD,true)
	var items=[
		["W A S D   /   Arrows","Move in the arena. The duelist faces the opponent automatically."],
		["Mouse 1   /   E","Quick or heavy action. Watch the opponent’s gold timing bar."],
		["F   /   Mouse 2","Tap for a parry 33–217 ms before contact. Hold to guard."],
		["Space","Dodge in the movement direction. The evade window is 67–333 ms."],
		["Q   /   Shift","Kick or jump. A kick breaks a guard. Watch your stamina."],
		["R   /   Esc","Restart the drill or return to the menu."],
		["Explore","Hold the left mouse button and drag to turn. WASD moves freely."],
		["Armory","Choose a character, select Face or Orbit, and scrub any of 13 clips."]]
	for i in items.size():
		var y=193+i*56
		rect(124,y+46,1192,1,"876d4f71")
		txt(items[i][0],131,y,296,44,19,GOLD)
		var label=txt(items[i][1],460,y,869,44,19)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	btn("TRAINING",485,692,470,59,setup,true)
func roam():
	solo=true
	start_play()
func train():
	solo=false
	if opponent==hero:opponent=(hero+1)%6
	start_play()
func start_play():
	clear("Play")
	playing=true
	time=0.0
	solo_p=Vector2.ZERO
	solo_v=Vector2.ZERO
	solo_timer=0
	turncam=0
	body_yaw=0
	lock_angle=0
	old_event=0
	roll=0
	duel.begin(hero,opponent)
	faces[hero].visible=true
	faces[opponent].visible=not solo
	fade(0,137,false,0.93)
	fade(696,114,true,0.939)
	btn("‹  BACK",20,19,116,43,setup)
	txt(MAPS[field].to_upper(),362,9,716,34,19,GOLD,true)
	if solo:
		txt("EXPLORE    /    "+NAMES[hero].to_upper(),335,44,770,30,16)
		txt(motion_hint()+"   Move      •      Drag   Turn      •      "+key_name(10)+"   Leap      •      "+key_name(8)+"   Dodge      •      "+key_name(11)+"   Duel",39,733,1362,62,20)
		btn("TRAIN",1275,19,141,43,train,true)
		move_solo(0.01)
		return
	training_meter=place(preload("res://crest.gd").new(),155,22,380,84)
	training_meter.id=hero
	training_meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
	btn("RESET",1300,19,118,43,train)
	info=txt("",360,44,720,32,17)
	rect(565,93,310,9,"171920")
	cue=rect(565,93,1,9,GOLD)
	hint=txt("",350,111,740,51,25,GOLD,true)
	flash=rect(0,0,1440,810,"cc4c2700")
	target_title=txt("",170,671,1100,45,19)
	txt(fight_hint(),13,742,1414,44,16)
	draw_duel(1.0)
const DEFAULT_KEYS=[KEY_W,KEY_A,KEY_S,KEY_D,-1,KEY_E,KEY_F,-2,KEY_SPACE,KEY_Q,KEY_SHIFT,KEY_TAB]
const KEY_LABELS=["Forward","Left","Backwards","Right","Quick","Heavy","Guard / Parry","Guard alternate","Dodge","Kick","Leap","Target / Watch"]
const ACTION_IDS=[0,0,0,0,7,8,6,6,5,9,4,13]
var bindings=DEFAULT_KEYS.duplicate()
var master=80
var listening=-1
func key_name(i):
	var code=bindings[i]
	if code<0:return ["","LMB","RMB","Middle","Wheel up","Wheel down","Wheel left","Wheel right","Mouse 4","Mouse 5"][-code]
	return OS.get_keycode_string(code)
func down(i):
	var code=bindings[i]
	return Input.is_mouse_button_pressed(-code) if code<0 else Input.is_physical_key_pressed(code)
func binding_id(e):
	if e is InputEventKey and e.pressed and not e.echo:return int(e.physical_keycode if e.physical_keycode else e.keycode)
	if e is InputEventMouseButton and e.pressed and e.button_index in [1,2,3,8,9]:return -int(e.button_index)
	return 0
func button_action(e):
	var idx=bindings.find(binding_id(e))
	return ACTION_IDS[idx] if idx>=0 else 0
func controls():
	if recording:return Vector2.ZERO
	return Vector2(int(down(3))-int(down(1)),int(down(2))-int(down(0))).limit_length()
func defending():
	return down(6) or down(7)
func motion_hint():
	var names=[]
	for idx in range(4):names.append(key_name(idx))
	return " ".join(names)
func fight_hint():
	return motion_hint()+"   /   "+trc("Quick")+" "+key_name(4)+"    "+trc("Heavy")+" "+key_name(5)+"    "+trc("Parry")+" "+key_name(6)+"    "+trc("Dodge")+" "+key_name(8)+"    "+trc("Kick")+" "+key_name(9)+"    "+trc("Leap")+" "+key_name(10)+"    Esc"
func set_audio(level):
	master=clampi(int(level),0,100)
	volume=master>0
	AudioServer.set_bus_mute(0,not volume)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(0.001,master/100.0)))
func vec(p,h=0.0):
	return Vector3(p.x,h,p.y)
func move_solo(d):
	var axis=controls().rotated(-turncam)
	solo_v=solo_v.move_toward(axis*4.185,20.07*d)
	var f=faces[hero]
	var pose=2 if solo_v.length()>2.42 else (1 if solo_v.length()>0.202 else 0)
	var t=time
	if solo_timer>0.0:
		solo_timer-=d
		var dl=Match.LENGTH[solo_anim]
		pose=solo_anim
		t=(1.0-maxf(0,solo_timer)/dl)*Model.SECONDS[pose]/Match.SPEED[hero]
		if pose==5:solo_v=Vector2(0,-1).rotated(-body_yaw)*5.264
	if solo_v.length_squared()>0.041:
		body_yaw=lerp_angle(body_yaw,atan2(-solo_v.x,-solo_v.y),1-exp(-14*d))
	solo_p=(solo_p+solo_v*d).limit_length(Match.RADIUS)
	f.position=vec(solo_p)
	f.rotation.y=body_yaw
	f.pose(pose,t,d)
	follow(f.position,turncam,0.28)
func follow(p,angle,extra):
	var behind=Vector3(0,0,1).rotated(Vector3.UP,angle)
	var cp=p+behind*(3.92+extra)
	var r=Vector2(cp.x,cp.z).length()
	var lift=0.7*smoothstep(7.21,10.22,r)
	cp.y=1.86+lift
	# Lift the camera over the perimeter. Pull inside tall foreground props.
	var distance=3.92+extra
	for j in 8:
		var a=(j*4+2)*TAU/32
		var burner=Vector3(9.224*sin(a),0,-9.224*cos(a))
		var along=(burner-p).dot(behind)
		if along>0 and along<distance+0.62 and (p+behind*along).distance_to(burner)<0.671:
			cp.y+=0.936
	if r>10.23:
		var q=Vector2(cp.x,cp.z).limit_length(10.23)
		cp.x=q.x
		cp.z=q.y
	aim(cp,p+Vector3(0,1.08,-0.0)-behind*0.811,54+5*lift)
func step_duel(d):
	var axis=controls().rotated(-lock_angle)
	var block=not recording and defending()
	duel.step(d,axis,block)
	draw_duel(d)
func draw_duel(d):
	var player=duel.fighters[0]
	var cpu=duel.fighters[1]
	var diff=cpu.p-player.p
	lock_angle=lerp_angle(lock_angle,atan2(-diff.x,-diff.y)+0.165,1-exp(-12*d))
	for i in 2:
		var p=duel.fighters[i]
		var f=faces[p.id]
		f.position=vec(p.p)
		f.rotation.y=lerp_angle(f.rotation.y,atan2(-p.face.x,-p.face.y),1-exp(-19*d))
		f.pose(p.motion,p.sample,d)
	training_meter.hp=player.hp
	training_meter.stamina=player.energy
	training_meter.queue_redraw()
	follow(vec(player.p),lock_angle,minf(1.04,diff.length()*0.119))
	info.text=trc("Timing drill" if duel.drill else "Sparring")+"   /   %.1f m"%diff.length()
	cue.size.x=0
	hint.text=""
	if cpu.lock in Match.CONTACT and not cpu.hit:
		var t=duel.contact(cpu)-cpu.age
		cue.size.x=310*clampf(cpu.age/duel.contact(cpu),0,1)
		cue.color=Color("69e2c6" if t<=Match.PARRY_END and cpu.lock!=9 else "edb360")
		hint.text=trc("Dodge")+"   /   "+trc("Kick") if cpu.lock==9 else (trc("Parry") if t<=Match.PARRY_END and t>=Match.PARRY_START else trc(Model.LABELS[cpu.lock]))
	if duel.effect>0.0:
		hint.text=trc(duel.label)
	flash.color=Color(1.0,0.3,0.16,clampf((duel.effect-0.578)*1.11,0,0.23) if duel.label.begins_with("HIT TAKEN") else 0)
	if old_event!=duel.event:
		old_event=duel.event
		if volume:
			music.pitch_scale=1.66 if duel.label.begins_with("PARRY") else 0.62
			music.play()
	target_title.text="%s   %d          %s   %d          %s   %d"%[trc("Parry"),duel.parries,trc("Dodge"),duel.evades,trc("Kick"),duel.kicks]

func input_action(code):
	if solo:
		if solo_timer<=0.061:
			solo_anim=code
			solo_timer=Match.LENGTH[code]
	else:
		duel.queue(0,code)
func _input(e):
	if recording:return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:
			if page!="Lobby":menu()
			return
		if page=="Motion":
			match e.keycode:
				KEY_LEFT:select_clip(act-1)
				KEY_RIGHT:select_clip(act+1)
				KEY_SPACE:pause()
				KEY_0:show_all()
				KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6:open_hero(e.keycode-KEY_1)
		elif page=="Maps" and e.keycode in [KEY_LEFT,KEY_RIGHT]:
			show_map(field+(1 if e.keycode==KEY_RIGHT else -1))
		elif playing and e.physical_keycode==KEY_R and not KEY_R in bindings:start_play()
		elif page=="Lobby" and e.keycode==KEY_ENTER:setup()
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			drag=e.pressed and e.position.y>135 and e.position.y<650
			if page=="Motion":
				timeline=e.pressed and abs(e.position.y-664)<14
				if timeline:scrub(e.position.x)
				if drag and spinning:
					spinning=false
					rebuild_motion()
					drag=true
	if playing and (e is InputEventKey or (e is InputEventMouseButton and e.position.y>110)):
		var code=button_action(e)
		if code==13:
			if solo:train()
		elif code and (not solo or code in [4,5]):input_action(code)
	if e is InputEventMouseMotion:
		if drag:
			if page=="Motion":heading+=e.relative.x*0.011
			if page=="Maps":cam_angle+=e.relative.x*0.008
			if playing and solo:turncam-=e.relative.x*0.008
		if timeline and page=="Motion":scrub(e.position.x)
func _physics_process(d):
	if recording or not playing:return
	if solo:move_solo(d)
	else:step_duel(d)
func _process(d):
	if recording:return
	if page=="Lobby":menu_pose(d)
	if page=="Maps":
		if not drag:cam_angle+=d*0.067
		view_map()
	if playing:time+=d
	if page=="Motion":
		if not stopped:time+=d*rate
		if spinning:heading+=d*0.43
		animate(d)

func photograph(file):
	for j in 2:await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out+"/"+file+".png")
func showcase(k):
	clear("Cinema")
	fade(0,193,false,0.82)
	fade(592,218,true,0.921)
	txt("I R O N   C O U R T",492,14,456,62,29,GOLD,true)
	var music_name=Model.CULTURE[k].to_upper()+"     /     "+GEAR[k].to_upper()
	txt(NAMES[k].to_upper(),286,687,868,62,37,GOLD,true)
	txt(music_name,285,746,870,41,20,PAPER)
	var f=faces[k]
	f.visible=true
	f.position=Vector3.ZERO
	f.rotation.y=PI-0.45
	f.pose(0,0.782)
	aim(Vector3(0,1.176,4.353),Vector3(0,1.087,0),37.5)
	fill.light_energy=0.46
	rim.light_energy=0.56

func record():
	await get_tree().process_frame
	if "--proof" in args:
		await photograph("Lobby")
		cycle_roster()
		await photograph("Lobby2")
		for i in 6:
			change_arena(i)
			showcase(i)
			await photograph(NAMES[i])
			open_hero(i)
			zoom()
			await photograph(NAMES[i]+"-detail")
		show_map(2)
		await photograph("Maps")
		hero=0
		choose(0)
		await photograph("Setup")
		train()
		for j in 72:step_duel(1.0/60)
		await photograph("Training")
		roam()
		await photograph("Explore")
		guide()
		await photograph("Guide")
	else:
		for i in 6:
			change_arena(i)
			clear("Cinema")
			var f=faces[i]
			f.position=Vector3.ZERO
			f.visible=true
			f.pose(0,0.5)
			fade(0,164,false,0.82)
			fade(611,199,true,0.875)
			txt("I R O N    C O U R T",353,19,734,63,29,GOLD,true)
			txt(MAPS[i].to_upper(),143,676,1154,69,38,PAPER,true)
			txt("ARENA    /    0"+str(i+1),371,745,698,38,19,GOLD)
			var fps=24.0
			for j in 216:
				var t=j/fps
				if j<72:
					var v=j/71.0
					var a=-0.694+v*1.186
					f.rotation.y=PI+a
					f.pose(0,t,1.0/fps)
					var y=11.691-8.812*smoothstep(0.0,1.0,v)
					var z=7.35-0.8*v
					aim(Vector3(0,y,z).rotated(Vector3.UP,a),Vector3(0,0.866+v*0.9,0),73.0-10*v)
				else:
					if j==72:showcase(i)
					var u=(j-72)/fps
					var yaw=-0.47+u*0.184
					var clip=0
					var sample=u
					if u<1.53:
						clip=2
						yaw=1.311-u*0.38
					elif u<2.77:
						clip=5
						sample=Model.SECONDS[clip]*(u-1.53)/1.24/Match.SPEED[i]
					elif u<3.96:
						clip=6
						sample=Model.SECONDS[clip]*(u-2.77)/1.19/Match.SPEED[i]
					elif u<5.13:
						clip=7 if i%2==0 else 9
						sample=Model.SECONDS[clip]*(u-3.96)/1.17/Match.SPEED[i]
					var rot=0.519*sin(u*0.996)
					aim(Vector3(0,1.25,4.736).rotated(Vector3.UP,rot),Vector3(0,1.046,0),38.76)
					f.rotation.y=lerp_angle(f.rotation.y,PI+yaw+rot,0.28)
					f.pose(clip,sample,1.0/fps)
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg(out+("/%05d.jpg"%frame),0.942)
				frame+=1
			print("Chapter ",i+1,": ",frame," frames")
	get_tree().quit()

func test_show():
	recording=true
	volume=false
	for i in 6:
		change_arena(i)
		open_hero(i)
		zoom()
		for c in 13:
			select_clip(c)
			for s in 7:
				scrub(s*220+30)
				for m in faces[i].wrists+faces[i].feet:
					assert(m.global_transform.is_finite())
		show_all()
		look(0.69)
		maps()
		reverse_cam()
		choose(i)
		roam()
		solo_p=Vector2(12,9)
		move_solo(0.016)
		assert(solo_p.length()<8)
		train()
		for t in 360:
			if t%60==0:input_action(5+(t/60)%5)
			step_duel(1.0/60)
		await get_tree().process_frame
	guide()
	settings()
	change_speed()
	switch_volume()
	menu()
	print("VISUAL TESTS PASS • 6 fighters • 13 clips • 6 arenas • local training")
	get_tree().quit()
