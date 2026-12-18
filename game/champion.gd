extends Node3D
const Brush=preload("res://surface.gd")
const O=Vector3.ZERO
const NAMES=["Marcus","Eirik","Bahram","Rowan","Zayd","Niketas"]
const CULTURE=["Roman","Norse","Persian","English","Arab","Byzantine"]
const GEAR=["Gladius","Dane axe","Spear","Longsword","Sabre","Morning star"]
const COLORS=["8d1c1d","1c3e60","0d666c","52295e","18533f","762d21"]
const MARK=["d99848","d7d0ac","ffcf62","d8bea1","efc26e","f8ce75"]
var kind
var now_kit
var tone
var skin
var trim
var metal
var bronze
var silk
var pelt
var b
var pelvis
var chest
var skull
var cape
var shoulders=[]
var elbows=[]
var wrists=[]
var hips=[]
var knees=[]
var feet=[]
var skirts=[]
var cloth=[]
var mantle
var shadow
var helm
var gold
var iron
var dark
var lining
var leather
var edge
var speed_scale=1.0
const SHIELD=[true,true,true,false,false,true]

func joint(p,xyz=O):
	var n=Node3D.new()
	p.add_child(n)
	n.position=xyz
	return n
func commit(p):
	var mesh=b.build(p)
	b=Brush.new(671+kind)
	return mesh

func construct(k:int):
	kind=k
	now_kit=k
	b=Brush.new(k*517)
	tone=b.tint(COLORS[k],1,0.12)
	trim=b.tint(MARK[k],1,0.82)
	skin=b.tint(["b77b59","bb8666","986349","a96545","905d3f","ac7456"][k],1,0.08)
	bronze=b.tint("986436",1,0.74)
	iron=b.tint("58606c",1,0.82)
	gold=b.tint("daa054",1,0.88)
	edge=b.tint("d1d1cb",1,0.89)
	dark=b.tint("1a1a1e",1,0.54)
	metal=[b.tint("858684",1,0.8),b.tint("4e5053",1,0.74),bronze,iron,b.tint("605747",1,0.71),b.tint("815438",1,0.79)][k]
	silk=b.tint(["a62720","254562","177e7a","4a254d","d7c7a2","903527"][k],1,0.12)
	lining=b.tint(silk,0.45)
	leather=b.tint("4a2d21",1,0.13)
	pelt=b.tint("796452",1,0.14)
	var w=[1.0,1.103,0.995,1.045,0.975,1.046][k]
	scale=Vector3(w,[1.0,1.02,1.027,1.053,1.023,1.005][k],1)
	pelvis=joint(self,Vector3(0,0.93,0))
	chest=joint(pelvis,Vector3(0,0.045,0))
	skull=joint(chest,Vector3(0,0.579,-0.021))
	skull.scale=Vector3([1.028,1.103,0.98,1.0,1.017,1.048][k],[1.0,1.016,1.047,1.0,1.066,0.967][k],1.036)
	cape=joint(chest,Vector3(0,0.512,0.122))
	torso()
	face()
	for s in [1,-1]: limbs(s)
	props()
	drape()
	pose(0,k*0.32)

func emblem(pos,r,symbol,c):
	b.push(pos,O,Vector3.ONE*r)
	match symbol:
		0:
			for s in [-1,1]:
				for i in 6:
					b.leaf(Vector3(s*(0.11+0.088*i),0.11-0.058*i,0),Vector3(s*(0.42+0.112*i),0.94-0.136*i,0),0.067,c)
					b.leaf(Vector3(s*(0.085+0.077*i),-0.11+0.016*i,0),Vector3(s*(0.27+0.109*i),-0.85+0.114*i,0),0.044,c)
			b.leaf(Vector3(0,-1.16,0),Vector3(0,1.16,0),0.068,c)
		1:
			b.line2([[-0.06,0.02],[0.12,0.21],[0.24,0.42],[0.2,0.59],[0.08,0.72],[-0.12,0.69],[-0.31,0.55],[-0.11,0.58]],0,0.059,c)
			b.leaf(Vector3(0.06,0.44,0),Vector3(0.57,-0.64,0),0.165,c)
			for i in 5:
				b.leaf(Vector3(0.108,0.38-i*0.117,0),Vector3(-0.88+i*0.095,0.014-0.209*i,0),0.076,c)
			b.leaf(Vector3(0.12,0.23,0),Vector3(0.84,-0.015,0),0.116,c)
		2:
			for i in 12:
				b.push(O,Vector3(0,0,TAU*i/12))
				b.leaf(Vector3(0,0.153,0),Vector3(0,0.97,0),0.123,c)
				b.leaf(Vector3(0,0.46,-0.061),Vector3(0,0.841,-0.061),0.066,tone)
				b.pop()
		3:
			b.line2([[0.08,0.06],[0.29,-0.2],[0.59,-0.27],[0.79,0.12],[0.57,0.41],[0.42,0.7],[0.62,0.79]],0,0.05,c)
			b.leaf(Vector3(-0.23,0.57,0),Vector3(0.42,-0.51,0),0.264,c)
			b.line2([[-0.03,0.34],[-0.34,0.58],[-0.65,0.62],[-0.49,0.82],[-0.03,0.79],[0.1,0.61],[0.02,0.34]],0,0.111,c)
			for a in [0.23,-0.12]:
				b.line2([[-0.02,a],[-0.49,a+0.086],[-0.72,a+0.31]],0,0.066,c)
				b.line2([[0.19,-0.32],[a*2.9,-0.7],[a*2.9-0.17,-0.76]],0,0.073,c)
		4,5:
			for i in 8:
				b.push(O,Vector3(0,0,PI*i/4))
				b.leaf(Vector3(0,0.06,0),Vector3(0,1,0),0.14,c)
				b.line2([[-0.22,0.56],[0,0.97],[0.22,0.56]],0,0.022,c)
				b.pop()
	b.pop()

