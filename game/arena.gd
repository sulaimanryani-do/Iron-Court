extends Node3D
const Brush=preload("res://surface.gd")
const NAMES=["Sun Court","Frosthold","Peacock Gate","Lion Keep","Palm Souk","Golden Portico"]
const RADIUS=8.05
var b
var k
var flag
var stone
var shade
var trim
var base
var flame
var sky
var world_env
var key
var firelights=[]
var tiles
var wood="684535"
var beams="382b2a"
var snow="e8f4fa"
var gold
var marble
var rng=RandomNumberGenerator.new()
var floor_mesh
var floor_key=0
func scene(id):
	k=id
	b=Brush.new(10599+k)
	rng.seed=115+k
	gold=b.tint("bd8741",1,0.68)
	flame=b.tint("ff933f",1,1)
	flag=["a63122","193865","138387","632e57","14665c","53294e"][k]
	stone=["ceaa80","785a44","ecdaba","736d68","bd744c","b26952"][k]
	shade=["9a6d4e","493e39","bf8862","514f55","8d4836","874630"][k]
	marble=["f9d69f","c5b89f","eac680","afa8a2","efc08b","efd29e"][k]
	base=["bc8756","73564a","d5b790","666366","b4784c","858899"][k]
	trim=["fcdb87","d6d8d1","dbb258","d7b684","ffe9b2","ffd67c"][k]
	flooring()
	floor_mesh=b.build(self)
	b=Brush.new(5211+k)
	barrier()
	flush()
	match k:
		0: colosseum()
		1: north()
		2: palace()
		3: castle()
		4: market()
		5: byzantium()
	flush()
	scenery()
	flush()
	stands()
	lighting()
func flush():
	b.build(self)
	b=Brush.new(5211+k)
func rr(a,d):
	return rng.randf_range(a,d)
func radial(a,r):
	b.push(Vector3(sin(a)*r,0,-cos(a)*r),Vector3(0,-a,0))
func tile(r0,r1,a,d,y,col):
	b.quad(Vector3(r0*sin(a),y,-r0*cos(a)),Vector3(r1*sin(a),y,-r1*cos(a)),Vector3(r1*sin(a+d),y,-r1*cos(a+d)),Vector3(r0*sin(a+d),y,-r0*cos(a+d)),col)
func circle(r,w,c,y=0.01,n=104):
	for i in n:tile(r-w/2,r+w/2,i*TAU/n,TAU/n,y,c)
func layout_floor(round_key):
	if floor_key==round_key:return
	floor_key=round_key
	if is_instance_valid(floor_mesh):floor_mesh.free()
	rng.seed=round_key
	b=Brush.new(round_key)
	flooring()
	floor_mesh=b.build(self)
	floor_mesh.rotation.y=rr(0,TAU)
	b=Brush.new(5211+k)
