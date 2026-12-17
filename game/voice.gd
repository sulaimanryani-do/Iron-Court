extends Node
## Opt-in voice. The input stream only exists while broadcasting.
var mic:AudioStreamPlayer
var capture:AudioEffectCapture
var bus_id=-1
var receivers={}
var active=false
var mode=0
var threshold=0.009
var ptt=KEY_V
var mood
var stands
var talking=[]
var pain=[]
const SONG="Music"
const SFX="Effects"
const CALLS="Emotes"
const FRIENDS="Voice Chat"
func boot():
	for i in 6:
		talking.append(source(CALLS,-3.0))
		pain.append(source(SFX,-3.0))
	mood=soundtrack(preload("res://court.ogg"),-14,SONG)
	stands=soundtrack(preload("res://stands.ogg"),-30,SFX)
func source(channel,db):
	var a=AudioStreamPlayer.new()
	add_child(a)
	a.bus=channel
	a.volume_db=db
	return a
func soundtrack(clip,db,channel):
	var a=source(channel,db)
	clip.loop=true
	a.stream=clip
	a.play()
	return a
func say(k,id,rally=false):
	if k<0 or k>=talking.size() or id<0 or id>7:return
	var p=pain[k] if id>=6 else talking[k]
	var clip="rally" if rally and id==5 and k in [3,4] else str(id)
	p.stream=load("res://voices/%d-%s.wav"%[k,clip])
	p.play()
func start_mic():
	if active:return
	if not capture:
		AudioServer.add_bus()
		bus_id=AudioServer.bus_count-1
		AudioServer.set_bus_name(bus_id,"Room input")
		AudioServer.set_bus_mute(bus_id,true)
		capture=AudioEffectCapture.new()
		capture.buffer_length=0.25
		AudioServer.add_bus_effect(bus_id,capture)
		mic=AudioStreamPlayer.new()
		add_child(mic)
		mic.bus="Room input"
		mic.stream=AudioStreamMicrophone.new()
	capture.clear_buffer()
	mic.play()
	active=true
func silence():
	if active:
		mic.stop()
		capture.clear_buffer()
	active=false
func reset():
	mode=0
	silence()
	for a in receivers.values():
		a.stop()
		a.stream=null
		a.queue_free()
	receivers.clear()
func _exit_tree():
	silence()
	for a in get_children():
		if a is AudioStreamPlayer:a.stop()
	if bus_id>0:AudioServer.remove_bus(bus_id)
func encode(frames):
	var data=PackedByteArray()
	data.resize(480)
	var peak=0.0
	for i in 480:
		var a=int(i*frames.size()/480.0)
		var b=int((i+1)*frames.size()/480.0)
		var v=0.0
		for j in range(a,b):v+=frames[j].x
		v=clampf(v/maxi(b-a,1),-1,1)
		peak=maxf(peak,absf(v))
		data[i]=128+int(127*signf(v)*sqrt(absf(v)))
	return Marshalls.raw_to_base64(data) if peak>=threshold else ""
func listen(s,packet):
	var bytes=Marshalls.base64_to_raw(packet)
	if bytes.size()!=480:return
	if not receivers.has(s):
		var player=source(FRIENDS,0.0)
		var stream=AudioStreamGenerator.new()
		stream.mix_rate=8000
		stream.buffer_length=0.32
		player.stream=stream
		player.play()
		receivers[s]=player
	var out=receivers[s].get_stream_playback()
	if not out or not out.can_push_buffer(480):return
	var data=PackedVector2Array()
	for i in bytes:
		var value=(int(i)-128)/127.0
		data.append(Vector2.ONE*value*absf(value))
	out.push_buffer(data)
func update(room,allowed,typing,fight,d):
	if not mood:return
	mood.volume_db=move_toward(mood.volume_db,-25.0 if fight else -13.0,d*16)
	stands.volume_db=move_toward(stands.volume_db,-19.0 if fight else -39.0,d*24)
	if not allowed or not room or room.role=="offline" or not room.joined or not DisplayServer.window_is_focused() or not (mode==2 or (mode==1 and not typing and Input.is_physical_key_pressed(ptt))):
		silence()
		return
	start_mic()
	var step=roundi(AudioServer.get_mix_rate()*0.06)
	if capture.get_frames_available()>=step:
		var data=encode(capture.get_buffer(step))
		if data:room.talk(2,data)