func torso():
	b.loft([[-0.14,0.19,0.138],[0.0,0.205,0.146],[0.058,0.18,0.128]],lining,30,0.031)
	commit(pelvis)
	b.loft([[-0.02,0.199,0.139],[0.116,0.169,0.122],[0.224,0.19,0.143],[0.36,0.235,0.16,-0.009],[0.43,0.244,0.138],[0.49,0.196,0.121],[0.558,0.1,0.09],[0.651,0.081,0.08]],dark,34,0.027)
	for i in 7:
		var y=0.082+i*0.051
		var r=0.178+0.055*smoothstep(0.11,0.35,y)
		var d=0.136+0.032*smoothstep(0.102,0.37,y)
		b.loft([[y-0.008,r,d],[y,r+0.009,d+0.008],[y+0.026,r+0.008,d+0.005],[y+0.055,r+0.009,d+0.006]],metal,32)
		b.cord(r+0.008,d+0.006,y,0.004,bronze if kind!=3 else edge)
		if kind in [1,2,4,5]:
			for j in 17:
				var a=(j-8)*0.178+(0.063 if i%2==1 else 0)
				b.push(Vector3(r*1.04*sin(a),y+0.023,-(d+0.007)*cos(a)),Vector3(0,-a,0))
				b.blade([Vector3(0,-0.028,0.004),Vector3(0,-0.018,0.018),Vector3(0,0.019,0.018),Vector3(0,0.032,0)],0,0.009,b.tint(metal,b.rnd(0.72,1.17)))
				b.jewel(Vector3(0,0.007,-0.011),Vector3(0.004,0.004,0.003),gold,5)
				b.pop()
	b.loft([[0.318,0.221,0.17],[0.352,0.245,0.189],[0.403,0.249,0.182],[0.464,0.218,0.156],[0.506,0.134,0.096],[0.532,0.104,0.084]],metal,36,0.01)
	if kind in [3,4,5]:
		b.loft([[0.04,0.188,0.163],[0.16,0.188,0.162],[0.32,0.242,0.192],[0.392,0.255,0.193],[0.493,0.195,0.17]],tone,24,0.024,14,-0.56,1.12)
		for s in [-1,1]:
			b.tube([Vector3(0.097*s,0.034,-0.143),Vector3(0.096*s,0.16,-0.14),Vector3(0.129*s,0.32,-0.166),Vector3(0.134*s,0.398,-0.17),Vector3(0.108*s,0.48,-0.14)],0.005,trim)
	if kind==1:
		for s in [-1,1]:
			for shift in [-0.021,0.021]:
				var pp=[Vector3(s*0.165+shift,0.08,-0.103),Vector3(s*0.092+shift,0.198,-0.166),Vector3(shift,0.293,-0.197),Vector3(-s*0.157+shift,0.461,-0.161)]
				b.tube(pp,0.024,leather)
	else:emblem(Vector3(0,0.327,-0.209),0.101,kind,trim)
	b.lathe(0.029,0.213,0.093,leather,0.765,32)
	for y in [-0.012,0.066]:b.cord(0.214,0.164,y,0.006,bronze)
	for i in 20:
		var a=i*PI/10
		b.jewel(Vector3(0.212*sin(a),0.03,-0.165*cos(a)),Vector3.ONE*0.01,trim,6)
	b.jewel(Vector3(0,0.026,-0.167),Vector3(0.061,0.052,0.016),gold,16)
	b.jewel(Vector3(0,0.026,-0.18),Vector3(0.039,0.036,0.008),tone)
	emblem(Vector3(0,0.026,-0.191),0.029,4,gold)
	for j in 5:
		b.cord(0.175-j*0.013,0.164-j*0.012,0.478+0.019*j,0.035,b.tint(silk,0.67+j*0.092),32,0,-PI,TAU,0.024*sin(j))
	for s in [1,-1]:
		b.jewel(Vector3(0.169*s,0.465,-0.141),Vector3(0.043,0.047,0.022),gold,14)
		b.jewel(Vector3(0.169*s,0.465,-0.16),Vector3(0.034,0.035,0.009),leather)
		emblem(Vector3(0.169*s,0.465,-0.169),0.03,2,trim)
		if kind==1: fur(Vector3(s*0.22,0.49,0),0.195,0.2,130)
	commit(chest)
	for s in [1,-1]:
		for t in 4:
			var anchor=joint(pelvis)
			anchor.rotation.y=s*(0.217+t*0.44)
			var j=joint(anchor,Vector3(0,0,-0.147-0.018*t))
			skirts.append(j)
			var h=[0.329,0.281,0.411,0.431,0.478,0.383][kind]-t*0.016
			var w=0.061
			b.blade([Vector3(0,-h,0.002),Vector3(0,-h+0.035,0.08),Vector3(0,-0.134,0.063),Vector3(0,0.012,w)],0,0.018,tone)
			for a in [-1,1]:
				b.tube([Vector3(0,-h+0.008,-0.013),Vector3(a*0.071,-h+0.043,-0.012),Vector3(a*0.056,-0.105,-0.01),Vector3(a*w,0,-0.01)],0.004,trim,5)
				for m in 3:
					b.leaf(Vector3(0,-h+0.044+m*0.035,-0.022),Vector3(a*0.042,-h+0.091+m*0.036,-0.02),0.009,trim)
			if kind not in [3,4]:
				for m in 3:
					var v0=-0.057*m
					b.blade([Vector3(0,v0-0.072,0),Vector3(0,v0-0.054,0.049),Vector3(0,v0,0.051),Vector3(0,v0+0.006,0)],-0.022,0.009,metal)
					b.jewel(Vector3(0,v0-0.044,-0.031),Vector3.ONE*0.008,gold,6)
			commit(j)
