extends "res://review.gd"
const Net=preload("res://room.gd")
const Fight=preload("res://battle.gd")
const CRESTS=["d95743","4484cd","55b183","c49b4d","aa76d3","589eb0"]
const HOUSES=["Red","Blue","Green","Gold","Purple","Sky blue"]
const MAP_FILES=["Sun-Court","Frosthold","Peacock-Gate","Lion-Keep","Palm-Souk","Golden-Portico"]
var room
var current
var username=""
var nickname:LineEdit
var invite:LineEdit
var error_line:Label
var status_line:Label
var actor_tag:Label
var code_line:LineEdit
var part=-99
var last_page=""
var action_code=0
var hp=[]
var names=[]
var hp_tags=[]
var squad=[]
var username_at_enter=""
var focus_index=0
var last_hit=0
var missed=0.0
var clocktime=0.0
var anim_elapsed=0.0
var playnote
var overlay=false
var mtip
var headers=[]
var watch=-1
var flash_time=0.0
var map_target=""
var need_draw=false
var record_preview=false
var initial_field=0
var intro_offset=0.0
var warned=""
var live_look=0.0
var leave_open=false
var cached_pitch=0.0
var damage_audio=[]
var reserves=[]
var sound_gate=0.0
var previous_hp=100
var match_hint
var team_note=""
var spin_time=0.0
var lag=0.0

func _ready():
	var config=ConfigFile.new()
	if OS.get_cmdline_user_args().is_empty() and config.load("user://court.ini")==OK:
		username=str(config.get_value("profile","tag","")).left(14)
		hero=clampi(int(config.get_value("profile","hero",0)),0,5)
		lang=clampi(int(config.get_value("profile","lang",0)),0,5)
		var saved=config.get_value("profile","bindings",[])
		if saved is Array and saved.size()==12:
			var safe=true
			for c in saved:
				if c is not int or (c<=0 and c not in [-1,-2,-3,-8,-9]) or c==KEY_ESCAPE or saved.count(c)!=1:safe=false
			if safe:bindings=saved
		initial_field=clampi(int(config.get_value("profile","arena",0)),0,5)
	setup_mixer(config)
	super._ready()
	music.bus=Speech.SFX
	add_child(radio)
	if DisplayServer.get_name()!="headless" and (args.is_empty() or "--test-room" in args):radio.boot()
	if args.is_empty():
		get_tree().auto_accept_quit=false
		get_window().close_requested.connect(shutdown)
	if initial_field and not recording:
		change_arena(initial_field)
		menu()
	sound_bank()
	if "--screen" in args or "--entry" in args:
		recording=true
		volume=false
		call_deferred("preview")
	if "--matchcheck" in args:
		recording=true
		volume=false
		call_deferred("game_check")
func persist():
	if recording or not args.is_empty():return
	var cfg=ConfigFile.new()
	cfg.set_value("profile","tag",username)
	cfg.set_value("profile","hero",hero)
	cfg.set_value("profile","arena",field)
	cfg.set_value("profile","lang",lang)
	save_levels(cfg)
	cfg.set_value("profile","bindings",bindings)
	cfg.save("user://court.ini")
var stopping=false
func shutdown():
	if stopping:return
	stopping=true
	recording=true
	if room:room.stop()
	radio.reset()
	for p in radio.get_children()+damage_audio+[music]:
		if is_instance_valid(p) and p is AudioStreamPlayer:
			p.stop()
			p.stream=null
	await get_tree().create_timer(0.38).timeout
	get_tree().quit()
func _exit_tree():
	for a in damage_audio:a.stop()
	music.stop()
	radio.silence()
	if room:room.stop()
func sound_bank():
	for kind in 4:
		var s=AudioStreamWAV.new()
		s.format=AudioStreamWAV.FORMAT_16_BITS
		s.mix_rate=24000
		var pcm=PackedByteArray()
		pcm.resize(36000)
		var prev=0.0
		for i in 18000:
			var t=i/24000.0
			var noise=randf_range(-1,1)
			prev=lerpf(prev,noise,0.147)
			var val=0.0
			match kind:
				0:val=(prev*1.9+0.38*sin(TAU*(87-61*t)*t))*exp(-12*t)
				1:val=(0.36*sin(5843*t)+0.23*sin(10222*t)+0.21*sin(15618*t)+noise*exp(-40*t))*exp(-6*t)
				2:val=prev*1.96*sin(PI*minf(1,t/0.425))*exp(-3*t)
				3:val=(sin(364*t)+0.33*sin(486*t)+0.27*sin(735*t)+0.42*prev)*exp(-4.37*t)
			pcm.encode_s16(i*2,clampi(int(val*23600*minf(t*760,1)),-32765,32765))
		s.data=pcm
		var a=AudioStreamPlayer.new()
		add_child(a)
		a.bus=Speech.SFX
		a.stream=s
		a.volume_db=-9.5
		damage_audio.append(a)
func fx_play(i):
	if volume and not recording and damage_audio.size()>i:damage_audio[i].play()
func signature(i):
	return NAMES[i].to_upper()+"   /   "+GEAR[i].to_upper()
func soft(s,x,y,w,h,cb):
	var a=btn(s,x,y,w,h,cb)
	a.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	a.add_theme_stylebox_override("hover",style("ffd49316","d2ad784d",1))
	a.add_theme_font_override("font",serif)
	a.add_theme_font_size_override("font_size",19)
	a.add_theme_color_override("font_color",Color(PAPER))
	return a
func ribbon(x,y,w):
	rect(x,y,w,1,"bb966278")
	var q=rect(x+w/2-3,y-3,7,7,GOLD)
	q.pivot_offset=Vector2(3.5,3.5)
	q.rotation=PI/4
func panel(p,heading_text,back=menu):
	clear(p)
	menu_pose(0,true)
	if p=="Pick":
		fade(0,209,false,0.97)
		fade(376,434,true,0.98)
	else:rect(0,0,1440,810,"060d15ec")
	soft("‹   Back",36,31,139,47,back)
	txt(heading_text,230,25,980,60,35,GOLD,true)
	ribbon(343,100,754)
func field_edit(x,y,w,s,placeholder,limit):
	var a=place(LineEdit.new(),x,y,w,56)
	a.max_length=limit
	a.placeholder_text=trc(placeholder)
	a.text=s
	a.add_theme_stylebox_override("normal",style("0d1924","695544",1))
	a.add_theme_stylebox_override("focus",style("172432","e8c180",1))
	a.add_theme_color_override("font_color",Color(PAPER))
	a.add_theme_font_size_override("font_size",20)
	a.alignment=HORIZONTAL_ALIGNMENT_CENTER
	return a