func flooring():
	b.lathe(-0.141,11.8,0.247,b.tint(base,0.61),1,96)
	if k==1:
		for i in 45:
			var x=(i-22)*0.406
			var h=sqrt(maxf(3.0,94.0-x*x))
			for j in 3:
				b.block(x,-0.072,2*h/3.0*(j-1),0.399,0.139,h*2/3.0-0.017,b.tint(base,rr(0.82,1.1)))
	elif k==3:
		for i in 23:
			for j in 32:
				var p=Vector3((i-11)*0.89+(j%2)*0.445,-0.062,(j-16)*0.631)
				if p.length()<10:
					b.block(p.x,p.y,p.z,0.879,0.121,0.62,b.tint(base,rr(0.87,1.14),0.33))
	else:
		for j in 14:
			var n=12+j*4+(rng.randi_range(0,3)*2 if floor_key else 0)
			for i in n:
				var a=i*TAU/n
				var g=0.0007 if k==0 else 0.0016
				tile(j*0.68,0.68*(j+1)-g*4,a,TAU/n-g,0,b.tint(base,rr(0.917,1.081)))
	for r in [2.26,2.4,6.99,7.23,7.74,7.88]:
		circle(r,0.028 if r!=7.23 else 0.114,b.tint(flag,0.85) if k!=1 else marble)
	circle(2.19,0.042,trim)
	circle(7.115,0.054,trim)
	for i in 64:
		radial(i*TAU/64,7.49)
		b.push(Vector3(0,0.012,0),Vector3(0,PI/4,0))
		b.quad(Vector3(-0.125,0,-0.125),Vector3(-0.125,0,0.125),Vector3(0.125,0,0.125),Vector3(0.125,0,-0.125),b.tint(flag,0.78))
		b.pop()
		b.pop()
	var n=[16,8,8,4,12,16][k]
	if floor_key:n+=rng.randi_range(0,2)*2
	for i in n:
		radial(i*TAU/n,0)
		b.push(Vector3(0,0.014,0),Vector3(PI/2,0,0))
		b.leaf(Vector3(0,0.24,0),Vector3(0,2.05,0),[0.171,0.31,0.389,0.32,0.215,0.172][k],b.tint(flag,0.871))
		b.pop()
		b.pop()
	circle(0.58,0.092,trim,0.097)
	b.lathe(0.027,0.536,0.052,b.tint(flag,0.87),1,32)
	b.lathe(0.062,0.408,0.025,trim,1,32)
	for i in 270:
		var x=rr(-8.1,8.1)
		var z=rr(-8.1,8.1)
		var p=Vector3(x,0.011,z)
		if p.length()>8.39:continue
		b.tri(p,p+Vector3(rr(0.016,0.061),0,rr(-0.054,0.05)),p+Vector3(rr(0.037,0.119),0,rr(-0.013,0.015)),b.tint(base,rr(0.6,1.39)))

func barrier():
	var solid=StaticBody3D.new()
	add_child(solid)
	var n=32
	var w=2.0*8.46*tan(PI/n)
	for i in n:
		var a=i*TAU/n
		radial(a,8.46)
		var cs=CollisionShape3D.new()
		var shape=BoxShape3D.new()
		shape.size=Vector3(w+0.12,2.4,0.304)
		cs.shape=shape
		cs.position=Vector3(8.46*sin(a),1.2,-8.46*cos(a))
		cs.rotation.y=-a
		solid.add_child(cs)
		if k in [0,2,4,5]:
			b.block(0,0.497,0,w+0.016,1.08,0.32,stone)
			b.block(0,0.563,0.166,w*0.8,0.591,0.028,shade)
			b.block(0,0.563,0.184,w*0.73,0.478,0.033,b.tint(stone,0.938))
			for y in [0.105,0.985,1.078]:
				b.block(0,y,0,w+0.022,0.093,0.46,marble)
			b.block(w/2,0.619,0,0.259,1.28,0.48,b.tint(stone,0.88))
			b.block(w/2,1.227,0,0.331,0.11,0.551,marble)
			if k==2:
				b.push(Vector3(w/2,1.373,0))
				b.jewel(Vector3.ZERO,Vector3(0.127,0.176,0.127),gold)
				b.pop()
			b.push(Vector3(0,0.555,0.212),Vector3(0,PI,PI/4))
			b.block(0,0,0,0.297,0.297,0.037,flag if k in [2,4,5] else bronze())
			b.block(0,0,-0.021,0.181,0.181,0.029,trim)
			b.pop()
		else:
			if k==3:b.block(0,0.142,0,w+0.04,0.279,0.4,stone)
			for y in [0.368,0.957]:
				b.beam(Vector3(-w*0.521,y,0),Vector3(w*0.521,y,0),0.155,0.167,wood)
				if k==1:b.block(0,y+0.091,0,w,0.035,0.14,snow)
			for x in [-w/2,0]:
				b.block(x,0.57,0,0.166,1.23,0.215,b.tint(wood,0.831))
				for y in [1.124,0.888,0.291]:
					b.block(x,y,0,0.189,0.062,0.246,"383335")
				if k==1:b.block(x,1.181,0,0.188,0.085,0.256,snow)
			if k==3:
				for s in [-1,1]:
					b.beam(Vector3(-0.75*s,0.407,0),Vector3(0.75*s,0.902,0),0.098,0.116,beams)
		b.pop()
		if i%4==2:
			radial(a,9.224)
			fire()
			b.pop()