func fur(center,rx,rz,count):
	for i in count:
		var a=b.rnd(0,TAU)
		var u=b.rnd(0.19,1.0)
		var p=center+Vector3(rx*u*sin(a),0.099*(1-u*u),rz*u*cos(a))
		var d=Vector3(0.049*sin(a),-0.093*u,0.05*cos(a))
		b.tube([p-Vector3(0,0.013,0),p+d*0.57+Vector3(0,0.014,0),p+d*b.rnd(1.0,1.9)],[0.033,0.021,0.0004],b.tint(pelt,b.rnd(0.6,1.6)),5)

func face():
	if kind==3:
		b.loft([[-0.037,0.102,0.12],[-0.025,0.141,0.154],[0.033,0.128,0.166],[0.102,0.135,0.15],[0.137,0.143,0.152],[0.21,0.147,0.153],[0.26,0.127,0.134],[0.298,0.061,0.081],[0.31,0.001,0.001]],iron,32)
		b.loft([[0.111,0.144,0.155],[0.125,0.145,0.161],[0.144,0.148,0.16]],"0d0e10",30,0,1,-1.25,2.5)
		for y in [-0.023,0.108,0.145,0.209]:
			b.cord(0.143 if y<0.2 else 0.148,0.157,y,0.005,bronze)
		for s in [-1,1]:
			b.tube([Vector3(0,0.298,0),Vector3(s*0.094,0.28,0),Vector3(s*0.142,0.22,0),Vector3(s*0.143,0.037,0)],0.009,edge)
			for i in 4:
				for j in 3:
					var a=(0.251+0.211*i)*s
					b.jewel(Vector3(0.133*sin(a),0.015+j*0.032,-(0.167-j*0.003)*cos(a)),Vector3(0.008,0.011,0.006),"111419",7)
		b.tube([Vector3(0,-0.025,-0.155),Vector3(0,0.044,-0.173),Vector3(0,0.194,-0.159),Vector3(0,0.269,-0.129),Vector3(0,0.313,0),Vector3(0,0.248,0.148)],[0.016,0.012,0.009,0.006,0.007,0.004],gold)
		emblem(Vector3(0,0.185,-0.167),0.032,4,trim)
	else:
		b.loft([[-0.02,0.049,0.034,-0.068],[-0.003,0.069,0.083,-0.042],[0.027,0.094,0.105,-0.021],[0.059,0.103,0.113,-0.014],[0.082,0.111,0.121,-0.01],[0.101,0.114,0.119,-0.007],[0.121,0.112,0.113,-0.003],[0.139,0.115,0.127,-0.005],[0.171,0.117,0.129],[0.223,0.107,0.124],[0.261,0.072,0.079],[0.276,0.001,0.001]],skin,38)
		b.loft([[0.06,0.013,0.012,-0.131],[0.073,0.021,0.019,-0.14],[0.086,0.016,0.021,-0.139],[0.128,0.012,0.016,-0.117],[0.148,0.008,0.011,-0.115]],skin,16)
		for s in [-1,1]:
			b.jewel(Vector3(s*0.015,0.071,-0.14),Vector3(0.013,0.008,0.01),b.tint(skin,0.89))
			b.jewel(Vector3(s*0.111,0.087,0),Vector3(0.021,0.04,0.021),skin)
			b.push(Vector3(s*0.045,0.11,-0.113),Vector3(0,-s*0.39,s*0.093))
			b.jewel(O,Vector3(0.031,0.011,0.009),b.tint(skin,0.48),14)
			b.jewel(Vector3(0,0,-0.005),Vector3(0.021,0.006,0.006),"baa890",12)
			b.jewel(Vector3(-s*0.003,0.001,-0.01),Vector3(0.008,0.008,0.003),"201711",12)
			b.jewel(Vector3(-s*0.005,0.004,-0.013),Vector3.ONE*0.002,"ffe1af",6)
			b.tube([Vector3(-s*0.028,0.009,-0.006),Vector3(0,0.013,-0.008),Vector3(s*0.029,0.003,-0.001)],[0.007,0.006,0.003],b.tint(skin,0.86))
			b.tube([Vector3(-s*0.031,0.011,-0.008),Vector3(-s*0.011,0.02,-0.013),Vector3(s*0.018,0.02,-0.011),Vector3(s*0.041,0.016,0)],[0.007,0.009,0.007,0.002],"33241b")
			b.pop()
		b.line2([[-0.037,0.033],[-0.018,0.039],[0,0.035],[0.018,0.039],[0.037,0.033]],-0.127,0.004,"583124")
		b.line2([[-0.025,0.029],[0,0.027],[0.025,0.029]],-0.126,0.005,b.tint(skin,0.79))
		beard()
		if kind==1:
			b.loft([[0.159,0.119,0.122,0.017],[0.201,0.121,0.135,0.008],[0.245,0.109,0.128],[0.269,0.086,0.095],[0.28,0.002,0.003]],"69311c",27,0.034)
			for i in 46:
				var a=(i-22.5)*0.065
				var x=sin(a)*0.112
				b.tube([Vector3(x,0.179-0.048*abs(sin(a)),-0.135*cos(a)),Vector3(x*1.03,0.29-0.101*abs(sin(a)),-0.098*cos(a)),Vector3(x*0.82,0.291-0.038*abs(sin(a)),0.055),Vector3(x*0.28,0.221,0.146),Vector3(x*0.13,0.244,0.211)],[0.007,0.022,0.023,0.019,0.004],b.tint("62351f",b.rnd(0.63,1.51)),7)
			b.jewel(Vector3(0,0.232,0.178),Vector3(0.066,0.05,0.06),"6f341c",16)
		elif kind==4:
			for i in 8:
				b.push(Vector3(0,0.154+0.017*i,0),Vector3(0.12*cos(i*0.83),0,0.16*sin(i*1.27)))
				var r=0.132-0.005*max(0,i-3)
				b.cord(r,r+0.016,0,0.033,b.tint(silk,0.83+0.14*sin(i*1.2)),36)
				b.pop()
			b.jewel(Vector3(0,0.25,0),Vector3(0.122,0.062,0.141),silk)
			b.cord(0.153,0.169,0.192,0.012,tone,36,0,-PI,TAU,-0.027)
			emblem(Vector3(0,0.183,-0.183),0.038,4,gold)
			for s in [-1,1]:
				b.tube([Vector3(s*0.126,0.175,0.052),Vector3(s*0.134,0.097,0.074),Vector3(s*0.146,-0.016,0.109),Vector3(s*0.174,-0.163,0.155)],[0.03,0.037,0.055,0.052],silk)
		else:
			var top=[0.288,0,0.347,0,0,0.315][kind]
			b.loft([[0.144,0.137,0.153],[0.162,0.144,0.158],[0.199,0.14,0.155],[0.235,0.122,0.137],[top-0.03,0.065,0.073],[top,0.009,0.012]],metal,40,0.032,16)
			for h in [0.151,0.178]:b.cord(0.146,0.164,h,0.007,gold,32)
			for j in 19:
				var a=(j-9)*0.155
				b.jewel(Vector3(0.143*sin(a),0.164,-0.16*cos(a)),Vector3.ONE*0.006,trim,5)
			emblem(Vector3(0,0.191,-0.17),0.038,4,trim)
			for s in [1,-1]:
				b.push(Vector3(s*0.111,0.107,-0.044),Vector3(-0.253,s*0.966,-0.163*s))
				b.blade([Vector3(0,-0.146,0.004),Vector3(0,-0.114,0.055),Vector3(0,-0.026,0.033),Vector3(0,0.054,0.058)],0,0.017,metal)
				b.line2([[-0.047,-0.109],[0,-0.14],[0.047,-0.109]],-0.008,0.005,gold)
				b.jewel(Vector3(0,0,-0.019),Vector3(0.024,0.024,0.008),gold)
				b.pop()
			if kind==0:
				for i in 78:
					var a=-0.771+i*0.033
					b.push(Vector3(0,0.152,0),Vector3(a,0,0))
					b.tube([Vector3(0,0.132,0),Vector3(0,0.186,0),Vector3(0,0.215,0)],[0.024,0.034,0.035],bronze,6)
					for j in 3:
						var x=(j-1)*0.026
						b.tube([Vector3(x,0.208,0),Vector3(x*1.22,0.284,0.031),Vector3(x*1.36,b.rnd(0.315,0.364),b.rnd(0.073,0.113))],[0.017,0.015,0.001],b.tint(tone,b.rnd(0.75,1.4)),5)
					b.pop()
			else:
				b.loft([[top-0.024,0.045,0.044],[top,0.025,0.025],[top+0.064,0.005,0.005]],gold)
				b.loft([[-0.103,0.184,0.177],[0.02,0.151,0.132],[0.162,0.137,0.139]],tone if kind==2 else dark,31,0.043,14,1.05,TAU-2.1)
				if kind==5:
					for j in 24:
						var a=j*TAU/24
						b.tube([Vector3(0,top,0),Vector3(0.054*sin(a),top+0.09,0.029*cos(a)),Vector3(0.056*sin(a),top+0.086,0.22),Vector3(0.046*sin(a),top-0.137,0.267)],[0.008,0.013,0.012,0.001],b.tint(tone,b.rnd(0.66,1.17)))
	helm=commit(skull)