func menu():
	listening=-1
	lines.clear()
	salute.clear()
	hot_menu=false
	writing=false
	radio.reset()
	if room:
		room.stop()
		room=null
		current=null
	clear("Lobby")
	select_line()
	menu_pose(0,true)
	fade(0,294,false,0.98)
	fade(480,330,true,1.0)
	rect(0,708,1440,102,"070e17df")
	rect(84,708,1272,1,"cfa1678c")
	ribbon(196,99,172)
	ribbon(1072,99,172)
	txt("I R O N   C O U R T",332,37,776,117,63,GOLD,true)
	txt("V13",1347,20,66,34,16,"c3a97a")
	for i in 6:
		txt(Model.CULTURE[i],40+i*227,606,224,54,23,GOLD,true)
		hotspot(40+i*227,162,224,488,open_hero.bind(i),trc(GEAR[i]))
	soft("Armory",66,728,215,54,open_hero.bind(hero))
	soft("Guide",296,728,179,54,guide)
	var p=btn("Play",522,706,396,80,setup,true)
	p.add_theme_font_override("font",serif)
	p.add_theme_font_size_override("font_size",33)
	soft("Settings",951,728,233,54,settings)
	soft("Exit",1191,728,180,54,shutdown)
	if warned:
		txt(warned,110,142,1220,42,19,"ffbd7b")
		warned=""
func select_line():
	lineup=[0,1,2,3] if hero<4 else [3,4,5,0]
func cycle_roster():
	hero=0 if hero>=4 else 4
	menu()
func lineup_camera(height,distance,target_y,angle):
	# All six sets share the same inner fence. Keep the screen width of the lineup
	# while moving the lens in front of every post, brazier and parapet.
	var inside=minf(distance,6.85)
	var fov=rad_to_deg(2.0*atan(tan(deg_to_rad(angle)*0.5)*distance/inside))
	aim(Vector3(0,height,inside),Vector3(0,target_y,0),fov)
func menu_pose(dt,reset=false):
	time+=dt
	var picking=page=="Pick"
	var y=0.414 if picking else 1.029
	lineup_camera(1.416,8.43,y,37.0)
	fill.light_energy=0.471
	rim.light_energy=0.572
	for i in 6:
		var f=faces[i]
		f.visible=true
		f.position=Vector3((i-2.5)*1.58,0,0)
		f.rotation.y=PI
		f.pose(0,time+i*0.52,1.0 if reset else dt)
func setup():
	if room:
		room_screen()
		return
	panel("Setup","Play")
	txt("Player name",344,185,752,43,22,GOLD)
	nickname=field_edit(426,249,588,username if username else "Player","",14)
	nickname.text_changed.connect(rename_player)
	ribbon(223,378,994)
	btn("Create room",133,425,376,72,host_internet,true)
	btn("Join with code",533,425,376,72,join_menu)
	btn("Play with bots",933,425,376,72,host_local)
	txt("2–6 players",126,507,390,40,17)
	txt("No account needed",526,507,390,40,17)
	txt("Offline",926,507,390,40,17)
	txt("Choose your champion in the room. Keep your invite private.",60,571,1320,48,19,"b7c3cb")
	txt("Test relay • HiveMQ / EMQX • Use a nickname",60,620,1320,39,16,GOLD)
	soft("Practice & timing",342,689,371,63,practice)
	soft("Explore arenas",737,689,371,63,choose_gallery)
func hero_tag():
	return username if not username.is_empty() else "Player"
func rename_player(s):
	username=s
func pick_setup(i):
	hero=i
	selected=i>=4
	persist()
	setup()
func practice():
	if opponent==hero:opponent=(hero+1)%6
	super.setup()
func choose(i):
	hero=i
	if opponent==hero:opponent=(hero+1)%6
	select_line()
	practice()
func choose_map(i):
	change_arena(i)
	practice()
func cycle_enemy():
	opponent=(opponent+1)%6
	if opponent==hero:opponent=(opponent+1)%6
	practice()
func drill_toggle():
	duel.drill=not duel.drill
	practice()
func choose_gallery():
	map_target="explore"
	gallery()
func picture(i,x,y,w,h):
	var a=place(TextureRect.new(),x,y,w,h)
	a.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	a.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	a.mouse_filter=Control.MOUSE_FILTER_IGNORE
	a.texture=load("res://maps/"+MAP_FILES[i]+".png")
	a.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return a
func gallery():
	var back=room_screen if room else setup
	panel("Gallery","Choose arena",back)
	for i in 6:
		var x=55+(i%3)*448
		var y=138+(i/3)*307
		rect(x-3,y-3,440,280,GOLD if field==i else "4a5155")
		picture(i,x,y,434,226)
		rect(x,y+226,434,48,"0c141c")
		txt(MAPS[i].to_upper(),x+4,y+226,427,48,20,GOLD if field==i else PAPER,true)
		hotspot(x,y,434,274,choose_location.bind(i),MAPS[i])
	txt("Select an arena to continue",220,750,1000,33,17,"bfc5cb")
func choose_location(i):
	change_arena(i)
	persist()
	if room:
		current.board=i
		room.sync_room()
		room_screen()
	else:
		cam_angle=0
		maps()
func build_room():
	room=Net.new()
	current=room.sim
	room.chat.connect(receive_chat)
	room.changed.connect(room_changed)
	room.dropped.connect(on_drop)
	persist()
func host_local():
	build_room()
	room.host(hero_tag(),hero,field)
	current.bots(3)
	room_screen()
func host_internet():
	build_room()
	var failure=room.host(hero_tag(),hero,field,true)
	if failure:
		on_drop(failure)
		return
	room_screen()
func join_menu():
	panel("Join","Join room",setup)
	txt("Enter the 8-character code.",205,226,1030,63,26,PAPER,true)
	invite=field_edit(467,326,506,"","ABCD-2345",82)
	invite.text_direction=Control.TEXT_DIRECTION_LTR
	invite.add_theme_font_size_override("font_size",28)
	invite.grab_focus()
	invite.text_submitted.connect(func(_s):connect_new())
	btn("PASTE",358,430,210,61,put_code)
	btn("JOIN ROOM",581,430,500,61,connect_new,true)
	error_line=txt("",193,529,1054,49,21,"ecca8e")
func put_code():
	invite.text=DisplayServer.clipboard_get().strip_edges().left(82)
func connect_new():
	if room:return
	build_room()
	var failure=room.join(invite.text,hero_tag(),hero)
	if failure:
		room.stop()
		room=null
		current=null
		error_line.text=trc(failure)
	else:
		panel("Connecting","Join room",menu)
		txt("Connecting to the host…",0,342,1440,82,32,PAPER,true)
func on_drop(note):
	if room and room.role=="guest":
		var retry_code=room.code
		menu()
		join_menu()
		invite.text=retry_code
		invite.select_all()
		error_line.text=trc(note)
		return
	warned=note
	menu()
func room_changed():
	need_draw=true
func team_name(side):
	return HOUSES[side]
func table_title():
	var sizes={}
	for p in current.roster:sizes[p.side]=sizes.get(p.side,0)+1
	var parts=PackedStringArray()
	for i in 6:
		if sizes.has(i):parts.append(str(sizes[i]))
	return "  ×  ".join(parts) if current.teams else trc("Free for all")