func bronze():
	return b.tint("906137",1,0.61)
func fire():
	b.loft([[0,0.36,0.36],[0.148,0.39,0.39],[0.287,0.22,0.22],[1.113,0.151,0.151],[1.315,0.4,0.4],[1.408,0.42,0.42]],"49362e",12)
	b.cord(0.42,0.42,1.38,0.023,gold)
	for j in 11:
		var p=Vector3(rr(-0.21,0.21),1.376,rr(-0.21,0.21))
		b.tube([p,p+Vector3(0.047,0.24,0),p+Vector3(-0.103,rr(0.268,0.728),0.054)],[0.132,0.079,0.002],flame,5)
	var light=OmniLight3D.new()
	add_child(light)
	light.position=b.point(Vector3(0,1.859,0))
	light.light_color=Color("ff8b38")
	light.light_energy=2.46
	light.omni_range=4.5
	firelights.append(light)

func pennant(p,w,h):
	b.push(p)
	b.beam(Vector3(-w*0.72,0,0),Vector3(w*0.72,0,0),0.073,0.08,gold)
	for i in 16:
		var x=(i-8)*w/16.0
		var d=w/16
		var y=-h*(1.0-0.119*abs(i-8)/8.0)
		var z=0.037*sin(0.94*i)
		var zz=0.037*sin(0.94*(i+1))
		b.quad(Vector3(x,-0.012,z),Vector3(x+d,-0.012,zz),Vector3(x+d,y,zz+0.041),Vector3(x,y,z+0.041),trim if i in [0,15] else flag)
	for j in 8:
		b.push(Vector3(0,-h*0.474,0.084),Vector3(0,PI,j*PI/4))
		b.leaf(Vector3(0,0,0),Vector3(0,0.326*w,0),w*0.051,trim)
		b.pop()
	b.pop()
func arch(x,y,z,w,h,d,c):
	var r=w*0.5
	var mid=h-r
	for s in [-1,1]:
		b.block(x+s*(r+0.207),y+mid/2,z,0.42,mid,d,c)
		b.block(x+s*(r+0.207),y+mid,z,0.514,0.186,d+0.155,marble)
	for j in 12:
		var a=j*PI/12
		var aa=(j+1)*PI/12
		var p=Vector3(x+r*cos(a),y+mid+r*sin(a),z)
		var q=Vector3(x+r*cos(aa),y+mid+r*sin(aa),z)
		var u=Vector3(p.x,y+h+0.291,z)
		var t=Vector3(q.x,y+h+0.291,z)
		for s in [-1,1]:
			var v=Vector3(0,0,s*d/2)
			b.quad(p+v,q+v,t+v,u+v,c)
		b.quad(p+Vector3.BACK*d/2,q+Vector3.BACK*d/2,q-Vector3.BACK*d/2,p-Vector3.BACK*d/2,shade)
		b.beam(p+Vector3.BACK*d/2,q+Vector3.BACK*d/2,0.16,0.183,b.tint(marble,rr(0.82,1.08)))
func pillar(x,z,h):
	b.push(Vector3(x,0,z))
	b.loft([[0,0.441,0.441],[0.171,0.447,0.447],[0.36,0.292,0.292],[h-0.4,0.236,0.236],[h-0.24,0.391,0.391],[h,0.418,0.418]],marble,23,0.065,10)
	for y in [0.46,h-0.51]:
		b.lathe(y,0.289,0.117,gold,1,12)
	b.pop()
func colosseum():
	for i in 24:
		var a=TAU*i/24
		radial(a,13.89)
		for j in 5:
			b.block(0,0.13+j*0.47,3.825-0.72*j,3.73,0.496,0.812,b.tint(stone,rr(0.88,1.09)))
		for j in 2:
			arch(0,2.26+j*3.48,0,2.897,3.09,1.29,stone)
			b.block(0,5.47+j*3.48,0,3.88,0.378,1.74,marble)
		pillar(1.758,0.672,5.359)
		if i%3==0:
			pennant(Vector3(0,7.007,1.37),1.916,4.604)
		if i%2==0:
			b.tube([Vector3(0,8.899,0),Vector3(0,11.412,0)],0.067,beams)
			b.quad(Vector3(0,11.009,0),Vector3(3.786,9.988,0.427),Vector3(2.4,8.471,4),Vector3(0,8.802,3.84),flag)
		b.pop()

