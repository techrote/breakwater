extends Node2D
# Visual cutaway: the deck and systems sit behind the riders, armor in front.
# These plates never alter the simulation's collision or water contacts.
const Hull := preload("res://scripts/inlet/hull.gd")
const Letters := preload("res://scripts/inlet/letters.gd")
const VOID := Color("121b22")
const IRON := Color("273138")
const ZINC := Color("9ca99d")
const TUNGSTEN := Color("4b575a")
const HEAT := Color("8a5132")
const LAMP := Color("ffbd77")
const SIGNAL := Color("ca724e")
const GLASS := Color("6a9d9b")
const PAINT := [Color("516a70"), Color("6c735c"), Color("784e46"), Color("485c63")]
const BAND := [Color("8dc4bd"), Color("ccbd83"), Color("dfa46c"), Color("f2bc6f")]
var boat: Hull
var near := false
var letter := Letters.new()

func _poly(xy: Array, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(0,xy.size(),2): pts.append(Vector2(xy[i],xy[i+1]))
	draw_colored_polygon(pts,color)

func _box(x: float,y: float,w: float,h: float,c: Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func _signal(x: int, y: int, c: Color) -> void:
	_box(x-1,y-1,6,4,VOID)
	_box(x,y,4,2,Color(c,0.33))
	_box(x+1,y,2,1,c)

func _draw() -> void:
	var m := boat.craft
	var coat: Color = PAINT[m]
	var accent: Color = BAND[m]
	draw_set_transform(Vector2.ZERO,0,Vector2(boat.beam,1))
	if not near:
		# Ribbed cockpit well, impact seat webs and a slanted nav shield.
		_poly([-58,-16,-50,-16,-46,-11,28,-12,56,-16,51,-5,-56,-3],VOID)
		_box(-49,-12,87,4,IRON)
		for x in range(-45,36,6):
			_box(x,-11,2,1,TUNGSTEN)
		for x: int in [-30,20]:
			_box(x-4,-21,5,13,VOID)
			_box(x-3,-20,3,11,TUNGSTEN)
			_box(x-3,-17,2,1,accent)
			_box(x-2,-11,12,2,IRON)
		_poly([-18,-18,-6,-18,5,-10,-15,-8],IRON)
		_box(-16,-18,8,2,TUNGSTEN)
		_box(-14,-18,3,1,accent)
		_poly([-14,-28,-4,-26,6,-11,-1,-11],VOID)
		_poly([-12,-26,-5,-25,3,-14,-1,-14],GLASS.darkened(0.4))
		draw_line(Vector2(-10,-25),Vector2(-2,-16),GLASS)
		_box(-18,-17,3,1,accent)
		if m==0:
			# Low rescue cage with segmented rails, radio puck and stern lamp.
			for x: int in [-44,-13]:
				draw_line(Vector2(x,-11),Vector2(x+6,-34),VOID,3)
				draw_line(Vector2(x+1,-11),Vector2(x+7,-34),TUNGSTEN)
			draw_line(Vector2(-43,-23),Vector2(-31,-36),IRON)
			_poly([-47,-34,-41,-38,-9,-38,-4,-34,-9,-32,-44,-32],VOID)
			_box(-41,-38,30,2,ZINC)
			_box(-39,-35,27,2,coat)
			_box(-27,-40,7,1,IRON)
			_signal(-42,-34,LAMP)
			_signal(-13,-34,accent)
		if m==1:
			# Low modular skiff: a radio whip rather than an oversized roof.
			draw_line(Vector2(-49,-12),Vector2(-53,-32),VOID,2)
			_box(-54,-33,2,2,accent)
			_box(-51,-16,6,6,IRON)
		if m==3:
			# Heavy rescue barge: braced square pilothouse and twin deck lamps.
			_poly([-50,-11,-50,-31,-44,-39,-14,-39,-9,-30,-9,-11],VOID)
			_box(-45,-35,28,2,ZINC)
			_box(-42,-32,10,10,GLASS.darkened(.3))
			_box(-29,-32,10,10,GLASS.darkened(.3))
			_box(-45,-18,31,5,coat)
			_signal(-46,-38,LAMP)
			_signal(-17,-38,LAMP)
		if m==2:
			# Rugged lifeboat mast and twin scanner apertures.
			_box(-45,-33,4,21,VOID)
			_box(-44,-31,1,16,TUNGSTEN)
			_poly([-53,-35,-42,-39,-34,-36,-36,-31,-53,-31],VOID)
			_box(-49,-35,11,2,ZINC)
			_box(-50,-32,14,1,coat)
			_signal(-38,-34,SIGNAL)
			draw_line(Vector2(-43,-35),Vector2(-47,-45),IRON)
			_signal(-49,-44,LAMP)
		return

	# Armored thruster housings and the true wetted outline.
	for x: int in ([-64,-58] if m==2 or m==3 else [-62]):
		_poly([x,-14,x+8,-14,x+9,-3,x+6,10,x+3,11,x+2,0,x,-1],VOID)
		_box(x+1,-12,6,8,TUNGSTEN)
		_box(x+1,-11,7,1,ZINC)
		_box(x+2,-9,5,1,IRON)
		_box(x+2,-7,5,1,IRON)
		_box(x+2,6,6,2,VOID)
		_box(x+4,7,3,1,accent.darkened(0.3))
	_poly([-57,-12,-41,-10,6,-10,20,-11,61,-16,60,-10,48,2,31,9,18,11,-48,11,-56,7],VOID)
	_poly([-55,-10,-24,-9,9,-9,59,-14,57,-10,48,0,30,7,18,9,-47,9,-55,5],TUNGSTEN)
	_poly([-54,2,31,1,53,-6,45,1,26,8,-45,8,-54,5],IRON)
	_poly([-55,-7,8,-7,57,-12,51,-5,32,2,-47,5,-55,3],coat)
	_poly([-55,0,12,0,43,-4,34,-1,0,3,-54,3],coat.darkened(0.28))
	_poly([-54,-7,18,-8,57,-13,52,-11,24,-7,-54,-5],ZINC)
	for x in range(-47,37,10):
		var y := -4 if x<=23 else -6
		_box(x,y,1,1,VOID)
		_box(x+1,y,1,1,accent.darkened(0.27))
		_box(x+1,4 if x<22 else 1,3,1,HEAT.darkened(0.18))
	for x in [-36,-13,16]:
		_box(x,-3,1,5,IRON)
		_box(x+1,1,4,1,TUNGSTEN)
	# One strip of scuffed amber hazard chevrons across the service panel.
	for x in range(3):
		_poly([-48+5*x,-4,-45+5*x,-4,-49+5*x,0,-52+5*x,0],accent.darkened(0.13))
	_box(-33,6,50,1,accent.darkened(0.47))
	letter.stamp(self,-10,-4,["I1","S2","R3","B4"][m],accent)
	_signal(46,-15,SIGNAL)
	if m!=1:
		draw_polyline(PackedVector2Array([Vector2(38,-13),Vector2(39,-19),Vector2(58,-17),Vector2(59,-14)]),VOID,2.0)
		draw_line(Vector2(39,-19),Vector2(57,-17),ZINC)