func beard():
	var col=["49302a","71371d","211819","","1a1515","542d1f"][kind]
	var h=[0.012,0.148,0.065,0,0.112,0.038][kind]
	for i in 57:
		var a=(i-28)*0.052
		var u=sin(a)
		var f=cos(a)
		var y=0.013+abs(u)*0.08
		var p=Vector3(0.107*u,y,-0.115*f-0.01)
		var e=Vector3(0.121*u,0.019,-0.134*f-0.012)
		b.tube([p,p.lerp(e,0.56),e,Vector3((0.109 if kind==1 else 0.079)*u,-h*f+b.rnd(-0.018,0.008),-0.134*f-0.005)],[0.004,0.012,0.017,0.002],b.tint(col,b.rnd(0.73,1.34)),6)
	for s in [-1,1]:
		b.tube([Vector3(0,0.053,-0.138),Vector3(s*0.022,0.055,-0.139),Vector3(s*0.048,0.039,-0.131),Vector3(s*0.066,0.007,-0.133)],[0.004,0.012,0.014,0.003],col)
	if kind==1:
		for i in 10:
			b.jewel(Vector3(0.008*sin(i*2.7),-0.076-i*0.019,-0.169-0.004*i),Vector3(0.025,0.026,0.024),gold if i in [3,8] else col)