func house(w,h,deep):
	b.block(0,h/2,0,w,h,deep,stone if k==1 else "cfac85")
	var z=deep/2
	var tip=Vector3(0,h+w*0.52,z)
	var a=Vector3(-w/2,h,z)
	var d=Vector3(w/2,h,z)
	b.tri(a,tip,d,shade)
	b.tri(a-Vector3.BACK*deep,tip-Vector3.BACK*deep,d-Vector3.BACK*deep,shade)
	for s in [-1,1]:
		var f=Vector3(s*w*0.62,h-w*0.126,z+0.38)
		var rear=Vector3(0,0,deep+0.88)
		b.quad(tip+Vector3.BACK*0.38,f,f-rear,tip+Vector3.BACK*0.38-rear,snow if k==1 else "413b43")
		b.beam(tip+Vector3.BACK*0.41-Vector3(s*0.54,-0.51,0),f,0.225,0.227,beams)
		b.beam(f,f-rear,0.188,0.21,beams)
		b.beam(Vector3(s*w*0.47,0,z),Vector3(s*w*0.47,h,z),0.237,0.244,beams)
		b.beam(Vector3(s*w*0.402,h,z+0.16),Vector3(0,h+w*0.369,z+0.16),0.082,0.102,marble)
		for y in [0.301,h*0.544,h]:
			b.block(0,y,z,w,0.18,0.221,beams)
		for j in 3:
			b.block(s*(w*0.216+0.216*j),h*0.734,z+0.08,0.167,0.821,0.133,flame)
		b.beam(Vector3(s*0.68,0,z+0.157),Vector3(s*(w*0.453),h*0.531,z+0.157),0.151,0.142,beams)
	b.block(0,1.165,z+0.089,1.43,2.38,0.22,beams)
	for i in 8:
		b.block((i-3.5)*0.156,1.124,z+0.213,0.143,2.19,0.079,b.tint(wood,rr(0.65,0.98)))
	for y in [0.48,1.887]:
		b.block(0,y,z+0.26,1.31,0.098,0.11,bronze())
	b.push(Vector3(0,h+0.606,z+0.149),Vector3(0,PI,PI/4))
	b.block(0,0,0,0.821,0.821,0.063,flag)
	b.block(0,0,-0.058,0.437,0.437,0.063,trim)
	b.pop()
func north():
	for i in 9:
		radial(TAU*i/9,15.78+rr(0,3))
		if i not in [1,4,8]:house(rr(5.5,7.475),rr(2.897,4.52),6)
		b.pop()
	for i in 8:
		radial(i*TAU/8,9.564)
		b.tube([Vector3.ZERO,Vector3(0,4.44,0)],0.084,wood)
		pennant(Vector3(0,4.37,0.11),1.237,2.365)
		b.pop()
	for i in 95:
		radial(TAU*i/95,rr(9.022,11.38))
		b.jewel(Vector3(0,-0.131,0),Vector3(rr(0.63,1.325),rr(0.29,0.737),rr(0.48,1.219)),snow,8)
		b.pop()
