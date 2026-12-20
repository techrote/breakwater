extends Node2D
# A two-layer cutaway. People can be drawn inside the coaming without
# changing the collision surface. Only the lower hull has a collider.
const Hull := preload("res://scripts/inlet/hull.gd")
const INK := Color("10253e")
const MILK := Color("fff7d9")
const SHADE := Color("9dbccc")
const TEAK := Color("ce7549")
var boat: Hull
var near := false

func _poly(xy: Array, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(0,xy.size(),2): pts.append(Vector2(xy[i],xy[i+1]))
	draw_colored_polygon(pts,color)

func _box(x: float,y: float,w: float,h: float,c: Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func _draw() -> void:
	var m := boat.craft
	var coat: Color = [Color("24519e"),Color("ed9435"),Color("f54a36")][m]
	var accent: Color = [Color("15dacf"),Color("ffe270"),Color("ffb220")][m]
	draw_set_transform(Vector2.ZERO,0,Vector2(boat.beam,1))
	if not near:
		# Split windshield, deck and seat backs behind the two passengers.
		_poly([-58,-16,-50,-16,-46,-11,28,-12,56,-16,51,-5,-56,-3],INK)
		_box(-49,-12,87,4,TEAK)
		for x: int in [-30,20]:
			_box(x-4,-21,5,13,INK)
			_box(x-3,-20,4,10,MILK)
			_box(x-3,-14,3,4,coat)
			_box(x-2,-11,12,3,SHADE)
		_poly([-16,-18,-6,-18,4,-10,-13,-8],INK)
		_box(-14,-19,8,2,MILK)
		_poly([-14,-28,-4,-26,6,-11,0,-11],INK)
		_poly([-12,-27,-5,-25,3,-14,0,-14],Color("75e0e0"))
		_poly([-10,-26,-8,-26,2,-14,1,-13],MILK)
		_box(-18,-18,4,3,INK)
		if m==0:
			for x: int in [-44,-13]:
				draw_line(Vector2(x,-11),Vector2(x+6,-34),INK,2)
				draw_line(Vector2(x+1,-11),Vector2(x+7,-34),SHADE)
			draw_line(Vector2(-43,-23),Vector2(-31,-36),INK)
			_poly([-47,-34,-41,-38,-9,-38,-4,-34,-9,-33,-44,-33], INK)
			_box(-41,-38,30,2,coat)
			_box(-43,-36,36,1,accent)
			_box(-34,-39,20,1,MILK)
		if m==2:
			_box(-45,-32,3,20,INK)
			_box(-46,-31,6,9,MILK)
			_box(-47,-33,8,3,INK)
			_box(-46,-35,6,2,accent)
			draw_line(Vector2(-43,-34),Vector2(-47,-44),INK)
			_poly([-46,-41,-57,-39,-46,-36],coat)
		return
	# Outboard, rub rail, topside, chines and below-water paint.
	for x: int in ([-62,-58] if m==2 else [-62]):
		_poly([x,-14,x+8,-14,x+9,-3,x+6,10,x+3,11,x+2,0,x,-1],INK)
		_box(x+1,-12,6,9,Color("344363"))
		_box(x+1,-10,7,2,coat)
		_box(x+2,-12,4,1,SHADE)
		_box(x+1,7,6,2,INK)
	_poly([-57,-12,-41,-10,6,-10,20,-11,61,-16,60,-10,48,2,31,9,18,11,-48,11,-56,7],INK)
	_poly([-55,-10,-24,-9,9,-9,59,-14,57,-10,48,0,30,7,18,9,-47,9,-55,5],MILK)
	_poly([-54,2,31,1,53,-6,45,1,26,8,-45,8,-54,5],SHADE)
	_poly([-55,-7,8,-7,57,-12,51,-5,32,2,-47,5,-55,3],coat)
	_poly([-55,0,12,0,43,-4,34,-1,0,3,-54,3],coat.darkened(0.30))
	_poly([-54,-7,18,-8,57,-13,52,-11,24,-7,-54,-5],accent)
	for x: int in [-2,11,24]:
		_box(x,-5,7,4,INK)
		_box(x+1,-5,4,1,SHADE)
	for x in range(3):
		_poly([-48+5*x,-5,-45+5*x,-5,-49+5*x,0,-52+5*x,0],MILK)
	_box(-39,6,48,1,MILK)
	_box(47,-16,5,2,INK)
	_box(48,-17,3,2,Color("ee5742"))
	if m==2:
		_box(-22,-8,10,10,MILK)
		_box(-18,-7,2,8,coat)
		_box(-21,-4,8,2,coat)
	if m!=1:
		draw_line(Vector2(38,-13),Vector2(39,-19),INK)
		draw_line(Vector2(39,-19),Vector2(58,-17),INK)
		draw_line(Vector2(58,-17),Vector2(59,-14),INK)
		draw_line(Vector2(39,-20),Vector2(56,-18),MILK)
