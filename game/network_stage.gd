extends SceneTree
# Explicit opt-in developer test. Artificial nickname, artificial audio and masked invite.
var game
var visitor
var report=[]
func _initialize():
	if not "--test-room" in OS.get_cmdline_user_args():quit();return
	call_deferred("test")
func test():
	game=preload("res://game.gd").new()
	root.add_child(game)
	game.lang=0
	game.username="Atlas"
	game.hero=4
	game.host_internet()
	if not await wait_for(func():return game.room and game.room.code!=""):return
	visitor=preload("res://room.gd").new()
	visitor.join(game.room.code,"Orion",3)
	if not await wait_for(func():return visitor.joined and game.current.roster.size()==2):return
	game.claim_kit(4)
	visitor.select(3,-1)
	await create_timer(0.65).timeout
	visitor.talk(0,"Ready?")
	game.room.talk(1,5)
	if not await wait_for(func():return game.lines.size()>=2):return
	game.code_line.secret=true
	game.code_line.deselect()
	await game.photograph("Online")
	print("In-game room joined, 2 players and chat")
	game.begin_match()
	if not await wait_for(func():return visitor.sim.state=="intro"):return
	await create_timer(0.6).timeout
	if not game.lines.is_empty():return fail_test("lobby chat persisted")
	game.current.timer=8.5
	if not await wait_for(func():return visitor.sim.state=="fight" and game.page=="Match"):return
	visitor.talk(1,1)
	if not await wait_for(func():return game.lines.size()==1):return
	var frames=PackedVector2Array()
	for i in 2646:frames.append(Vector2.ONE*sin(i*0.063)*0.18)
	visitor.talk(2,game.radio.encode(frames))
	if not await wait_for(func():return game.radio.receivers.size()>0):return
	visitor.feed(Vector2.UP,false,5)
	await create_timer(0.24).timeout
	await game.photograph("Online-fight")
	print("Chat reset, emote in match and synthetic 60 ms audio playback passed")
	visitor.stop()
	print("Guest stopped")
	await create_timer(0.52).timeout
	print("Host now ",game.page)
	game.menu()
	print("Lobby restored")
	await create_timer(0.23).timeout
	print("Shutdown requested")
	game.shutdown()
func wait_for(check):
	var end=Time.get_ticks_msec()+27000
	while not check.call():
		if Time.get_ticks_msec()>end or not game.room:
			fail_test("Timed out at "+game.page)
			return false
		await process_frame
	return true
func _process(d):
	if visitor and not visitor.closed:visitor.update(d)
	return false
func fail_test(message):
	printerr(message)
	if visitor:visitor.stop()
	if game.room:game.room.stop()
	quit(1)