const Speech=preload("res://voice.gd")
var radio=Speech.new()
var lines=[]
var field_chat:LineEdit
var caption_chat:Label
var mic_btn:Button
var hot_menu=false
var writing=false
var last_talk=0.0
var hp_last=[]
var salute={}
var choice_slot=0
var title_card
var face_stats
var voice_panel
const CALLS=["Greetings!","Follow me!","Help me!","Well fought!","Too slow!","To victory!"]
const MIC=["Mic off","Hold V","Open mic"]
func crew_pose(dt):
	time+=dt
	var count=current.roster.size()
	var spacing=1.83
	var z=9.4
	lineup_camera(1.28,z,0.05,37.7)
	fill.light_energy=0.53
	rim.light_energy=0.63
	for i in count:
		var p=current.roster[i]
		var f=faces[p.skin]
		f.visible=true
		f.position=Vector3((i-(count-1)*0.5)*spacing,0,0)
		f.rotation.y=PI
		var ago=time-salute.get(p.skin,-5.0)
		if ago<1.6:f.pose(12,ago*1.72,dt)
		else:f.pose(0,time+p.skin*0.52,dt)
func room_screen():
	if not room:return
	var draft=field_chat.text if is_instance_valid(field_chat) and page=="Room" else ""
	var focus_chat=writing and page=="Room"
	need_draw=false
	change_arena(current.board)
	var owner=room.role!="guest"
	clear("Room")
	hot_menu=false
	writing=false
	var mine=current.index_for(room.slot)
	if mine<0:return
	hero=current.roster[mine].skin
	crew_pose(1)
	fade(0,196,false,0.96)
	fade(356,180,true,0.99)
	rect(0,531,1440,279,"080f17f8")
	rect(0,531,1440,2,"b18a57")
	soft("‹  Back",18,22,126,48,menu)
	if room.role!="offline":
		code_line=field_edit(423,20,345,room.code if room.code else trc("Connecting…"),"",96)
		code_line.text_direction=Control.TEXT_DIRECTION_LTR
		code_line.add_theme_font_size_override("font_size",26)
		code_line.editable=false
		btn("Copy invite",784,20,232,56,copy_invite).disabled=room.code.is_empty()
	else:txt("Training with bots",196,20,1048,59,28,GOLD,true)
	mic_btn=btn(MIC[radio.mode],1193,22,212,51,mic_cycle)
	var n=current.roster.size()
	for i in n:
		var p=current.roster[i]
		var x=720+(i-(n-1)*0.5)*231-109
		txt(p.tag+("  •" if i==mine else ""),x,401,218,40,22,PAPER,true)
		var civ=trc(Model.CULTURE[p.skin])
		txt(civ+("  ✓" if p.taken else ""),x,442,218,33,16,GOLD)
		if current.teams and (i==mine or owner):
			var t=btn(trc(HOUSES[p.side])+"  ›",x+19,480,180,40,next_side.bind(i))
			t.add_theme_stylebox_override("normal",style(Color(CRESTS[p.side]).darkened(0.52),CRESTS[p.side]))
		else:txt(HOUSES[p.side] if current.teams else ("BOT" if p.bot else "Solo"),x,479,218,39,16,CRESTS[p.side] if current.teams else "c3c9cc")
		if (i==mine or (owner and p.bot)) and not current.shuffle:hotspot(x,112,218,360,pick_popup.bind(p.slot),civ)
	draw_chat(false)
	field_chat.text=draft
	if focus_chat:open_chat()
	var choose=btn("Random" if current.shuffle else "Choose your champion",488,551,464,53,pick_popup.bind(room.slot),true)
	choose.disabled=current.shuffle
	if owner:
		btn("− "+trc("Bot"),488,617,104,46,add_bot.bind(-1))
		btn("+ "+trc("Bot"),601,617,104,46,add_bot.bind(1))
		btn(trc("Random")+"   "+trc("On" if current.shuffle else "Off"),715,617,237,46,toggle_random,current.shuffle)
		btn("Free for all",488,675,222,46,format_mode.bind(0),not current.teams)
		btn("Teams",720,675,232,46,format_mode.bind(2),current.teams)
		if current.teams:
			btn("2 ×",488,731,87,46,format_mode.bind(2))
			btn("3 ×",584,731,87,46,format_mode.bind(3))
			txt(table_title(),677,730,277,49,21,GOLD,true)
		else:txt(trc("Players")+"     "+str(n)+" / 6",488,735,464,40,18,GOLD)
	else:
		txt(table_title(),488,627,464,56,27,GOLD,true)
		txt("Random" if current.shuffle else "Waiting for host",488,690,464,49,18)
	picture(field,988,552,418,144)
	rect(988,646,418,50,"091019d9")
	txt(trc(MAPS[field])+("    ›" if owner else ""),990,648,414,47,19,GOLD,true)
	if owner:
		hotspot(988,552,418,144,gallery,trc("Arena"))
		btn("Start match",988,708,418,66,begin_match,true)
	else:txt("Waiting for host",988,708,418,66,21,PAPER,true)
	error_line=txt(team_note,119,78,1202,39,17,GOLD)
	if not team_note and room.role=="guest":error_line.text=trc("Players")+"   "+str(n)+" / 6"
	team_note=""
func toggle_random():
	current.shuffle=not current.shuffle
	if current.shuffle:current.randomize_skins()
	room.sync_room()
func pick_popup(which):
	if current.shuffle:return
	choice_slot=which
	panel("Pick","Choose your champion",room_screen)
	var i=current.index_for(which)
	if i<0:room_screen();return
	for k in 6:
		var x=52+k*224
		var taken=false
		for p in current.roster:
			if p.slot!=which and p.skin==k and p.taken:taken=true
		var b=btn(Model.CULTURE[k],x,508,211,56,claim_kit.bind(k),current.roster[i].skin==k)
		b.disabled=taken
		txt("Taken" if taken else GEAR[k],x,574,211,44,18,GOLD if not taken else "cb7361")
		if taken:rect(x,146,211,355,"060c16a9")
		hotspot(x,145,211,355,claim_kit.bind(k) if not taken else blocked,trc(Model.CULTURE[k]))
	if current.roster[i].taken:btn("Release",486,685,468,62,claim_kit.bind(-2))
	error_line=txt("",135,627,1170,40,19,GOLD)
func blocked():
	error_line.text=trc("Taken")
func claim_kit(k):
	if choice_slot==room.slot:room.select(k,-1)
	elif room.role!="guest":
		current.pick(choice_slot,k)
		room.sync_room()
	room_screen()
func mic_cycle():
	if not room or room.role=="offline":
		if is_instance_valid(error_line):error_line.text=trc("Online only")
		return
	radio.mode=(radio.mode+1)%3
	radio.silence()
	refresh_mic()