func limbs(s:int):
	var a=joint(chest,Vector3(s*0.244,0.431,0))
	var f=joint(a,Vector3(0,-0.312,0))
	var hand=joint(f,Vector3(0,-0.323,0))
	shoulders.append(a)
	elbows.append(f)
	wrists.append(hand)
	b.loft([[-0.348,0.056,0.055],[-0.279,0.067,0.07],[-0.192,0.084,0.092,-0.014],[-0.136,0.089,0.101,-0.013],[-0.085,0.073,0.091],[0.036,0.087,0.093],[0.084,0.033,0.039]],skin if kind==0 else tone,24,0.036,8)
	# Overlapping shoulder lames flare away from the neck and narrow at the arm.
	b.push(Vector3(0.012*s,0,0),Vector3(0,0,-0.34*s))
	var silk_arm=kind in [1,4]
	for j in [2,1,0]:
		var y=-j*0.052
		var r=0.132-j*0.009
		var col=metal if not silk_arm else b.tint(tone,0.73+j*0.124)
		b.loft([[y-0.037,r,0.154-j*0.009],[y-0.016,r-0.001,0.153-j*0.01],[y+0.022,r*0.922,0.138-j*0.01],[y+0.063,r*0.67,0.104],[y+0.086,r*0.43,0.057],[y+0.095,0.001,0.001]],col,28,0.014,7)
		b.cord(r,0.154-j*0.009,y-0.036,0.005,trim,28)
		for i in 12:
			var u=(i-5.5)*0.314
			b.jewel(Vector3(r*sin(u),y-0.019,-(0.154-j*0.009)*cos(u)),Vector3.ONE*0.006,bronze,6)
	b.pop()
	if kind==1:
		fur(Vector3(s*0.061,0.032,0),0.112,0.162,78)
	if kind==3:
		b.push(Vector3(s*0.082,-0.026,-0.09),Vector3(0,-s*0.9,-s*0.27))
		emblem(Vector3(0,0,-0.022),0.042,4,gold)
		b.pop()
	commit(a)
	b.loft([[-0.292,0.049,0.051],[-0.251,0.057,0.059],[-0.127,0.081,0.075],[-0.066,0.085,0.084],[0.014,0.071,0.076],[0.047,0.041,0.041]],leather if kind!=3 else iron,20)
	b.loft([[-0.268,0.064,0.067],[-0.236,0.064,0.07],[-0.104,0.086,0.088],[-0.059,0.088,0.089]],metal if kind!=1 else leather,20,0.037,7,-2.36,4.72)
	for j in 3:
		b.cord(0.067+0.011*j,0.07+0.01*j,-0.257+0.091*j,0.008,trim if j!=1 else bronze)
	b.leaf(Vector3(0,-0.252,-0.073),Vector3(0,-0.057,-0.094),0.031,bronze)
	commit(f)
	var glove=metal if kind in [3,5] else leather
	b.loft([[-0.079,0.038,0.043],[-0.057,0.057,0.063],[-0.014,0.059,0.068],[0.058,0.051,0.052],[0.095,0.054,0.049]],glove,16,0.031)
	for j in 4:
		var y=0.038-j*0.031
		b.tube([Vector3(0.048*s,y,0.014),Vector3(0.057*s,y,-0.044),Vector3(0.035*s,y,-0.071),Vector3(-0.027*s,y,-0.055),Vector3(-0.052*s,y,-0.014)],[0.017,0.02,0.019,0.016,0.01],b.tint(glove,1.14),9)
	b.tube([Vector3(-s*0.039,0.04,0.018),Vector3(-s*0.061,0.024,-0.048),Vector3(-s*0.016,-0.016,-0.074)],[0.033,0.024,0.014],glove)
	commit(hand)
	var h=joint(pelvis,Vector3(0.118*s,0,0))
	var kn=joint(h,Vector3(0,-0.437,0))
	var ft=joint(kn,Vector3(0,-0.435,0))
	hips.append(h)
	knees.append(kn)
	feet.append(ft)
	b.loft([[-0.484,0.073,0.072],[-0.411,0.084,0.086],[-0.363,0.099,0.094],[-0.309,0.091,0.106],[-0.202,0.111,0.123],[-0.072,0.121,0.137],[0.028,0.109,0.116],[0.065,0.076,0.081]],skin if kind==0 else lining,24,0.05,9)
	commit(h)
	b.loft([[-0.453,0.07,0.068],[-0.361,0.059,0.069],[-0.266,0.077,0.079,0.006],[-0.176,0.088,0.098,0.016],[-0.106,0.086,0.094,0.009],[-0.039,0.081,0.086],[0.045,0.087,0.092],[0.081,0.061,0.072]],leather,20)
	var leg=[bronze,leather,metal,iron,leather,metal][kind]
	b.loft([[-0.405,0.074,0.085],[-0.335,0.067,0.082],[-0.221,0.088,0.091],[-0.13,0.093,0.094],[-0.065,0.087,0.092]],leg,20,0.024,7,-1.98,3.96)
	for j in 3:
		b.cord([0.081,0.095,0.093][j],[0.088,0.104,0.1][j],-0.37+j*0.141,0.012,leather if kind in [0,1] else bronze,20)
	if kind==1: fur(Vector3(0,-0.117,0),0.1,0.111,55)
	else:
		b.loft([[-0.134,0.054,0.112],[-0.075,0.095,0.118],[-0.016,0.098,0.125],[0.037,0.084,0.109],[0.079,0.042,0.091]],leg,21,0.061,6,-1.61,3.22)
		b.leaf(Vector3(0,-0.352,-0.094),Vector3(0,-0.083,-0.111),0.023,trim)
		emblem(Vector3(0,-0.034,-0.132),0.039,4,trim)
	commit(kn)
	b.loft([[-0.097,0.078,0.143,-0.063],[-0.082,0.085,0.158,-0.069],[-0.063,0.087,0.155,-0.069]],dark,26)
	b.loft([[-0.068,0.086,0.155,-0.069],[-0.034,0.088,0.154,-0.067],[-0.011,0.086,0.126,-0.048],[0.015,0.072,0.101,-0.023],[0.055,0.065,0.071],[0.109,0.064,0.067]],leg if kind==3 else leather,26)
	for i in 4:
		var z=-0.177+i*0.04
		var y=-0.018+i*0.016
		b.tube([Vector3(-0.071,-0.055,z),Vector3(-0.05,y-0.008,z),Vector3(0,y,z),Vector3(0.05,y-0.008,z),Vector3(0.071,-0.055,z)],0.009,metal if kind==3 else bronze)
	commit(ft)

