extends SceneTree
var g
func _initialize():
    call_deferred("go")
func go():
    var out=OS.get_cmdline_user_args()[1]
    root.content_scale_size=Vector2i(1024,1536)
    root.size=Vector2i(1024,1536)
    g=load("res://game.gd").new()
    root.add_child(g)
    g.recording=true
    g.clear("Portrait")
    g.ui.size=Vector2(1024,1536)
    g.camera.keep_aspect=Camera3D.KEEP_HEIGHT
    g.aim(Vector3(0,0.96,5.25),Vector3(0,1.56,0),40.0)
    g.fill.light_energy=0.32
    g.rim.light_energy=1.28
    g.rim.light_color=Color("ffb060")
    g.arena.key.light_energy=0.87
    g.arena.world_env.environment.ambient_light_color=Color("9fb3d5")
    g.arena.world_env.environment.fog_density=0.007
    g.fade(0,330,false,0.63)
    g.fade(830,706,true,1.0)
    g.fade(1100,436,true,0.98)
    g.rect(0,1455,1024,81,"050b12f0")
    g.ribbon(261,1221,502)
    g.txt("IRON COURT",0,1218,1024,171,137,"ffd789",true)
    g.txt("S I X   W A R R I O R S      •      O N E   V I C T O R",0,1380,1024,57,23,"f9d79c",true)
    g.ribbon(371,1463,282)
    var plinths=[[0,1.91,-2.14,4.0,1.32],[0,2.20,-2.65,1.18,1.54],[-.96,.625,-.66,1.50,1.22],[.96,.625,-.66,1.50,1.22],[0,.184,-.93,1.0,1.0]]
    for p in plinths:
        for i in 4:
            var piece=MeshInstance3D.new()
            var mesh=BoxMesh.new()
            var h=[p[1],0.035,0.04,0.014][i]
            var inset=[0.0,0.035,0.013,0.006][i]
            mesh.size=Vector3(p[3]+inset,h,p[4]+inset)
            piece.mesh=mesh
            var mat=StandardMaterial3D.new()
            mat.albedo_color=Color(["392825","b27c47","33211e","b07a4d"][i])
            mat.metallic=0.1 if i==0 else .7
            piece.material_override=mat
            g.add_child(piece)
            piece.position=Vector3(p[0],p[1]-[h/2,0.02,0.057,0.109][i],p[2])
    for n in 3:
        g.arena.rotation.y=[0.1,-.28,0.48][n]
        for i in 6:
            var f=g.faces[i]
            f.visible=true
            f.position=[Vector3(-0.84,.625,-.58),Vector3(.86,.625,-.69),Vector3(-0.97,1.91,-2.16),Vector3(0,2.20,-2.61),Vector3(0,0,1.01),Vector3(0.97,1.91,-2.15)][i]
            f.rotation.y=PI+[-.25,-.29,.28,0.08,-.1,-.25][i]
            var move=[[0,0,0,0,7,0],[0,0,0,6,7,0],[0,0,0,0,0,0]][n][i]
            var phase=[0.35,0.16,0.35,0.18,[0.455,0.51,0][n],0.26][i]
            f.pose(move,g.Model.SECONDS[move]*phase/g.Match.SPEED[i],1.0)
        await process_frame
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(out+"/stage"+str(n)+".png")
    g.shutdown()
