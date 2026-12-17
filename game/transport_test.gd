extends SceneTree
const Room=preload("res://room.gd")
var host=Room.new()
var guest=Room.new()
var bad=""
var direct=false
var input_time=-1.0
var result_time=-1.0
var first_motion=-1
var sent_early=false
var live=false
var before=0
var samples=0
var gap=0.0
var peak=0.0
var lastx=0.0
func _initialize():
    if "--probe" not in OS.get_cmdline_user_args():quit(2);return
    direct="--lan" in OS.get_cmdline_user_args()
    call_deferred("go")
func _physics_process(d):
    if not live:return false
    if guest.sim.state=="fight":
        var axis=Vector2.RIGHT if samples%120<60 else Vector2.LEFT
        var button=7 if samples==52 else 0
        if button:input_time=guest.age
        guest.feed(axis,false,button)
        var v=guest.motion.view(guest.sim)
        var own=v[1]
        if samples==52:sent_early=own.motion==7
        if own.motion==7 and first_motion<0:first_motion=samples
        if samples>0:peak=maxf(peak,absf(own.p.x-lastx))
        lastx=own.p.x
        if guest.sim.fighters[1].motion==7 and result_time<0:result_time=guest.age
        samples+=1
    host.update(d)
    guest.update(d)
    return false
func wait_until(fn,sec):
    var end=Time.get_ticks_msec()+int(sec*1000)
    while not fn.call():
        if bad or Time.get_ticks_msec()>=end:
            stop("timeout "+bad+" "+str(host.sim.state)+"/"+str(guest.sim.state));return false
        await process_frame
    return true
func go():
    for r in [guest,host]:
        r.prefer_local=direct
        r.dropped.connect(func(m):bad=m)
    host.host("Iron",0,0,true)
    live=true
    if not await wait_until(func():return host.code!="",30):return
    guest.join(host.code,"Court",4)
    if not await wait_until(func():return guest.joined,24):return
    if direct:
        if not await wait_until(func():return guest.direct() and host.local_path and host.local_path.active(guest.link.peer_id),9):return
    print("Selected ",guest.link.selected," direct ",guest.direct())
    host.start()
    host.sim.timer=99
    if not await wait_until(func():return samples>370,18):return
    print("Input frame 52 local motion ",first_motion," confirmed in ms ",roundi(1000*(result_time-input_time)),", snapshots ",guest.remote_frames," largest gap ms ",roundi(1000*guest.longest_gap)," max visual step ",snappedf(peak,0.001),", host ping ",guest.ping)
    if direct:
        print("Local delivery, RTT ",guest.local_path.rtt," ms. Snapshots received ",guest.local_path.frames_in," input frames ",host.local_path.frames_in)
        if guest.local_path.frames_in<40:stop("local path inactive");return
        guest.local_path.close()
        var baseline=guest.remote_frames
        if not await wait_until(func():return guest.remote_frames>baseline+8,4):return
        print("Fallback to relay after LAN shutdown passed")
    if result_time<=0 or not sent_early or guest.remote_frames<40:stop("input or snapshot problem");return
    stop("")
func stop(reason):
    live=false
    host.stop()
    guest.stop()
    print("PLAY PASS" if not reason else "PLAY FAIL "+reason)
    quit(1 if reason else 0)