func refresh_mic():
	if is_instance_valid(mic_btn):mic_btn.text=("●  " if radio.active else "")+trc(MIC[radio.mode])
func receive_chat(s,kind,value):
	if not room:return
	var idx=current.index_for(s)
	if idx<0:return
	var player=current.roster[idx]
	if kind==2:
		if s!=room.slot:radio.listen(s,value)
		return
	var words=str(value)
	if kind==1:
		var rally=int(value)==5 and player.skin in [3,4]
		radio.say(player.skin,int(value),rally)
		salute[player.skin]=time
		words=trc("Stand your ground, men! With me! To victory!" if rally else CALLS[int(value)])
	lines.append(player.tag+"   ›   "+words)
	if lines.size()>30:lines.pop_front()
	last_talk=Time.get_ticks_msec()*0.001
	paint_chat()
func paint_chat():
	if not is_instance_valid(caption_chat):return
	var visible_lines=PackedStringArray()
	var remaining=5
	for j in range(lines.size()-1,-1,-1):
		var raw=lines[j]
		var needed=ceili(raw.length()/32.0)
		if remaining<needed and visible_lines.size()>0:break
		visible_lines.insert(0,raw)
		remaining-=needed
	caption_chat.text="\n".join(visible_lines)
	caption_chat.visible=true
func draw_chat(in_game):
	var y=596 if in_game else 554
	if not in_game:rect(31,553,425,135,"121f2b")
	caption_chat=txt("",45,y,399,123,16,PAPER)
	caption_chat.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	caption_chat.vertical_alignment=VERTICAL_ALIGNMENT_BOTTOM
	caption_chat.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	caption_chat.clip_text=true
	caption_chat.max_lines_visible=5
	paint_chat()
	var yy=722 if in_game else 702
	field_chat=field_edit(32,yy,300,"",trc("Chat")+"   ↵",110)
	field_chat.add_theme_font_size_override("font_size",16)
	field_chat.text_submitted.connect(post_chat)
	field_chat.focus_entered.connect(func():writing=true)
	field_chat.focus_exited.connect(func():writing=false)
	field_chat.visible=not in_game
	if not in_game:btn("Y  /  "+trc("Calls"),342,yy,116,56,call_panel)
func open_chat():
	if not is_instance_valid(field_chat):return
	field_chat.visible=true
	writing=true
	field_chat.grab_focus()
	field_chat.caret_column=field_chat.text.length()
func close_chat():
	field_chat.release_focus()
	writing=false
	if page=="Match":field_chat.hide()
func post_chat(v):
	if v.strip_edges().length():room.talk(0,v.left(110))
	field_chat.text=""
	close_chat()
func call_panel():
	if hot_menu:close_calls();return
	hot_menu=true
	voice_panel=place(Control.new(),0,0,1440,810)
	voice_panel.mouse_filter=Control.MOUSE_FILTER_STOP
	var first=ui.get_child_count()
	rect(0,0,1440,810,"070e18ce")
	txt("Calls",143,138,1154,74,35,GOLD,true)
	for j in 6:
		btn(str(j+1)+"    "+trc(CALLS[j]),288+(j%2)*439,256+(j/2)*94,422,75,shout.bind(j))
	btn("Back",539,604,362,59,close_calls)
	for j in range(ui.get_child_count()-1,first-1,-1):
		var a=ui.get_child(j)
		a.reparent(voice_panel)
		voice_panel.move_child(a,0)
func shout(id):
	close_calls()
	room.talk(1,id)
func close_calls():
	hot_menu=false
	if is_instance_valid(voice_panel):voice_panel.queue_free()
func copy_invite():
	if room.code:
		DisplayServer.clipboard_set(room.code)
		error_line.text=trc("Room code copied")
func next_side(i):
	var p=current.roster[i]
	if p.slot==room.slot:room.select(-1,(p.side+1)%6)
	elif room.role!="guest":
		current.swap_team(p.slot)
		room.sync_room()
func add_bot(diff):
	if diff>0:current.bots(1)
	else:
		for i in range(current.roster.size()-1,-1,-1):
			if current.roster[i].bot:
				current.roster.remove_at(i)
				break
	room.sync_room()
func format_mode(groups):
	current.set_teams(groups>0,maxi(2,groups))
	room.sync_room()
func begin_match():
	if room.role=="host" and room.code.is_empty():
		error_line.text=trc("The room is still connecting.")
		return
	if not room.start():error_line.text=trc("Add another player and make sure at least two sides are represented.")
func refresh_room():
	if not room or not room.joined:return
	if current.state=="lobby":
		if page in ["Match","Entry","Result"]:lines.clear()
		if (need_draw and page!="Gallery") or page in ["Connecting","Match","Entry","Result"]:room_screen()
		return
	if current.state=="intro":
		if page!="Entry":start_intro()
	elif current.state=="fight":
		if page!="Match":start_round()
	elif current.state=="result" and page!="Result":
		# The winner is already authoritative. Let the final fall finish on screen.
		if page!="Match" or current.timer>=1.55:result()
	need_draw=false

func start_intro():
	lines.clear()
	writing=false
	hot_menu=false
	if room.role!="offline":radio.silence()
	change_arena(current.board)
	arena.layout_floor(current.layout_seed)
	clear("Entry")
	need_draw=false
	action_code=0
	part=-99
	overlay=false
	previous_hp=100
	flash_time=0
	leave_open=false
	last_hit=0
	clocktime=0
	show_intro(0.01)
