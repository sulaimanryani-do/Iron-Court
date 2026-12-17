extends RefCounted
## Lofted sections, swept curves, relief and hand-shaped panels.
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var indices=PackedInt32Array()
var world=Transform3D.IDENTITY
var stack=[]
var rng=RandomNumberGenerator.new()
const O=Vector3.ZERO
static var finish_material:ShaderMaterial

func _init(seed_value=108):
	rng.seed=seed_value
func rnd(a,b):
	return rng.randf_range(a,b)
func push(position=O,angle=O,stretch=Vector3.ONE):
	stack.append(world)
	world=world*Transform3D(Basis.from_euler(angle).scaled_local(stretch),position)
func pop():
	world=stack.pop_back()
func point(p):
	return world*p
func tint(c,f=1.0,metal=0.0):
	var a=Color(c) if c is String else c
	return Color(a.r*f,a.g*f,a.b*f,maxf(metal,0.0 if c is String else a.a))

func v(p,n,c):
	vertices.append(world*p)
	normals.append((world.basis*n).normalized())
	colors.append(c if c is Color else tint(c))
func quad(a,b,c,d,col,flip=false):
	var n=((d-a).cross(b-a)).normalized()
	if n.is_zero_approx(): n=((c-a).cross(b-a)).normalized()
	if flip:n=-n
	var ix=vertices.size()
	v(a,n,col)
	v(b,n,col)
	v(c,n,col)
	v(d,n,col)
	idx(ix,ix+1,ix+2,ix+3)
func idx(a,b,c,d):
	indices.append(a)
	indices.append(b)
	indices.append(c)
	indices.append(a)
	indices.append(c)
	indices.append(d)
func tri(a,b,c,col):
	var n=((c-a).cross(b-a)).normalized()
	var ix=vertices.size()
	v(a,n,col)
	v(b,n,col)
	v(c,n,col)
	indices.append(ix)
	indices.append(ix+1)
	indices.append(ix+2)

# A profile row contains y, x radius, z radius, optional z and x offsets.
func ring(q,a,flute=0.0,ribs=12):
	var r=1+flute*(sin(a*ribs+q[0]*2.7)+0.4*sin(a*ribs*2-q[0]*0.79))
	return Vector3(sin(a)*q[1]*r+(q[4] if q.size()>4 else 0),q[0],-cos(a)*q[2]*r+(q[3] if q.size()>3 else 0))
func loft(rows,col,n=20,flute=0.0,ribs=12,start=-PI,arc=TAU,dip=0.0):
	var ix=vertices.size()
	var c=tint(col)
	for j in rows.size():
		var q=rows[j]
		for i in n+1:
			var a=start+arc*i/n
			var p=ring(q,a,flute,ribs)
			var tangent=ring(q,a+0.006,flute,ribs)-ring(q,a-0.006,flute,ribs)
			var up=ring(rows[mini(j+1,rows.size()-1)],a,flute,ribs)-ring(rows[maxi(0,j-1)],a,flute,ribs)
			var f=up.cross(tangent).normalized()
			if f.is_zero_approx(): f=Vector3(sin(a),0,-cos(a))
			p.y+=dip*(1.0-float(j)/(rows.size()-1))*(1.0-cos(a))
			var patina=0.95+0.045*sin(a*3+q[0]*5.0)+0.04*cos(8*a)
			v(p,f,tint(c,patina))
			if i*j>0:
				var k=ix+j*(n+1)+i
				idx(k-n-2,k-n-1,k,k-1)
func lathe(y,r,h,col,zscale=1.0,n=20):
	var e=minf(0.012,h*0.19)
	loft([[y-h/2,0.0001,0.0001],[y-h/2,r-e,(r-e)*zscale],[y-h/2+e,r,r*zscale],[y+h/2-e,r,r*zscale],[y+h/2,r-e,(r-e)*zscale],[y+h/2,0.0001,0.0001]],col,n)
func jewel(p,s,col,n=10):
	var ix=vertices.size()
	for j in 7:
		var b=-PI/2+PI*j/6
		for i in n+1:
			var a=TAU*i/n
			var f=Vector3(sin(a)*cos(b),sin(b),-cos(a)*cos(b))
			v(p+f*s,(f/s).normalized(),col)
			if i*j>0:
				var k=ix+j*(n+1)+i
				idx(k-n-2,k-n-1,k,k-1)