func palace():
	for i in 16:
		var a=TAU*i/16
		radial(a,14.4)
		arch(0,0,0,4.694,5.673,1.619,stone)
		b.block(0,6.052,0,5.969,0.543,1.869,flag)
		for y in [5.816,6.344]:b.block(0,y,0,5.961,0.096,2.02,gold)
		pillar(2.79,1,5.833)
		if i%4==0:
			b.block(0,2.472,-0.23,4.748,5.166,0.485,"824131")
			for s in [-1,1]:
				b.block(1.055*s,2.305,0.037,1.946,4.44,0.156,bronze())
				b.block(1.055*s,2.305,0.141,1.754,4.124,0.119,flag)
				for m in 8:
					b.push(Vector3(s*1.065,2.41,0.213),Vector3(0,PI,m*PI/4))
					b.leaf(Vector3(0,0,0),Vector3(0,0.885,0),0.145,trim)
					b.pop()
			b.push(Vector3(0,6.345,-2.61))
			b.lathe(0.761,3.713,1.538,marble,1,28)
			b.loft([[1.412,3.699,3.699],[1.834,3.813,3.813],[2.962,3.392,3.392],[4.044,2.44,2.44],[4.697,1.102,1.102],[5.387,0.082,0.082]],flag,44,0.03,20)
			b.cord(3.852,3.852,1.779,0.089,gold,48)
			b.tube([Vector3(0,5.239,0),Vector3(0,6.66,0)],[0.157,0.015],gold)
			b.jewel(Vector3(0,5.772,0),Vector3.ONE*0.293,gold)
			b.pop()
		elif i%2==0:
			pennant(Vector3(0,5.895,1.229),1.48,2.819)
		else:
			b.push(Vector3(0,0,3.24))
			tree(5.655,false)
			b.pop()
		for j in 11:
			b.push(Vector3(-2.506+j*0.488,6.076,0.962),Vector3(0,0,PI/4))
			b.block(0,0,0,0.238,0.238,0.081,trim)
			b.block(0,0,0.056,0.112,0.112,0.055,flag)
			b.pop()
		b.pop()
	for j in 8:
		radial(TAU*j/8+0.126,12.541)
		b.loft([[0,0.163,0.168],[3,0.155,0.143],[4.7,0.681,0.598],[6.727,0.47,0.517],[8.294,0.012,0.016]],"255646",14,0.164,7)
		b.pop()
func castle():
	for i in 12:
		radial(TAU*i/12,16.3)
		if i in [3,9]:
			b.pop()
			continue
		if i in [1,4,7,10]:
			house(7,4.943,6.4)
		else:
			var h=rr(6.88,10.367)
			b.block(0,h/2,0,8.925,h,2.143,stone)
			for j in 9:b.block(j-4,h+0.27,0,0.653,0.805,1.997,shade)
			for y in [0.533,h*0.63,h-0.368]:
				b.block(0,y,0,8.949,0.171,2.53,marble)
			for j in 16:
				b.block(rr(-4.2,4.2),rr(0.447,h-0.56),1.077,rr(0.37,1.02),0.315,0.081,b.tint(stone,rr(0.863,1.183)))
			arch(0,0,1.578,3.174,4.691,1.128,shade)
			b.block(0,1.859,1.243,3.114,3.836,0.215,beams)
			for j in 13:b.block((j-6)*0.236,1.904,1.397,0.133,3.798,0.124,"282629")
			for j in 6:b.block(0,0.513+j*0.56,1.421,3.079,0.109,0.127,bronze())
			for s in [-1,1]:
				pennant(Vector3(2.944*s,h-0.631,1.642),1.421,3.755)
			b.push(Vector3(4.31,0,0.434))
			b.lathe(h*0.6,1.451,h*1.209,shade,1,14)
			b.lathe(h*1.171,1.651,0.579,marble,1,14)
			for j in 10:
				var a=j*PI/5
				b.block(1.3*sin(a),h*1.216,1.3*cos(a),0.592,0.905,0.593,stone)
			b.pop()
		b.pop()
func tree(h,pine):
	b.tube([Vector3(0,-0.18,0),Vector3(0.1,h*0.456,0),Vector3(-0.355,h*0.82,0.138)],[0.228,0.157,0.065],beams,7)
	if pine:
		for j in 4:
			var r=(0.24-j*0.038)*h
			var y=h*(0.204+j*0.175)
			b.loft([[y,r,r],[y+h*0.348,0.021,0.015]],"244349",11,0.124,5)
			b.loft([[y+0.095*h,r*0.836,r*0.836],[y+h*0.39,0.028,0.028]],snow,11,0.147,5)
	else:
		for j in 9:
			var p=Vector3(rr(-1.342,1.342),h*rr(0.739,1.006),rr(-1.26,1.26))
			b.tube([Vector3(0,h*0.426,0),p],[0.091,0.023],wood,6)
			var col="cf7383" if k==2 else "464935"
			b.jewel(p,Vector3(rr(0.789,1.58),rr(0.62,1.131),rr(0.741,1.541)),b.tint(col,rr(0.789,1.36)),9)