func show_intro(d):
	var t=current.timer
	var count=current.roster.size()
	if t<0:
		if part!=-2:
			part=-2
			clear("Entry")
			rect(0,0,1440,810,"080e16")
			picture(field,0,0,1440,810)
			rect(0,0,1440,810,"050b13aa")
			txt(MAPS[field],60,76,1320,104,57,GOLD,true)
			txt(table_title(),147,183,1146,59,32,PAPER,true)
			ribbon(407,290,626)
			txt("Last team standing wins" if current.teams else "Last fighter standing wins",34,337,1372,98,46,PAPER,true)
			txt(trc("Guard")+"   "+key_name(6)+"      •      "+trc("Dodge")+"   "+key_name(8)+"      •      "+trc("Kick")+"   "+key_name(9),90,514,1260,58,27,GOLD,true)
			title_card=rect(348,695,744,5,GOLD)
		title_card.size.x=744*(1+t/Fight.BRIEF)
		return
	var phase=min(int(t/Fight.INTRO),count)
	var after=t-count*Fight.INTRO
	if after>=Fight.GROUP:phase=count+1
	if phase!=part:
		part=phase
		clear("Entry")
		fade(0,183,false,0.87)
		fade(546,264,true,0.979)
		rect(0,0,1440,19,"080c11")
		rect(0,790,1440,20,"080c11")
		txt("I R O N    C O U R T     /     "+trc(MAPS[field]),105,34,1230,54,23,GOLD,true)
		if part<count:
			var p=current.roster[part]
			var id=p.skin
			faces[id].visible=true
			faces[id].position=Vector3.ZERO
			faces[id].pose(0,0.217*id)
			txt("%02d   /   %02d"%[part+1,count],88,385,176,41,20,GOLD,true)
			ribbon(99,438,150)
			txt(trc(Model.CULTURE[id])+"     /     "+trc(GEAR[id]),215,640,1010,44,21,GOLD,true)
			txt(p.tag,241,681,958,74,52,PAPER,true)
			if current.teams:txt(HOUSES[p.side].to_upper(),215,750,1010,28,18,CRESTS[p.side])
			fx_play(3)
		else:
			if part==count:
				txt(table_title().to_upper(),102,683,1236,76,45,GOLD,true)
				for i in count:
					var f=faces[current.roster[i].skin]
					f.visible=true
					f.pose(0,i*0.19)
			else:
				status_line=txt("",238,232,964,280,130,GOLD,true)
				txt("LAST SIDE STANDING" if current.teams else "LAST SURVIVOR",135,689,1170,66,33,PAPER,true)
				for i in count:
					var p=current.roster[i]
					faces[p.skin].visible=true
					faces[p.skin].position=vec(current.fighters[i].p)
					faces[p.skin].rotation.y=atan2(-current.fighters[i].face.x,-current.fighters[i].face.y)
	if part<count:
		var u=fposmod(t,Fight.INTRO)/Fight.INTRO
		var id=current.roster[part].skin
		var f=faces[id]
		var a=lerpf(-0.76,0.36,smoothstep(0,1,u))+id*0.675
		var radius=lerpf(4.62,3.257,smoothstep(0,1,u))
		f.position=Vector3(0,0,0.056*sin(PI*u)).rotated(Vector3.UP,a)
		f.rotation.y=PI+id*0.675-0.108
		var clip=[6,7,5,6,7,9][id]
		var v=clampf((u-0.11)*1.46,0.0,1.0)
		f.pose(clip,v*Model.SECONDS[clip]/Match.SPEED[id],d)
		aim(Vector3(0,1.004+0.317*u,radius).rotated(Vector3.UP,a),Vector3(0,1.054+0.173*u,0),41.6)
		fill.light_energy=0.546
		rim.light_energy=0.48
	elif part==count:
		for i in count:
			var f=faces[current.roster[i].skin]
			f.position=Vector3((i-(count-1)*0.5)*1.53,0,0)
			f.rotation.y=PI+0.109*(i-(count-1)*0.5)
			f.pose(0,i*0.37+t,d)
		lineup_camera(1.304,max(5.169,count*1.42)+after*0.3,1.017,39.6)
		fill.light_energy=0.41
	else:
		var rem=after-Fight.GROUP
		status_line.text=str(clampi(3-int(rem),1,3))
		for p in current.roster:faces[p.skin].pose(0,t,d)
		aim(Vector3(0,10.624,6.854).rotated(Vector3.UP,rem*0.168),Vector3.ZERO,65)
func me():
	return maxi(0,current.index_for(room.slot))
func start_round():
	writing=false
	hot_menu=false
	clear("Match")
	change_arena(current.board)
	arena.layout_floor(current.layout_seed)
	current.timer=maxf(current.timer,0)
	lock_angle=0
	last_hit=0
	action_code=0
	watch=me()
	hp_gain=0
	leave_open=false
	hp=[]
	hp_tags=[]
	names=[]
	squad=[]
	reserves=[]
	for i in current.fighters.size():
		var p=current.fighters[i]
		var f=faces[p.id]
		f.visible=true
		f.position=vec(p.p)
		f.rotation.y=atan2(-p.face.x,-p.face.y)
		f.pose(0,0)
		if i==me():lock_angle=f.rotation.y+0.48
	fade(0,152,false,0.84)
	fade(690,120,true,0.85)
	face_stats=place(preload("res://crest.gd").new(),31,26,380,84)
	face_stats.id=current.fighters[me()].id
	face_stats.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hp_last=[]
	for i in current.roster.size():
		var p=current.roster[i]
		var col=CRESTS[p.side] if current.teams else "ffcf89"
		hp_tags.append(txt(p.tag,0,0,218,36,17,col))
		hp_last.append(current.fighters[i].hp)
	status_line=txt("",370,29,701,43,20,PAPER)
	playnote=txt("",301,101,838,47,25,GOLD,true)
	match_hint=txt("",1016,30,392,44,16)
	flash=rect(0,0,1440,810,"bb1b0700")
	txt("↵   "+trc("Chat")+"     Y   "+trc("Calls")+"      M   "+trc("Microphone")+"      Esc   "+trc("Menu"),353,753,1055,43,17,"f4e3bf")
	draw_chat(true)
	draw_battle(1.0)
func local_feed():
	if page!="Match" or not room or room.closed:return
	var axis=controls().rotated(-lock_angle)
	var guard=defending()
	if leave_open or hot_menu or writing:
		action_code=0
		axis=Vector2.ZERO
		guard=false
	if recording:guard=false
	room.feed(axis,guard,action_code)
	action_code=0