func tube(path,radii,c,n=8):
	var ix=vertices.size()
	var t=Vector3(0,0,1)
	for j in path.size():
		var axis=(path[mini(j+1,path.size()-1)]-path[maxi(j-1,0)]).normalized()
		if absf(axis.dot(t))>0.98:t=Vector3(1,0,0)
		t=(t-axis*t.dot(axis)).normalized()
		var b=axis.cross(t)
		var r=radii[j] if radii is Array else radii
		for i in n+1:
			var a=TAU*i/n
			var f=t*cos(a)+b*sin(a)
			v(path[j]+r*f,f,c)
			if i*j>0:
				var k=ix+j*(n+1)+i
				idx(k-n-2,k-n-1,k,k-1)
func cord(rx,rz,y,r,c,n=26,dz=0.0,a=-PI,span=TAU,slope=0.0):
	var pp=[]
	for i in n+1:
		var b=a+span*i/n
		pp.append(Vector3(sin(b)*rx,y+sin(b)*slope,dz-cos(b)*rz))
	tube(pp,r,c,6)
func beam(a,b,w,h,c):
	var axis=(b-a).normalized()
	var t=Vector3.UP if absf(axis.y)<0.94 else Vector3.BACK
	var u=t.cross(axis).normalized()*w/2
	var f=axis.cross(u).normalized()*h/2
	var p=[u+f,u-f,-u-f,-u+f]
	for i in 4:
		quad(a+p[i],b+p[i],b+p[(i+1)%4],a+p[(i+1)%4],c)
	quad(a+p[0],a+p[1],a+p[2],a+p[3],c)
	quad(b+p[3],b+p[2],b+p[1],b+p[0],c)
func block(x,y,z,w,h,d,c):
	beam(Vector3(x-w/2,y,z),Vector3(x+w/2,y,z),d,h,c)
func blade(points,z,depth,c):
	# A raised ridge traces the middle of an ornament with tapering edges.
	for j in range(points.size()-1):
		var a=points[j]
		var b=points[j+1]
		for s in [-1,1]:
			var u=Vector3(a.x+s*a.z,a.y,z)
			var w=Vector3(b.x+s*b.z,b.y,z)
			for k in [-1,1]:
				quad(u,w,Vector3(b.x,b.y,z+k*depth),Vector3(a.x,a.y,z+k*depth),c)
func leaf(a,b,w,col):
	var f=(b-a).normalized().cross(Vector3.BACK)*w
	var m=a.lerp(b,0.44)
	var ridge=m+Vector3(0,0,-0.43*w)
	for s in [-1,1]:
		tri(a,m+s*f,ridge,col)
		tri(ridge,m+s*f,b,col)
func line2(path,z,r,c):
	var pts=[]
	for p in path: pts.append(Vector3(p[0],p[1],z))
	tube(pts,r,c,6)

func build(parent):
	if vertices.is_empty():return null
	var g=ArrayMesh.new()
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_COLOR]=colors
	a[Mesh.ARRAY_INDEX]=indices
	g.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var mi=MeshInstance3D.new()
	mi.mesh=g
	if not finish_material:
		finish_material=ShaderMaterial.new()
		finish_material.shader=preload("res://forge.gdshader")
		var im=Image.create(256,256,false,Image.FORMAT_RGB8)
		var rand=RandomNumberGenerator.new()
		rand.seed=5245
		var noise=FastNoiseLite.new()
		noise.frequency=0.041
		noise.fractal_octaves=4
		for y in 256:
			for x in 256:
				var u=float(x)/256
				var w=float(y)/256
				var n=lerpf(lerpf(noise.get_noise_2d(x,y),noise.get_noise_2d(x-256,y),u),lerpf(noise.get_noise_2d(x,y-256),noise.get_noise_2d(x-256,y-256),u),w)
				im.set_pixel(x,y,Color(n*0.74+0.5,rand.randf(),(0.5+0.5*sin(y*1.57+sin(x*1.57)*0.46))))
		im.generate_mipmaps()
		finish_material.set_shader_parameter("grain",ImageTexture.create_from_image(im))
	mi.material_override=finish_material
	parent.add_child(mi)
	return mi