func scenery():
	b.lathe(-0.347,77,0.391,[shade,snow,"c79a6f","444f39","b48c65","736e86"][k],1,32)
	for i in 39:
		radial(TAU*i/39,rr(34,58))
		var h=rr(6.0,20.0) if k!=1 else rr(10,26)
		var col=["997760","677d96","c49068","475667","c28962","624e5d"][k]
		b.loft([[-3,13,16],[h*0.53,7,8],[h*0.84,3.6,3.2,1.8,1.85],[h,0.01,0.01,0.644,2.12]],col,9,0.24,5)
		if k==1:b.loft([[h*0.76,4.79,5.328,1.328,1.091],[h*0.917,2.213,2.447,1.725,1.973],[h+0.048,0.01,0.01,0.639,2.16]],snow,10,0.21,6)
		b.pop()
	for i in 45:
		radial(TAU*i/45,rr(23.2,36.0))
		tree(rr(6.6,12.17),k==1)
		b.pop()
func lighting():
	world_env=WorldEnvironment.new()
	var env=Environment.new()
	world_env.environment=env
	add_child(world_env)
	env.background_mode=Environment.BG_SKY
	sky=Sky.new()
	var weather=ProceduralSkyMaterial.new()
	weather.sky_top_color=Color(["246da5","213059","cb6f63","26364b","1385af","454677"][k])
	weather.sky_horizon_color=Color(["ffe6c3","f7ba9b","ffe8b6","d9d4c8","ffddba","efaa80"][k])
	weather.sky_curve=0.25
	weather.ground_horizon_color=weather.sky_horizon_color
	weather.ground_bottom_color=Color(shade)
	sky.sky_material=weather
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color(["c4d2ec","92b5ee","eacdc8","bccedf","f0d7b9","cfbfec"][k])
	env.ambient_light_energy=[0.345,0.436,0.385,0.396,0.385,0.425][k]
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure=0.92
	env.fog_enabled=true
	env.fog_light_color=Color(["fcdabb","859dc2","f6c79c","939fba","edc089","d1a499"][k])
	env.fog_density=[0.0039,0.006,0.0044,0.0059,0.0041,0.0048][k]
	env.fog_sky_affect=0.21
	key=DirectionalLight3D.new()
	key.rotation_degrees=Vector3([-44,-26,-42,-37,-61,-32][k],[-23,126,37,42,48,-47][k],0)
	key.light_color=Color(["ffe2b5","ecbdab","ffe2aa","e5edfc","ffe8bc","ffbd86"][k])
	key.light_energy=[0.72,0.581,0.681,0.632,0.766,0.83][k]
	key.shadow_enabled=true
	key.directional_shadow_max_distance=44
	key.shadow_normal_bias=2.0
	key.shadow_bias=0.18
	add_child(key)
func _process(_delta):
	if not visible:return
	var t=Time.get_ticks_msec()*0.009
	for i in fans.size():fans[i].position.y=0.024*sin(t*0.72+float(i)*2.1)
	for i in firelights.size():
		firelights[i].light_energy=2.414+0.381*sin(t+float(i))+0.172*sin(t*3.13+float(i))