func draw_battle(d):
	var own=me()
	var lineup_state=room.motion.view(current) if room.role=="guest" else current.fighters
	var person=lineup_state[own]
	if person.hp>0:watch=own
	elif watch<0 or current.fighters[watch].hp<=0:
		for i in current.fighters.size():
			if current.fighters[i].hp>0:
				watch=i
				break
	var subject=lineup_state[watch]
	var center=faces[subject.id]
	var t=subject.target
	if t>=0 and lineup_state[t].hp>0:
		var diff=lineup_state[t].p-subject.p
		lock_angle=lerp_angle(lock_angle,atan2(-diff.x,-diff.y)+0.491,1-exp(-8*d))
	for i in current.fighters.size():
		var f=lineup_state[i]
		var body=faces[f.id]
		var rate=58.0 if room.role=="guest" and i==own else 24.0
		var sample=f.sample
		var pos=f.p
		if f.hp<=0:
			if current.state=="result":sample=maxf(sample,current.timer/Match.SPEED[f.id])
			pos=pos.lerp(pos.limit_length(6.78),smoothstep(0.0,0.87,sample))
		body.position=body.position.lerp(vec(pos),1-exp(-d*rate))
		body.rotation.y=lerp_angle(body.rotation.y,atan2(-f.face.x,-f.face.y),1-exp(-21*d))
		body.pose(f.motion,sample,d)
		if hp_last[i]>f.hp and not recording:radio.say(f.id,6+randi()%2)
		hp_last[i]=f.hp
	face_stats.hp=person.hp
	face_stats.stamina=person.energy
	face_stats.queue_redraw()
	follow(center.position,lock_angle,0.71)
	for i in current.fighters.size():
		var p=current.roster[i]
		var f=current.fighters[i]
		var v=faces[f.id].position+Vector3.UP*2.347
		var label=hp_tags[i]
		label.visible=f.hp>0 and i!=watch and not camera.is_position_behind(v)
		if label.visible:
			var u=camera.unproject_position(v)-Vector2(109,28)
			label.position=u
			label.visible=u.y>87 and u.y<660
			label.text=("›  "+p.tag+"  ‹") if i==t else p.tag
			label.add_theme_font_size_override("font_size",19 if i==t else 15)
	status_line.text=("SPECTATING   /   "+current.roster[watch].tag) if own!=watch else ""
	if own==watch and t>=0:
		var target=current.fighters[t]
		if target.motion in [7,8,9] and target.sample<Model.SECONDS[target.motion]*0.49/Match.SPEED[target.id]:
			status_line.text=trc("Incoming")+"    /    "+trc(Model.LABELS[target.motion])
	if person.hp>previous_hp:hp_gain=int(person.hp-previous_hp)
	elif person.note!="ELIMINATION":hp_gain=0
	playnote.text=trc(person.note) if person.note_time>0 else ""
	if person.note_time>0 and person.note=="PARRY":playnote.text+="  +5"
	if person.note_time>0 and person.note=="ELIMINATION" and hp_gain>0:playnote.text+="  +"+str(hp_gain)
	caption_chat.visible=writing or Time.get_ticks_msec()*0.001-last_talk<7.0
	match_hint.text=(("● " if radio.active else "")+trc(MIC[radio.mode]) if own==watch else key_name(11)+"   /   Switch spectator") + ("      •      %d ms"%room.ping if room.role=="guest" else "")
	if room.reconnecting():match_hint.text=trc("Reconnecting…")
	elif room.direct():match_hint.text=trc(MIC[radio.mode])+"    •    LAN    %d ms"%room.local_path.rtt
	if person.hp<previous_hp:
		flash_time=0.181
		fx_play(0)
	elif current.event!=last_hit:
		fx_play(1 if person.note in ["PARRY","BLOCK","COUNTERED","GUARD BREAK"] else 2)
	previous_hp=person.hp
	last_hit=current.event
	flash_time=maxf(0,flash_time-d)
	flash.color=Color(1,0.07,0.05,flash_time)
var hp_gain=0
func result():
	writing=false
	hot_menu=false
	clear("Result")
	var idx=current.champion
	var title=trc("Draw")
	if idx>=0:
		var winner=current.roster[idx]
		title=(trc(HOUSES[winner.side]) if current.teams else winner.tag)+"   /   "+trc("Victory")
		var winners=[]
		var outcome=room.confirmed_result if room.role=="guest" and room.confirmed_result else current.match_result()
		for seat in outcome.winners:winners.append(current.index_for(seat))
		for j in winners.size():
			var i=winners[j]
			var f=current.fighters[i]
			var actor=faces[f.id]
			actor.visible=true
			actor.position=Vector3((j-(winners.size()-1)*0.5)*1.59,0,0)
			actor.rotation.y=PI
			actor.pose(12,1.294/Match.SPEED[f.id],1.0)
		lineup_camera(1.441,maxf(5.7,winners.size()*1.51),0.82,44)
	fill.light_energy=0.481
	fade(0,262,false,0.92)
	fade(505,305,true)
	txt(title,92,62,1256,83,52,GOLD,true)
	if idx>=0:
		for j in current.roster.size():
			var x=44+j*1352.0/current.roster.size()
			var w=1352.0/current.roster.size()-6
			rect(x,568,w,118,"070f19dc")
			txt(current.roster[j].tag,x,568,w,38,19,GOLD,true)
			txt(trc("Kills")+"   "+str(current.fighters[j].kills),x,605,w,32,16)
			txt(trc("Damage")+"   "+str(current.fighters[j].damage),x,639,w,31,16)
	if room.role!="guest":btn("Return to room",447,709,546,63,rematch,true)
	else:txt("Waiting for the host to reset the room",99,707,1242,64,23)
	soft("Leave",1182,713,185,55,menu)
	fx_play(3)
func rematch():
	lines.clear()
	var bots=0
	for p in current.roster:
		if p.bot:bots+=1
	current.reset_room()
	current.bots(bots)
	room.sync_room()
func leave_prompt():
	if leave_open:return
	leave_open=true
	overlay=place(Control.new(),0,0,1440,810)
	overlay.mouse_filter=Control.MOUSE_FILTER_STOP
	var first=ui.get_child_count()
	rect(0,0,1440,810,"060d15df")
	txt("Close the room for everyone?" if room.role=="host" else "Leave this match?",240,250,960,106,38,GOLD,true)
	btn("RESUME",353,411,355,61,resume_game,true)
	btn("LEAVE",730,411,355,61,menu)
	for j in range(ui.get_child_count()-1,first-1,-1):
		var a=ui.get_child(j)
		a.reparent(overlay)
		overlay.move_child(a,0)
func resume_game():
	if is_instance_valid(overlay):overlay.queue_free()
	leave_open=false
const CHANNELS=["Master volume",Speech.SONG,Speech.SFX,Speech.CALLS,Speech.FRIENDS]
const AUDIO_KEYS=["master","music","effects","emotes","voice_chat"]
var levels=[80,100,100,100,100]
var sliders=[]
var percentages=[]
func setup_mixer(cfg):
	for i in CHANNELS.size():
		if i>0 and AudioServer.get_bus_index(CHANNELS[i])<0:
			AudioServer.add_bus()
			var new_id=AudioServer.bus_count-1
			AudioServer.set_bus_name(new_id,CHANNELS[i])
			AudioServer.set_bus_send(new_id,"Master")
		apply_level(i,int(cfg.get_value("profile",AUDIO_KEYS[i],80 if i==0 else 100)))
func save_levels(cfg):
	for i in AUDIO_KEYS.size():cfg.set_value("profile",AUDIO_KEYS[i],levels[i])
func apply_level(i,value):
	var n=clampi(int(value),0,100)
	levels[i]=n
	if i==0:set_audio(n)
	else:
		var bus=AudioServer.get_bus_index(CHANNELS[i])
		AudioServer.set_bus_mute(bus,n==0)
		AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(0.001,n/100.0)))
func set_level(n,i=0):
	apply_level(i,n)
	if i<percentages.size() and is_instance_valid(percentages[i]):
		percentages[i].text=str(levels[i])+"%"
		sliders[i].set_value_no_signal(levels[i])
	persist()
func preview_level(changed,i):
	if not changed or recording or not volume or levels[i]==0:return
	if i==2:fx_play(1)
	elif i==3:radio.say(hero,0)
func change_level(offset,i=0):
	var before=levels[i]
	sliders[i].value=clampi(before+offset,0,100)
	if i!=3:preview_level(before!=levels[i],i)
