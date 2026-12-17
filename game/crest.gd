extends Control
var id=0
var hp=100
var stamina=100
var gold=Color("f6ce83")
func bar(y,width,value,color):
	var style=StyleBoxFlat.new()
	style.bg_color=Color("0d111af5")
	style.border_color=Color("bb945d")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	draw_style_box(style,Rect2(68,y,width,22))
	if value>0:
		style.bg_color=color
		style.set_border_width_all(0)
		style.set_corner_radius_all(6)
		draw_style_box(style,Rect2(81,y+5,(width-18)*value/100.0,12))
	draw_string(ThemeDB.fallback_font,Vector2(82,y+16),str(int(value)),HORIZONTAL_ALIGNMENT_CENTER,width-18,13,Color.WHITE)
func lines(points,w=3.0):
	draw_polyline(PackedVector2Array(points),gold,w,true)
func v(x,y):return Vector2(x,y)
func _draw():
	bar(12,304,hp,Color("be4034"))
	bar(40,245,stamina,Color("208c79"))
	var card=StyleBoxFlat.new()
	card.bg_color=Color(preload("res://champion.gd").COLORS[id]).darkened(0.31)
	card.set_corner_radius_all(13)
	card.set_border_width_all(2)
	card.border_color=gold
	draw_style_box(card,Rect2(0,0,85,81))
	draw_set_transform(Vector2(42,40))
	match id:
		0:
			for s in [-1,1]:
				for j in 4:lines([v(3*s,7+j*3),v((24-3*j)*s,-19+j*8),v(8*s,-8+j*4)])
			lines([v(-5,-10),v(0,-16),v(6,-14),v(0,-11),v(0,23)])
		1:
			lines([v(-23,17),v(0,-23),v(23,17),v(-23,17)])
			lines([v(-19,-8),v(19,-8),v(0,24),v(-19,-8)])
		2:
			for s in [-1,1]:
				for j in 3:lines([v(0,16),v(s*(9+7*j),-21+9*j),v(9*s,12+j*4),v(0,18)],2)
			draw_circle(v(0,-2),5,gold)
		3:
			lines([v(-21,-20),v(0,-15),v(21,-20),v(18,9),v(0,25),v(-18,9),v(-21,-20)])
			lines([v(-17,-3),v(17,-3)],6)
			lines([v(0,-13),v(0,21)],6)
		4:
			for j in 2:
				var p=[]
				for i in 5:p.append(v(0,-24).rotated(j*PI/4+i*PI/2))
				lines(p)
			lines([v(0,-11),v(10,0),v(0,11),v(-10,0),v(0,-11)],2)
		5:
			for s in [-1,1]:
				lines([v(0,8),v(22*s,-13),v(19*s,10),v(6*s,5),v(15*s,18)])
				lines([v(0,7),v(6*s,-17),v(13*s,-19),v(15*s,-16),v(9*s,-15)])
			lines([v(0,-4),v(0,22)],5)