func palm(h):
	var bias=rr(-0.74,0.74)
	var root=Vector3(bias,h,0)
	b.tube([Vector3(0,-0.18,0),Vector3(-bias*0.19,h*0.35,0),Vector3(bias*0.42,h*0.79,0),root],[0.261,0.181,0.119,0.173],wood,12)
	b.push(root)
	for i in 12:
		b.push(Vector3.ZERO,Vector3(0,i*TAU/12,0))
		var l=rr(1.63,2.964)
		var dy=rr(0.318,1.336)
		var last=Vector3.ZERO
		for j in 10:
			var u=(j+1)*0.1
			var q=Vector3(0,dy*u*2.15-1.621*u*u,l*u)
			for s in [-1,1]:
				var w=0.25*(sin(u*PI)+0.4)
				var d=Vector3(w*s,-0.232,0.246)
				var c=b.tint("497448",rr(0.637,1.263))
				b.tri(last,q,q+d,c)
				b.tri(last,q+d,last+d*0.831,c)
			last=q
		b.pop()
	b.pop()

func market():
	for i in 12:
		radial(TAU*i/12,15.845)
		var h=rr(5.35,8.853)
		var clay=b.tint(stone,rr(0.869,1.146))
		b.block(0,h/2,0,8.69,h,3.54,clay)
		b.block(0,h,0,8.87,0.236,3.9,shade)
		for j in 11:
			b.block((j-5)*0.763,h+0.343,1.449,0.478,0.601,0.42,clay)
		for x in [-2.559,0,2.559]:
			b.block(x,4.153,1.82,1.08,1.678,0.128,beams)
			for m in 6:b.block(x+(m-2.5)*0.171,4.153,1.918,0.073,1.689,0.092,wood)
			b.block(x,4.998,1.832,1.377,0.148,0.605,bronze())
		if i%3==0:
			arch(0,0,1.916,3.137,4.467,0.868,marble)
			b.block(0,1.637,1.857,3.288,3.324,0.13,flag)
			b.jewel(Vector3(0,3.052,1.924),Vector3(1.519,1.397,0.073),flag)
			for x in [-1.929,1.929]:
				b.block(x,h/2,1.617,0.915,h+1.273,1.318,marble)
				pennant(Vector3(x,5.219,2.643),0.942,2.69)
		else:
			var canopy=["b74126","166254","a5632a","87364c"][i%4]
			for j in 14:
				var x=j*0.509-3.54
				var c=canopy if j%2==0 else "e5ce9a"
				b.quad(Vector3(x,3.132,1.779),Vector3(x+0.513,3.132,1.779),Vector3(x+0.513,2.515,4.891),Vector3(x,2.515,4.891),c)
				b.tri(Vector3(x,2.515,4.891),Vector3(x+0.513,2.515,4.891),Vector3(x+0.253,2.19,4.937),c)
			for x in [-3.34,0,3.34]:
				b.tube([Vector3(x,0,4.739),Vector3(x,2.91,4.739)],0.072,wood)
				b.jewel(Vector3(x,2.97,4.739),Vector3.ONE*0.121,gold)
			b.block(0,0.412,3.842,6.51,0.799,1.728,wood)
			for j in 17:
				b.push(Vector3(rr(-3.1,3.1),0.793,rr(3.21,4.285)))
				b.loft([[0,0.104,0.104],[0.228,0.19,0.19],[0.38,0.086,0.086],[0.45,0.098,0.098]],["8f462e","276768","d29554"][j%3],10)
				b.pop()
		if i%4==0:
			b.push(Vector3(0,0,-4))
			b.lathe(6.31,1.483,12.663,clay,1,8)
			for y in [8.244,11.839,12.675]:b.lathe(y,1.936,0.291,marble,1,8)
			b.lathe(13.955,0.998,2.34,stone,1,8)
			b.jewel(Vector3(0,15.143,0),Vector3(1.18,1.157,1.18),flag,20)
			b.pop()
		b.pop()
		radial(TAU*(i+0.483)/12,10.451)
		palm(rr(5.69,8.873))
		b.pop()
	for j in 4:
		radial(j*PI/2+0.535,11.862)
		for i in 26:
			var x=(i-13)*0.478
			var y=4.882+0.049*x*x
			b.tri(Vector3(x,y,0),Vector3(x+0.456,y+0.047*x,0),Vector3(x+0.211,y-0.557,0),["cc6950","cfaa5e",flag][i%3])
		b.pop()