func sound_controls():
	sliders.clear()
	percentages.clear()
	for i in CHANNELS.size():
		var y=114+78*i
		var label=txt(CHANNELS[i],81,y,310,33,18,GOLD,true)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT if lang==1 else HORIZONTAL_ALIGNMENT_LEFT
		percentages.append(txt(str(levels[i])+"%",393,y,85,33,17,PAPER))
		btn("−",80,y+34,43,35,change_level.bind(-5,i))
		var slide=place(HSlider.new(),139,y+35,285,32)
		slide.min_value=0
		slide.max_value=100
		slide.step=1
		slide.value=levels[i]
		slide.focus_mode=Control.FOCUS_NONE
		var rail=style("213441","435459")
		var active=style("ca9359","e9be7e")
		for bar in [rail,active]:
			bar.content_margin_top=3
			bar.content_margin_bottom=3
			bar.set_corner_radius_all(3)
		slide.add_theme_stylebox_override("slider",rail)
		slide.add_theme_stylebox_override("grabber_area",active)
		slide.add_theme_stylebox_override("grabber_area_highlight",active)
		slide.value_changed.connect(set_level.bind(i))
		slide.drag_ended.connect(preview_level.bind(i))
		sliders.append(slide)
		btn("+",439,y+34,43,35,change_level.bind(5,i))
func start_bind(i):
	listening=i
	settings()
func apply_binding(code):
	if listening<0:return
	var occupied=bindings.find(code)
	if occupied>=0:bindings[occupied]=bindings[listening]
	bindings[listening]=code
	listening=-1
	persist()
	settings()
func restore_keys():
	bindings=DEFAULT_KEYS.duplicate()
	listening=-1
	persist()
	settings()
func cycle_language():
	lang=(lang+1)%6
	persist()
	settings()
func settings():
	panel("Settings","Settings",menu)
	sound_controls()
	ribbon(99,515,356)
	txt("DISPLAY",85,525,385,40,19,GOLD,true)
	btn("FULLSCREEN" if get_window().mode==Window.MODE_FULLSCREEN else "WINDOWED",88,572,381,49,toggle_window)
	btn(trc("Armory speed")+"     /     "+str(rate)+"×",88,635,381,49,change_speed)
	btn(trc("Language")+"     /     "+LANGS[lang],88,698,381,53,cycle_language,true)
	rect(529,164,1,461,"705f49")
	txt("CONTROLS",589,136,738,52,22,GOLD,true)
	for j in 12:
		var col=j/6
		var x=575+col*397
		var y=209+68*(j%6)
		var a=txt(KEY_LABELS[j],x,y,196,51,18,PAPER)
		a.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		btn("PRESS KEY" if listening==j else key_name(j),x+193,y,159,51,start_bind.bind(j),listening==j)
	txt("Press a key or mouse button. Esc cancels." if listening>=0 else "Select a binding to change it. Shared keys swap places.",548,628,807,41,17,GOLD if listening>=0 else "b1bfcb")
	btn("RESET CONTROLS",687,694,288,59,restore_keys)
	btn("DONE",1000,694,310,59,menu,true)
func _input(e):
	if recording:return
	if page in ["Room","Match"] and not leave_open:
		if writing:
			if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
				close_chat()
				get_viewport().set_input_as_handled()
			return
		if e is InputEventKey and e.pressed and not e.echo:
			if hot_menu:
				if e.keycode in [KEY_ESCAPE,KEY_Y]:close_calls()
				elif e.keycode>=KEY_1 and e.keycode<=KEY_6:shout(e.keycode-KEY_1)
				return
			if e.keycode in [KEY_ENTER,KEY_KP_ENTER]:
				get_viewport().set_input_as_handled()
				open_chat()
				return
			if e.physical_keycode==KEY_Y:call_panel();return
			if e.physical_keycode==KEY_M:mic_cycle();return
		if hot_menu:return
	if page=="Pick" and e is InputEventKey and e.keycode==KEY_ESCAPE and e.pressed:room_screen();return
	if page=="Settings" and listening>=0:
		var key=binding_id(e)
		if key!=0:
			get_viewport().set_input_as_handled()
			if key in [KEY_ESCAPE,KEY_Y,KEY_M,KEY_V,KEY_ENTER,KEY_KP_ENTER]:
				listening=-1
				settings()
			else:apply_binding(key)
		return
	if page in ["Entry","Match","Result"]:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
			if page=="Match":
				if leave_open:resume_game()
				else:leave_prompt()
			elif page=="Result":menu()
			return
		if page!="Match" or leave_open:return
		var code=button_action(e)
		if code==13 and current.fighters[me()].hp<=0:
			for j in current.fighters.size():
				watch=(watch+1)%current.fighters.size()
				if current.fighters[watch].hp>0:break
		elif code:action_code=code
		return
	if page=="Room" and e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		menu()
		return
	super._input(e)
func _physics_process(d):
	if recording:return
	if room:
		local_feed()
		room.update(d)
		if room:refresh_room()
	else:
		var old=[]
		if playing and not solo:
			for f in duel.fighters:old.append(f.hp)
		super._physics_process(d)
		if old.size()==2:
			for i in 2:
				if duel.fighters[i].hp<old[i]:radio.say(duel.fighters[i].id,6+randi()%2)
func _process(d):
	if recording:return
	radio.update(room,page in ["Room","Match"] and not leave_open,writing,page in ["Entry","Match","Result"],d)
	if room and page=="Room":
		crew_pose(d)
		refresh_mic()
		if room.link and room.joined and room.code and is_instance_valid(code_line):
			var display=trc("Reconnecting…") if room.reconnecting() else room.code
			if code_line.text!=display:code_line.text=display
		return
	if room and current and page in ["Entry","Match","Result"]:
		if page=="Entry":show_intro(d)
		elif page=="Match":draw_battle(d)
		return
	super._process(d)
func guide():
	panel("Guide","Guide")
	var data=[
		["Room",trc("Create room")+"   ›   "+trc("Copy invite")+"     /     "+trc("Join with code")],
		["Teams","1 v 5     /     2 v 4     /     3 v 3     /     2 v 2 v 2      •      "+trc("No friendly fire")],
		["Movement",motion_hint()+"      •      "+trc("Leap")+"   "+key_name(10)+"      •      "+trc("Target / Watch")+"   "+key_name(11)],
		["Challenge",trc("Quick")+"   "+key_name(4)+"    /    "+trc("Heavy")+"   "+key_name(5)+"    /    "+trc("Kick")+"   "+key_name(9)+"    •    "+trc("A kick breaks guard")],
		["Guard",trc("Parry")+"   "+key_name(6)+" / "+key_name(7)+"   33–217 ms      •      "+trc("Dodge")+"   "+key_name(8)+"      •      "+trc("Perfect timing +5 stamina")],
		["Chat","Enter      •      Y   "+trc("Calls")+"      •      M   "+trc("Microphone")+"    /    "+trc("Hold V")+"    /    "+trc("Open mic")+"    /    "+trc("Mic off")],
		["Victory",trc("Last fighter standing wins")+"   /   "+trc("Last team standing wins")+"      •      "+trc("Elimination +20 health")]]
	for i in data.size():
		var y=139+i*78
		txt(data[i][0],77,y,230,54,22,GOLD,true)
		var a=txt(data[i][1],320,y,1062,54,18)
		a.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT if lang==1 else HORIZONTAL_ALIGNMENT_LEFT
		rect(75,y+62,1290,1,"e6bf762e")
	btn("Play",512,718,416,58,setup,true)