func props():
	if kind in [0,1,2,5]:
		b.push(Vector3(-0.028,0.029,-0.12))
		if kind==0:
			for i in 17:
				var a=(i-8)*0.071
				b.push(Vector3(0.518*sin(a),0,0.518*(1-cos(a))),Vector3(0,-a,0))
				var h=0.487-0.072*pow(abs(a)/0.58,4)
				b.block(0,0,0,0.038,h*2,0.045,b.tint(tone,b.rnd(0.77,1.03)))
				for s in [-1,1]:
					b.block(0,s*h,0,0.041,0.021,0.059,bronze)
					b.jewel(Vector3(0,s*(h-0.024),-0.024),Vector3.ONE*0.005,trim,6)
					if i in [0,16]: b.block(0,0,0,0.012,h*2,0.056,bronze)
				b.pop()
			# Chase four wings over the curvature of the shield.
			for s in [-1,1]:
				for d in [-1,1]:
					for i in 10:
						var x=s*(0.041+0.0175*i)
						var z=0.518-sqrt(0.518*0.518-x*x)
						var ex=s*(0.176+0.009*i)
						var ez=0.518-sqrt(0.518*0.518-ex*ex)
						b.leaf(Vector3(x,d*(0.026+0.017*i),z-0.029),Vector3(ex,d*(0.408-0.036*i),ez-0.04),0.016,trim)
			b.leaf(Vector3(0,-0.428,-0.03),Vector3(0,0.428,-0.03),0.022,trim)
			b.pop()
		else:
			var r=[0,0.411,0.291,0,0,0.325][kind]
			b.push(O,Vector3(PI/2,0,0))
			b.lathe(0,r,0.046,bronze,1,40)
			b.lathe(-0.024,r-0.025,0.021,tone,1,40)
			for j in 34:
				b.jewel(Vector3(sin(TAU*j/34)*(r-0.016),-0.026,cos(TAU*j/34)*(r-0.016)),Vector3.ONE*0.007,gold,6)
			b.cord(r-0.046,r-0.046,-0.033,0.004,trim,48)
			b.pop()
			emblem(Vector3(0,0,-0.044),r*0.858,kind,trim)
			b.pop()
		b.jewel(Vector3(-0.028,0.029,-0.158),Vector3(0.088,0.088,0.046),bronze,18)
		b.jewel(Vector3(-0.028,0.029,-0.18),Vector3(0.062,0.062,0.04),gold,18)
		commit(wrists[1])
	b.lathe(0,0.024,0.341,leather,1,12)
	for i in 14:
		b.cord(0.024,0.024,i*0.019-0.121,0.003,bronze,10,0,-PI,TAU,0.008)
	b.jewel(Vector3(0,-0.156,0),Vector3(0.041,0.046,0.036),gold)
	match kind:
		0,3,4:
			var h=[0.596,0,0,1.028,0.884][kind]
			var curve=0.182 if kind==4 else 0.0
			for s in [1,-1]:
				var w=0.173 if kind==3 else 0.109
				b.tube([O+Vector3(0,0.132,0),Vector3(w*s*0.61,0.128,0),Vector3(w*s,0.11,0)],[0.036,0.019,0.013],gold)
				b.jewel(Vector3(w*s,0.11,0),Vector3.ONE*0.018,bronze)
			b.blade([Vector3(0,0.14,0.046),Vector3(0,0.187,0.043),Vector3(curve*0.07,h*0.6,0.035),Vector3(curve*0.29,h*0.79,0.041),Vector3(curve*0.66,h*0.938,0.027),Vector3(curve,h,0)],0,0.013,edge)
			b.blade([Vector3(0,0.141,0.026),Vector3(0,0.184,0.027),Vector3(curve*0.07,h*0.6,0.017),Vector3(curve*0.29,h*0.79,0)],-0.012,0.005,iron)
			b.leaf(Vector3(0,0.121,-0.019),Vector3(0,0.283,-0.019),0.014,trim)
		1:
			b.lathe(0.291,0.023,0.552,leather)
			b.push(Vector3(0,0.477,0),Vector3(0,0,-PI/2))
			b.blade([Vector3(0,-0.126,0.091),Vector3(0,-0.082,0.054),Vector3(0,0.027,0.046),Vector3(0.018,0.132,0.088),Vector3(0.022,0.194,0.154),Vector3(0.012,0.23,0.077),Vector3(0,0.244,0)],0,0.035,iron)
			b.tube([Vector3(-0.131,0.192,0),Vector3(-0.076,0.227,0),Vector3(0,0.245,0),Vector3(0.084,0.232,0),Vector3(0.174,0.192,0)],0.009,edge)
			emblem(Vector3(0,0.132,-0.033),0.048,4,gold)
			b.pop()
		2:
			b.lathe(-0.093,0.021,1.835,leather)
			for y in [-0.98,-0.72,0.381,0.746]:
				b.lathe(y,0.028,0.049,gold)
			b.blade([Vector3(0,0.779,0.013),Vector3(0,0.88,0.051),Vector3(0,1.109,0)],0,0.016,edge)
			b.leaf(Vector3(0,0.791,-0.017),Vector3(0,1.022,-0.017),0.017,gold)
			for i in 16:
				b.tube([Vector3(0,0.751,0),Vector3(0.061,0.645,b.rnd(-0.03,0.03)),Vector3(b.rnd(0.071,0.147),0.545,0.023)],[0.006,0.009,0.001],tone)
		5:
			b.lathe(0.286,0.033,0.387,bronze)
			b.jewel(Vector3(0,0.469,0),Vector3.ONE*0.117,iron,18)
			for j in 3:
				for i in 8:
					var f=Vector3(sin(i*PI/4+j),j-1,-cos(i*PI/4+j)).normalized()
					var p=Vector3(0,0.469,0)
					b.tube([p+f*0.09,p+f*0.119,p+f*0.201],[0.038,0.029,0.001],trim if j==1 else edge,6)
	commit(wrists[0])

func drape():
	var h=[1.142,0.768,1.179,1.216,1.232,1.153][kind]
	for i in 37:
		var x=(i-18)/18.0
		for j in 19:
			var y=j/18.0
			var dx=x*(0.227+0.139*y)
			var dy=-y*h+0.029*y*y*sin(x*12)+0.085*y*pow(absf(x),4)
			var dz=0.075+0.113*y+0.032*sin(x*16+1.6*y)+0.011*cos(30*x-4*y)-0.073*x*x
			var c=trim if j in [16,17] or i in [1,35] else silk
			b.v(Vector3(dx,dy,dz),Vector3(-cos(16*x+y*1.6),0.19,1).normalized(),b.tint(c,0.76+0.18*sin(x*16+1.6*y)))
			if i*j>0:
				var k=i*19+j
				b.idx(k-20,k-1,k,k-19)
	mantle=commit(cape)
	var mat=mantle.material_override.duplicate()
	mat.set_shader_parameter("is_cape",true)
	mantle.material_override=mat