func byzantium():
	for i in 20:
		radial(TAU*i/20,13.534)
		var clay=b.tint("9f4935",rr(0.92,1.25))
		arch(0,0,0,3.471,4.616,1.408,clay)
		for j in 4:
			b.block(0,4.897+j*0.187,0,4.549,0.181,1.749,marble if j%2==0 else clay)
		pillar(2.139,1.063,4.796)
		if i%5==0:
			b.push(Vector3(0,0,-4.997))
			b.block(0,4.539,0,9.771,9.086,7.44,clay)
			for j in 9:
				b.block(0,j*0.945+0.885,0,9.867,0.104,7.59,marble)
			b.lathe(9.987,4.411,2.759,stone,1,24)
			for j in 24:
				radial(j*TAU/24,4.401)
				b.block(0,10.065,0,0.55,1.48,0.173,"3a3851")
				b.block(0,10.065,-0.083,0.243,1.166,0.131,flame)
				b.pop()
			b.jewel(Vector3(0,11.228,0),Vector3(4.713,4.227,4.713),gold,32)
			for y in [11.252,11.492]:b.lathe(y,4.726,0.155,shade,1,30)
			b.lathe(15.374,0.448,1.26,gold)
			for x in [-5.872,5.872]:
				b.push(Vector3(x,0,-0.743))
				b.lathe(4.291,2.191,8.69,stone,1,16)
				b.jewel(Vector3(0,8.567,0),Vector3(2.467,2.229,2.47),"42706b",22)
				b.pop()
			b.pop()
		if i%2==0:pennant(Vector3(0,5.31,1.578),1.69,3.531)
		if i%5 in [2,3]:
			b.push(Vector3(-0.883,0,2.623))
			b.loft([[0,0.246,0.246],[1.993,0.253,0.253],[3.364,0.692,0.661],[6.434,0.446,0.447],[7.643,0.002,0.002]],"244635",12,0.141)
			b.pop()
		b.pop()
	for i in 72:
		radial(i*TAU/72,6.551)
		for j in [-1,1]:
			b.push(Vector3(j*0.123,0.012,0),Vector3(0,PI/4,0))
			b.block(0,0,0,0.153,0.013,0.155,gold if i%2==0 else flag)
			b.pop()
		b.pop()
var fans=[]
func stands():
	var count=[84,41,52,48,54,61][k]
	for phase in 3:
		for i in count:
			if i%3!=phase:continue
			var a=TAU*(i+0.15)/count
			if absf(sin(a))<0.177:continue
			var row=(i+phase)%3 if k==0 else i%2
			var r=10.05+row*0.72 if k==0 else 9.91+row*0.51
			var y=0.367+row*0.47 if k==0 else 0.1+row*0.23
			radial(a+rr(-0.02,0.02),r)
			b.push(Vector3(0,y,0),Vector3(0,rr(-0.24,0.24),0))
			var h=rr(1.47,1.81)
			var cloth=b.tint([flag,marble,"443332","454553","966744","513c56","204852","786956"][rng.randi_range(0,7)],rr(0.65,0.9))
			var skin=b.tint(["ba7951","945935","ce916d","7e4c34"][rng.randi_range(0,3)])
			b.tube([Vector3(0,0.035,0),Vector3(0,h*0.55,0),Vector3(0,h*0.778,0)],[0.259,0.162,0.239],cloth,7)
			b.jewel(Vector3(0,h*0.885,0),Vector3(0.15,0.207,0.162),skin,7)
			b.jewel(Vector3(0,h*0.94,-0.032),Vector3(0.176,0.146,0.164),beams if i%2 else flag,7)
			for side in [-1,1]:
				var end=Vector3(side*rr(0.18,0.41),h*rr(0.63,1.219),rr(0.18,0.354))
				b.tube([Vector3(side*0.149,h*0.74,0),Vector3(side*0.311,end.y*0.5+h*0.357-0.108,0.129),end],[0.103,0.079,0.052],cloth,6)
				b.jewel(end,Vector3(0.054,0.079,0.06),skin,6)
			b.pop()
			b.pop()
		fans.append(b.build(self))
		b=Brush.new(7351+phase)