func game_check():
	settings()
	start_bind(5)
	apply_binding(KEY_Q)
	assert(bindings[9]==KEY_E and bindings[5]==KEY_Q)
	restore_keys()
	change_level(-5)
	assert(master==75)
	set_level(80)
	for i in range(1,5):
		sliders[i].value=0
		assert(not AudioServer.is_bus_mute(0))
		for j in range(1,5):
			assert(AudioServer.is_bus_mute(AudioServer.get_bus_index(CHANNELS[j]))==(i==j))
		sliders[i].value=100
	assert(music.bus==Speech.SFX and damage_audio.all(func(a):return a.bus==Speech.SFX))
	if not radio.mood:radio.boot()
	assert(radio.mood.bus==Speech.SONG and radio.stands.bus==Speech.SFX)
	for i in 6:
		assert(radio.talking[i].bus==Speech.CALLS and radio.pain[i].bus==Speech.SFX)
	var silence=PackedByteArray()
	silence.resize(480)
	silence.fill(128)
	radio.listen(21,Marshalls.raw_to_base64(silence))
	assert(radio.receivers[21].bus==Speech.FRIENDS)
	assert(not radio.active)
	radio.reset()
	var stored=ConfigFile.new()
	for i in 5:sliders[i].value=35+i*13
	save_levels(stored)
	for i in 5:set_level(0,i)
	assert(AudioServer.is_bus_mute(0))
	var restored=ConfigFile.new()
	assert(restored.parse(stored.encode_to_text())==OK)
	setup_mixer(restored)
	for i in 5:
		var bus=0 if i==0 else AudioServer.get_bus_index(CHANNELS[i])
		assert(not AudioServer.is_bus_mute(bus))
		assert(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(bus)),(35+i*13)*0.01))
	setup_mixer(ConfigFile.new())
	print("MIXER PASS / five independent levels, mute, routing, profile restore")
	for i in 6:
		lang=i
		assert(trc("Settings").length()>0)
		guide()
	lang=0
	for n in range(2,7):
		menu()
		pick_setup(n-1)
		host_local()
		current.reset_room()
		current.bots(n-1)
		format_mode(3 if n==6 else 2)
		gallery()
		choose_location(n-1)
		begin_match()
		refresh_room()
		for j in n+2:
			current.timer=j*Fight.INTRO if j<=n else n*Fight.INTRO+1.6
			show_intro(0.06)
		current.tick(3)
		refresh_room()
		for t in 185:
			if t%54==0:action_code=7
			local_feed()
			room.update(1.0/60)
			refresh_room()
			if page=="Match":draw_battle(1.0/60)
		leave_prompt()
		resume_game()
		for f in current.fighters.slice(1):f.hp=0
		current.check_win()
		current.timer=1.6
		refresh_room()
		rematch()
		refresh_room()
		await get_tree().process_frame
	menu()
	print("GAME PASS   /   intros 2 to 6, teams, room, matches, rematches")
	shutdown()

func preview():
	out=args[1]
	if "--screen" in args:
		menu()
		await photograph("Home")
		for i in 5:apply_level(i,[80,45,75,60,90][i])
		for i in 2:
			lang=i
			settings()
			await photograph("Audio"+str(i))
		setup_mixer(ConfigFile.new())
		for i in 6:
			lang=i
			settings()
			await photograph("Language"+str(i))
		lang=1
		menu()
		await photograph("Arabic")
		lang=0
		username="Atlas"
		setup()
		await photograph("Play")
		host_local()
		current.bots(2)
		format_mode(3)
		room_screen()
		await photograph("Teams")
		for i in 6:current.roster[i].side=i
		for i in 6:
			lang=i
			room_screen()
			await photograph("Colors"+str(i))
		format_mode(3)
		lang=1
		room_screen()
		receive_chat(10,1,1)
		await photograph("Room-AR")
		lines.clear()
		lang=0
		pick_popup(0)
		await photograph("Pick")
		claim_kit(4)
		current.pick(0,4)
		room_screen()
		receive_chat(0,0,"Ready?")
		receive_chat(2 if current.index_for(2)>=0 else 10,1,1)
		await photograph("Room-chat")
		call_panel()
		await photograph("Calls")
		lang=5
		close_calls()
		call_panel()
		await photograph("Calls-CN")
		lang=0
		close_calls()
		toggle_random()
		room_screen()
		await photograph("Random")
		current.shuffle=false
		for i in 6:current.roster[i].skin=i
		room_screen()
		gallery()
		await photograph("Map-select")
		choose_location(1)
		begin_match()
		refresh_room()
		current.timer=-1.24
		show_intro(1)
		await photograph("Rules")
		for i in 6:
			current.timer=i*Fight.INTRO+1.24
			show_intro(1.0)
			await photograph("Intro"+str(i))
		current.timer=15.12
		show_intro(1)
		await photograph("Countdown")
		current.tick(3)
		refresh_room()
		for t in 162:
			current.tick(1.0/60)
			draw_battle(1.0/60)
		await photograph("Fight")
		receive_chat(0,1,0)
		receive_chat(10,1,5)
		open_chat()
		field_chat.text="On my way!"
		await photograph("Chat")
		close_chat()
		for j in 6:
			face_stats.id=j
			face_stats.hp=83-j*7
			face_stats.stamina=44+j*8
			face_stats.queue_redraw()
			await photograph("Crest"+str(j))
		leave_prompt()
		await photograph("Leave")
		resume_game()
		for i in range(1,6):current.fighters[i].hp=0
		current.check_win()
		current.timer=1.6
		refresh_room()
		await photograph("Result")
		current.teams=false
		result()
		await photograph("Winner")
		menu()
		guide()
		await photograph("Guide")
		open_hero(4)
		await photograph("Armory")
		practice()
		await photograph("Practice")
		train()
		for j in 87:step_duel(1.0/60)
		await photograph("Drill")
		settings()
		await photograph("Settings")
		start_bind(5)
		await photograph("Keys")
	else:
		host_local()
		current.bots(2)
		format_mode(3)
		choose_location(5)
		for i in 6:
			current.roster[i].tag=["Atlas","Raven","Farid","Leo","Yassine","Nikos"][i]
		begin_match()
		refresh_room()
		for n in 636:
			if page=="Match":
				current.command(0,Vector2(0,-1),false,7 if n%23==0 else 0)
			for j in (2 if n%2==0 else 3):current.tick(1.0/60)
			refresh_room()
			if page=="Entry":show_intro(1.0/24)
			elif page=="Match":draw_battle(1.0/24)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(out+("/%05d.jpg"%n),0.943)
	get_tree().quit()