const LABELS=["Idle","Walk","Run","Sidestep","Leap","Dodge","Guard","Quick","Heavy","Kick","Recoil","Fall","Victory"]
const SECONDS=[3.6,1.02,0.68,1.39,1.48,1.28,1.94,1.09,1.59,1.24,1.14,2.52,2.86]

func pulse(p,a,b,c,d):
	return smoothstep(a,b,p)*(1.0-smoothstep(c,d,p))

func fall_back(t:float,ease:float):
	# Stagger, buckle at the knees, land on the back, then settle the limbs.
	var drop=smoothstep(0.13,0.84,t)
	var brace=pulse(t,0.05,0.29,0.34,0.83)
	var impact=pulse(t,0.82,0.904,0.91,1.08)
	var settle=smoothstep(0.65,1.17,t)
	var pitch=drop*1.57+0.12*brace-0.037*impact
	var level=lerpf(0.91,0.168,drop)-0.073*brace+0.035*impact
	pelvis.position=pelvis.position.lerp(Vector3(0.048*drop,level,0.17*drop),ease)
	rot(pelvis,Vector3(pitch,0.069*drop,0),ease)
	rot(chest,Vector3(0.135*brace-0.055*drop,-0.064*(1.0-drop),0.065*drop),ease)
	rot(skull,Vector3(-0.19*brace+0.16*settle,0.46*settle,-0.06*drop),ease)
	for i in 2:
		var side=1.0 if i==0 else -1.0
		var spread=0.16+0.08*i
		var reach=lerpf(-0.103*side,0.84-0.055*i,smoothstep(0.26+0.054*i,0.96+0.08*i,t))
		var y=maxf(0.03,level-0.105)
		var knee=2.0*acos(clampf(Vector2(reach,y).length()/0.872,0.06,1.0))
		var thigh=atan2(reach,y)+0.5*knee
		rot(hips[i],Vector3(thigh-pitch,-side*spread*drop,0.085*side*(1.0-drop)),ease)
		rot(knees[i],Vector3(-knee,0,0),ease)
		rot(feet[i],Vector3(1.34*settle-thigh+knee,0,0.24*side*drop),ease)
		for j in 4:
			rot(skirts[i*4+j],Vector3(0.1+maxf(thigh-pitch,0)*0.55*(1.0-j*0.22),0,0),ease)
		var open=0.29+0.59*brace+(0.52-0.16*i)*drop
		rot(shoulders[i],Vector3(0.08+0.26*brace-0.19*drop,0.01,side*open),ease)
		rot(elbows[i],Vector3(0.61-0.54*settle+0.14*i,0,0),ease)
		var arm=chest.basis*shoulders[i].basis*elbows[i].basis
		var item=Basis.from_euler(Vector3(0,0,-0.93 if i==0 else 0.26))
		if i==0 and kind==2:item=Basis.from_euler(Vector3(0,0,-0.36))
		wrists[i].quaternion=wrists[i].quaternion.slerp((arm.inverse()*item).orthonormalized().get_rotation_quaternion(),ease)
	rot(cape,Vector3(0.2*drop,0,0.04),ease)
	mantle.material_override.set_shader_parameter("gust",Vector2(0,0))

