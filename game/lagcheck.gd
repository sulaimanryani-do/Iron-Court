extends SceneTree
# Fixed 60 Hz simulation. Snapshots at 20 Hz and a deterministic delay in each direction.
const Room=preload("res://room.gd")
func _initialize():
    call_deferred("go")
func go():
    var failed=0
    var names="abcdefgh23456789"
    # A relay stall must not suppress a new action after 400 ms of silence.
    var isolated=Room.new()
    isolated.sim.add(0,"West",0)
    isolated.sim.add(1,"East",4)
    isolated.sim.begin_round(81)
    isolated.sim.state="fight"
    isolated.sim.timer=0.0
    isolated.motion.snapshot(isolated.sim,1)
    for frame in 53:
        isolated.motion.input(isolated.sim,Vector2.ZERO,false,7 if frame==52 else 0,true)
        isolated.motion.advance(1.0/60)
    if isolated.motion.view(isolated.sim)[1].motion!=7:failed+=1
    for frame in 96:isolated.motion.input(isolated.sim,Vector2.ZERO,false,0,true)
    if isolated.motion.history.size()>72:failed+=1
    for j in 128:
        var key=Room.Link.new_key()
        if Room.Link.clean(Room.Link.pretty(key).to_lower())!=key:failed+=1
    for lag in [3,6,9]:
        var h=Room.new()
        var g=Room.new()
        var c={"w":null,"slot":1,"time":0.0}
        for e in [h,g]:
            e.joined=true
            e.sim.add(0,"West",0)
            e.sim.add(1,"East",4)
            e.sim.begin_round(81)
            e.sim.timer=99
            e.sim.tick(1.0/60)
        g.role="guest"
        g.slot=1
        g.motion.snapshot(g.sim,1)
        var up=[]
        var down=[]
        var seq=0
        var prev=g.sim.fighters[1].p
        var old=g.sim.fighters[1].p
        var regular=0
        var peak=0.0
        var rawpeak=0.0
        var first_move=-1
        var first_action=-1
        var confirmed=-1
        var maxerr=0.0
        var dropped=0
        for n in 600:
            var axis=Vector2.RIGHT if n%156<78 else Vector2.LEFT
            if n>480:axis=Vector2.ZERO
            var action=7 if n==160 else 0
            var cmd=g.motion.input(g.sim,axis,false,action,n%3==0)
            if cmd:
                if n==160 or n%51==24:dropped+=1
                else:up.append([n+lag,cmd])
            while up and up[0][0]<=n:h.receive(c,up.pop_front()[1])
            h.sim.command(0,Vector2.LEFT if n%170<85 else Vector2.RIGHT,false,0)
            h.sim.tick(1.0/60)
            if n%3==0:
                seq+=1
                var pack=h.sim.pack_state()+[h.sim.round_no,seq]
                if seq%13!=0:down.append([n+lag+(seq*7)%4,pack])
                else:dropped+=1
            g.age+=1.0/60
            g.motion.advance(1.0/60)
            while down and down[0][0]<=n:g.server_packet(down.pop_front()[1])
            var view=g.motion.view(g.sim)
            var v=view[1]
            if first_move<0 and v.p.distance_to(prev)>0.001:first_move=n
            if first_action<0 and v.motion==7:first_action=n
            if confirmed<0 and g.sim.fighters[1].motion==7:confirmed=n
            if n>32 and n<142 and v.p.distance_to(prev)>.001:regular+=1
            var af=g.sim.fighters[1].p
            rawpeak=maxf(rawpeak,af.distance_to(old))
            peak=maxf(peak,v.p.distance_to(prev))
            maxerr=maxf(maxerr,h.sim.fighters[1].p.distance_to(v.p))
            prev=v.p
            old=af
        var err=prev.distance_to(h.sim.fighters[1].p)
        print("Base RTT ",roundi(2000*lag/60.0)," ms, dropped ",dropped,". First movement frame ",first_move,", local attack frame ",first_action,", confirmed frame ",confirmed,", moving frames ",regular,"/109, peak step before/after ",snappedf(rawpeak,0.001),"/",snappedf(peak,0.001)," m, settled error ",snappedf(err,0.0001))
        if first_move!=0 or first_action!=160 or confirmed<161 or peak>0.235 or err>0.02 or regular<105:failed+=1
    print("MOTION TEST failures ",failed)
    quit(1 if failed>0 else 0)