func pose(index:int,t:float,delta:float=1.0):
	var speed=[1.0,0.922,1.073,0.893,1.098,0.94][kind]*speed_scale
	var phase=fposmod(t*speed/SECONDS[index],1.0)
	var beat=phase*TAU
	var ease=1.0-exp(-delta*22)
	if index==11:
		fall_back(clampf(t*speed,0.0,1.35),ease)
		return
	pelvis.quaternion=pelvis.quaternion.slerp(Quaternion.IDENTITY,ease)
	var stride=1.0 if index in [1,2,3] else 0.0
	var run=1.0 if index==2 else 0.0
	var side=1.0 if index==3 else 0.0
	var leap=pulse(phase,0.105,0.277,0.584,0.763) if index==4 else 0.0
	var bend=(pulse(phase,0,0.111,0.122,0.255)+pulse(phase,0.651,0.746,0.752,1)) if index==4 else 0.0
	var fly=clampf((phase-0.218)/0.473,0,1)
	var height=2.14*fly*(1.0-fly) if index==4 else 0.0
	var slip=pulse(phase,0.065,0.328,0.43,0.92) if index==5 else 0.0
	var guard=pulse(phase,0.01,0.177,0.697,1) if index==6 else 0.0
	var cover=guard if SHIELD[kind] else 0.0
	var blade_guard=guard-cover
	var wind=pulse(phase,0.01,0.238,0.278,0.516) if index in [7,8] else 0.0
	var flash=pulse(phase,0.269,0.511,0.573,0.985) if index in [7,8] else 0.0
	var heavy=1.0 if index==8 else 0.0
	var kick=pulse(phase,0.06,0.344,0.606,0.871) if index==9 else 0.0
	var stretch=pulse(phase,0.308,0.457,0.522,0.686) if index==9 else 0.0
	var react=pulse(phase,0.055,0.19,0.205,0.907) if index==10 else 0.0
	var win=pulse(phase,0.093,0.316,0.695,0.966) if index==12 else 0.0
	var breath=sin(t*2.88+kind)*0.008
	var wave=sin(beat)*stride
	var bounce=(0.026+0.036*run)*cos(beat*2.0)*stride
	var sway=wave*0.046+0.248*slip-0.109*kick+side*0.165*sin(beat)
	var low=0.908+breath+bounce*0.54-0.13*bend-0.134*slip-0.06*guard-0.096*wind-0.057*flash-0.061*react-0.07*side-0.045*run
	var push=0.114*wind-0.194*flash+0.095*react
	pelvis.position=pelvis.position.lerp(Vector3(sway,low+height,push),ease)
	var lean=0.05+0.139*stride+0.211*run+0.286*bend+0.174*slip+0.155*guard+0.226*flash-0.14*wind-0.243*kick-0.412*react-0.13*win
	var twist=-0.08+0.193*wave-0.72*wind+0.888*flash-0.31*cover+0.192*blade_guard+0.23*leap+0.3*kick-0.286*react
	rot(chest,Vector3(-lean,twist,0.061*wave-0.299*slip+0.17*kick),ease)
	rot(skull,Vector3(lean*0.54+breath*1.7+0.128*win,-twist*0.67+sin(t*1.8)*0.046,-0.032*wave),ease)
	for i in 2:
		var s=1.0 if i==0 else -1.0
		var cycle=fposmod(phase+0.5*i,1.0)
		var track=cycle/0.55 if cycle<0.55 else 1.0-smoothstep(0.55,1.0,cycle)
		var lift=sin(PI*(cycle-0.55)/0.45) if cycle>=0.55 else 0.0
		var z=0.114*s*(1.0-stride)+(track-0.5)*stride*(0.548+0.327*run)*(1.0-side)
		var x=s*0.055-sway+side*(track-0.5)*0.318
		var y=0.098-low+(0.102+0.19*run)*lift*stride
		z+=s*0.173*flash-push+leap*(0.277*s+0.008)
		x+=slip*(0.343 if i==0 else 0.028)
		y+=leap*(0.244-0.105*s)
		if i==0:
			z-=0.446*kick+0.452*stretch
			y+=0.472*kick+0.43*stretch
		else:
			z-=0.08*kick
		# Two-bone leg IK. Swing the knee forward and preserve floor contact.
		var spread=atan2(x,-y)
		var reach=clampf(Vector3(x,y,z).length(),0.096,0.8718)
		var knee=acos(clampf((reach*reach-0.437*0.437-0.435*0.435)/(2*0.437*0.435),-1,1))
		var thigh=atan2(-z,sqrt(y*y+x*x))+atan2(0.435*sin(knee),0.437+0.435*cos(knee))
		var leg_basis=Basis(Vector3.BACK,spread)*Basis(Vector3.RIGHT,thigh)
		hips[i].quaternion=hips[i].quaternion.slerp(leg_basis.get_rotation_quaternion(),ease)
		rot(knees[i],Vector3(-knee,0,0),ease)
		var foot_pitch=-0.386*lift*stride-0.53*leap+0.73*stretch*(1-i)
		var ankle=(hips[i].basis*knees[i].basis).inverse()*Basis.from_euler(Vector3(foot_pitch,-s*0.117,0))
		feet[i].quaternion=feet[i].quaternion.slerp(ankle.get_rotation_quaternion(),ease)
		for j in 4:
			rot(skirts[i*4+j],Vector3((0.196+maxf(thigh,0)*0.803)*(1-j*0.24)+0.084*stride,0,0),ease)
		var arm=0.017+lean-s*cos(beat-0.13)*stride*(0.314+0.303*run)-0.25*stride
		var elbow=0.646+0.433*stride+0.136*cos(beat)*stride
		var wide=0.25+0.1*stride+0.423*leap+0.193*slip+0.17*react
		var across=0.03
		if i==0:
			arm+=-0.56*wind+1.25*flash+0.68*guard+0.37*leap-0.436*kick-0.39*react+2.146*win+1.332*wind*heavy
			elbow+=0.85*wind-0.47*flash+0.31*guard-0.304*win
			wide+=0.46*wind+0.224*win
			across+=0.587*flash+0.457*blade_guard
			wide-=0.192*blade_guard
			arm+=0.164*blade_guard-0.504*cover
			elbow-=0.18*cover
			if now_kit==2:
				elbow+=0.461-0.426*flash
		else:
			arm+=0.207+0.809*guard+0.148*wind-0.663*flash-0.245*leap+0.319*kick
			elbow+=0.148-0.204*guard
			across+=0.68*cover+0.312*blade_guard
			wide-=0.136*cover
			arm-=0.354*blade_guard
			if kind in [3,4]:
				arm-=0.349
				arm+=0.738*wind+0.838*flash
				across+=0.48*(wind+flash)
		rot(shoulders[i],Vector3(arm,s*across,s*wide),ease)
		rot(elbows[i],Vector3(elbow,0,0),ease)
		# Orient the props in character space independently of elbow flexion.
		var grip=chest.basis*shoulders[i].basis*elbows[i].basis
		var pitch=-2.27-0.146*wave+0.22*stride+1.872*wind+0.531*flash+1.848*guard+1.984*win
		if now_kit==2:
			pitch=-0.129-1.024*stride-1.28*flash-0.66*leap
		elif now_kit==4:
			pitch+=0.26
		elif now_kit==3:
			pitch+=0.21
		var aim=Basis.from_euler(Vector3(pitch,0.49*flash-0.262*wind,-0.10+0.424*flash-0.274*wind))
		if now_kit==1:
			aim=aim*Basis(Vector3.UP,0.44)
		if i==0 and blade_guard>0:
			var cross_pose=Basis.from_euler(Vector3(-0.174,0.07,1.067 if kind==3 else 0.966))
			aim=aim.slerp(cross_pose,blade_guard)
		if i==1:
			aim=Basis.from_euler(Vector3(0.066+0.103*stride,-0.29+0.283*guard-0.44*flash,0.121*wave))
		wrists[i].quaternion=wrists[i].quaternion.slerp((grip.inverse()*aim).orthonormalized().get_rotation_quaternion(),ease)
	rot(cape,Vector3(-0.114-0.096*stride-0.244*run-0.205*leap+0.009*sin(t*2.7),twist*-0.167,0.055*wave+0.117*slip),minf(ease,1.0-exp(-delta*11)))
	mantle.material_override.set_shader_parameter("gust",Vector2(t,0.14+stride*0.46+run*0.21+leap*0.5))

func rot(j:Node3D,angles:Vector3,w:float):
	j.quaternion=j.quaternion.slerp(Quaternion.from_euler(angles),w)
