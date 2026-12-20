extends Node2D

# Four authored parallax strips for the flood zone. They have no
# World occupancy. They are rasterized at setup, then sampled at integer offsets.
# The water renderer owns the horizon and everything in front of the shore.
const Sea := preload("res://scripts/inlet/swell.gd")
const HORIZON := 296
const WIDTH := 640
const PLATES := [640, 1024, 1408, 2304]
const DISTANCE := [0.0, 0.049, 0.176, 0.414]
const LIGHTS := [Vector2i(126, -74),Vector2i(629, -98),Vector2i(1843, -78)]
const FLOCK := [Vector2i(-28, -1), Vector2i(-15, -6), Vector2i(0, 0), Vector2i(-12, 5)]
enum {
	ZENITH, SKY, HAZE, LOW_SKY, SUN, HALO, LIT, CLOUD, RIM, SHADE, WISP,
	FAR, GLASS, BLUE, WALL, PEACH, TRIM, BALCONY, LIGHT,
	LEAF, TREE, SHAFT, GREEN, ROCK, PIER, CHALK, PAINT, ROOF, INK, LAMP
}
const PALETTES := [
	[
		"0c1822","19313c","39535a","78837d","a6ada0","778782","60747b","435961","344952","263b46","60767b",
		"344b51","455d60","243b44","525e60","837768","7e8b83","536c6c","d8a46c",
		"3a514b","223b39","374541","6b7b65","293a40","66605b","8d9184","986747","584d43","111e27","edba84"
	], [
		"1b1d2d","33323e","655052","988072","c6a784","9c7a63","685b63","504753","4b404e","362f3e","8b7067",
		"564b52","625557","35323e","6d6261","9b7764","9a8371","655a60","e6b280",
		"5f5151","40343a","554446","7b685c","3e393f","795e51","a19a84","a1694d","524041","201f29","e9ab72"
	], [
		"0a1220","162333","263a4a","515d63","7e8d8e","69767d","4a5d6e","2a3f52","334a5c","192937","5b7079",
		"293c47","354c57","1e2b3b","4f5d65","625552","6e7a7b","485d65","d6a671",
		"30424e","1e2f3e","354454","526370","293b47","5e574f","849397","915f4e","59494a","111924","f4bb7b"
	], [
		"111d20","1c3432","3e594b","7b8567","a6a37d","7f8862","647a61","455e50","3b5246","263d37","6e8065",
		"3c5448","476250","2c463b","596a54","857857","77876b","4f6b50","cfad67",
		"3e5941","233c31","3a4c39","70895e","324738","6d644a","9c9b77","9b6852","555047","132322","dbc385"
	], [
		"080c16","151728","27263c","454056","9ca7ae","596471","404353","323448","3c4055","23283a","605f75",
		"302f44","464957","252738","4d4b5c","736672","687581","415769","7dadab",
		"414658","273643","424451","57767a","262e3a","585261","8996a0","965c6a","524652","111924","a9d7ca"
	]
]

var _inks: Array[Color] = []
var _plates: Array[Texture2D] = []
var _paper: Image
var _top := 0
var _storm_glow: Texture2D
var _rng := RandomNumberGenerator.new()
var _theme := -1
var _route := -1
var _travel := 0.0
var _waterline := 190
var _time := 0.0

func setup(route: int) -> void:
	route = clampi(route,0,Sea.NAMES.size()-1)
	if route == _route:
		return
	_route = route
	_theme = int(Sea.THEMES[route])
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_inks.clear()
	for code: String in PALETTES[_theme]:
		_inks.append(Color(code))
	_plates.clear()
	for i in PLATES.size():
		_plates.append(ImageTexture.create_from_image(_raster(i)))
	_storm_glow = _make_glow() if _theme == 2 else null
	_paper = null
	queue_redraw()

func advance(camera_x: float, horizon_y: float, seconds: float) -> void:
	_travel = camera_x
	_waterline = roundi(horizon_y)
	_time = seconds
	queue_redraw()

func _offset(layer: int) -> int:
	var drift := sin(_time * 0.045) * 18.0 + 38.0 if layer == 1 else 0.0
	return clampi(roundi(_travel * DISTANCE[layer] + drift), 0, PLATES[layer] - WIDTH)

func _raster(layer: int) -> Image:
	# Crop empty rows above the authored silhouettes. Allow room for masts.
	_top = 0
	if layer == 1:
		_top = HORIZON - (236 if _theme == 2 else 166)
	elif layer >= 2:
		_top = HORIZON - (160 if _route>=5 else 118)
	_paper = Image.create(PLATES[layer], HORIZON + 18 - _top, false, Image.FORMAT_RGBA8)
	_paper.fill(Color.TRANSPARENT)
	_rng.seed = 16787 + layer + (97*_route if _route>=5 else 0)
	match layer:
		0: _sky()
		1: _clouds()
		2:
			if _route>=5: _sector_distance()
			elif _theme >= 3: _special_skyline()
			else: _city()
		3:
			if _route>=5: _sector_landmarks()
			elif _theme >= 3: _special_shore()
			else: _industrial_shore()
	return _paper

# The plate edges crop building overhangs and clouds. No repeat seam on course.
func _box(x: int, y: int, w: int, h: int, c: Color) -> void:
	_paper.fill_rect(Rect2i(x, y - _top, w, h), c)

func _disc(x: int, y: int, rx: int, ry: int, c: Color) -> void:
	for dy in range(-ry, ry + 1):
		var dx := roundi(rx * sqrt(maxf(0.0, 1.0 - float(dy * dy) / (ry * ry))))
		_box(x - dx, y + dy, dx * 2 + 1, 1, c)

func _stroke(x: int, y: int, dx: int, dy: int, c: Color) -> void:
	var length := maxi(1, maxi(absi(dx), absi(dy)))
	for j in length + 1:
		var t := j / float(length)
		_box(x + roundi(t * dx), y + roundi(t * dy), 1, 1, c)

func _sky() -> void:
	for y in range(0, HORIZON + 18):
		var at := clampf((y - HORIZON + 204.0) / 68.0, 0.0, 3.0)
		var i := mini(floori(at), 2)
		_box(0, y, WIDTH, 1, _inks[i].lerp(_inks[i + 1], snappedf(at - i, 0.05)))
	if _theme == 4:
		for i in 72:
			var x := _rng.randi_range(4, WIDTH - 6)
			var y := _rng.randi_range(49, 235)
			var c := _paper.get_pixel(x, y).lerp(_inks[CHALK], 0.35 + 0.48 * float(i % 7 == 0))
			_box(x, y, 1 + int(i % 11 == 0), 1, c)
		_disc(487, 179, 18, 18, _inks[SUN])
		for crater: Vector3i in [Vector3i(482,175,4), Vector3i(496,182,3), Vector3i(493,169,2), Vector3i(477,186,3)]:
			_disc(crater.x, crater.y, crater.z, maxi(1, crater.z - 1), _inks[HALO])
		return
	var sx := 483
	var sy := HORIZON - int([100, 62, 39, 95][_theme])
	# Broad, flat bands of backlight, with a sharply stepped disc.
	for radius: int in [79, 59, 42, 32, 26]:
		for dy in range(-radius, mini(radius + 1, HORIZON + 18 - sy)):
			var dx := roundi(sqrt(float(radius * radius - dy * dy)))
			var tint := _paper.get_pixel(sx, sy + dy).lerp(_inks[HALO], 0.08 if _theme == 2 else 0.17)
			_box(sx - dx, sy + dy, 2 * dx + 1, 1, tint)
	var size := int([21, 26, 14, 17][_theme])
	_disc(sx, sy, size, size, _inks[SUN])
	for i in 4:
		_box(sx - 28 - i * 3, sy + 9 + 4 * i, 30 + i * 11, 1 + (i >> 1), _inks[HALO])
	for i in 34:
		var x := _rng.randi_range(0, WIDTH - 10)
		var y := _rng.randi_range(HORIZON - 133, HORIZON - 12)
		var c := _paper.get_pixel(x, y).lerp(_inks[WISP], 0.47)
		_box(x, y, _rng.randi_range(12, 75), 1, c)

func _clouds() -> void:
	if _theme == 4:
		for i in 35:
			var x := _rng.randi_range(0, 1008)
			var y := HORIZON - _rng.randi_range(9, 88)
			var w := _rng.randi_range(15, 89)
			_box(x, y, w, 1 + i % 3, Color(_inks[SHADE].lerp(_inks[RIM], i % 5 * 0.14), 0.58))
			_box(x + 11, y + 3, w >> 1, 1, Color(_inks[WISP], 0.26))
		return
	# Broad stratus streaks behind the cumulus, more overcast on the storm run.
	for i in 26:
		var x := _rng.randi_range(0, 970)
		var y := HORIZON - _rng.randi_range(20, 138)
		var w := _rng.randi_range(7, 56)
		_box(x, y, w, 1, _inks[WISP])
		_box(x + 9, y - 1, w >> 1, 1, _inks[WISP])
	for bank: Vector3i in [
		Vector3i(52, 91, 37), Vector3i(253, 77, 13), Vector3i(406, 48, 21),
		Vector3i(739, 85, 36), Vector3i(953, 95, 24), Vector3i(260, 32, 20),
		Vector3i(573, 24, 11), Vector3i(881, 31, 25)
	]:
		_puff(bank.x, HORIZON - bank.y, bank.z)
	if _theme == 2:
		for x in range(40, 1020, 260):
			_puff(x, HORIZON - _rng.randi_range(92, 117), 57)

func _puff(x: int, y: int, radius: int) -> void:
	# Build an asymmetric anvil on a flat base. Draw the undercut shadow last.
	var puffs: Array[Vector2i] = []
	var peak := _rng.randf_range(-2.4, 1.8)
	for i in range(-7, 7):
		var r := roundi(radius * _rng.randf_range(0.33, 0.88) * (1.0 - absf(i - peak) * 0.09))
		if i == roundi(peak): r = radius
		var px := x + roundi(radius * i * 0.47)
		puffs.append(Vector2i(px, maxi(2, r)))
	for pass_id in 4:
		var c := _inks[LIT + pass_id]
		for p in puffs:
			var radius_x := maxi(2, p.y + (p.y >> 2) - pass_id)
			var radius_y := maxi(1, roundi(p.y * float([0.90, 0.86, 0.54, 0.28][pass_id])))
			var px := p.x + signi(x - 530) * pass_id * 2
			_disc(px, y - radius_y + pass_id - 1, radius_x, radius_y, c)
		_box(x - 3 * radius, y + pass_id - 2, radius * 6, 2, c)
	# A second tier of small sun-facing lobes breaks up the flat underside.
	for i in 10:
		var px := x + _rng.randi_range(-2 * radius, 2 * radius)
		var r := maxi(2, roundi(radius * _rng.randf_range(0.1, 0.47)))
		_disc(px, y - r + 1, r + 3, r, _inks[RIM])
		_disc(px - 1, y - r + 3, r + 3, r, _inks[SHADE])
	for i in 13:
		var px := x + _rng.randi_range(-4 * radius, 3 * radius)
		_box(px, y + _rng.randi_range(2, 6), _rng.randi_range(5, radius * 2), 1, _inks[RIM])

func _city() -> void:
	# Background skyline through sea haze. Vary the blocks, not the course.
	for centre: int in [36, 254, 322, 584, 711, 980, 1178, 1321]:
		for j in 18:
			var off := _rng.randi_range(-99, 99)
			var h := 7 + roundi(_rng.randf_range(0.10, 0.57) * (100 - absi(off)))
			var x := centre + off
			var y := HORIZON - h
			var w := _rng.randi_range(6, 14)
			_box(x, y, w, h, _inks[FAR])
			_box(x + 1, y - 3, w - 4, 3, _inks[FAR])
			_box(x + w - 3, y, 3, h, _inks[GLASS].lerp(_inks[FAR], 0.6))
			if j % 3 == 0:
				_box(x + 3, y - 9, 1, 8, _inks[FAR])
	for tower: Vector3i in [
		Vector3i(16, 32, 53), Vector3i(57, 26, 81), Vector3i(88, 25, 73),
		Vector3i(110, 23, 46), Vector3i(165, 33, 23), Vector3i(256, 28, 39),
		Vector3i(289, 25, 59), Vector3i(315, 37, 35), Vector3i(354, 24, 27),
		Vector3i(564, 24, 21), Vector3i(592, 18, 35), Vector3i(696, 25, 45),
		Vector3i(723, 27, 74), Vector3i(755, 21, 89), Vector3i(778, 29, 62),
		Vector3i(810, 38, 23), Vector3i(1124, 25, 30), Vector3i(1154, 36, 49),
		Vector3i(1188, 34, 27), Vector3i(1242, 24, 60), Vector3i(1268, 26, 42)
	]:
		_tower(tower.x, tower.y, tower.z)
	for x in range(0, PLATES[2], 5):
		var h := _rng.randi_range(1, 7)
		_box(x, HORIZON - h, 9, h, _inks[BLUE])
		if _theme != 0:
			_box(x + 2, HORIZON - h + 1, 2, 1, _inks[LIGHT])

	for pos: int in [397,438,480,909,951,1078,1350]:
		_wind_plant(pos,HORIZON-34-pos%13)

func _tower(x: int, w: int, h: int) -> void:
	var y := HORIZON - h
	var tint := _inks[WALL] if x % 3 else _inks[PEACH]
	var deco := x in [57, 289, 755, 1154]
	var glazed := x in [88, 315, 696, 723, 1242]
	var side := w >> 2
	var glass := _inks[GLASS].lerp(_inks[BLUE], _rng.randf_range(0.0, 0.72))
	_box(x, y, w, h, glass)
	_box(x, y, side, h, _inks[BLUE])
	_box(x + side, y, 2, h, tint)
	_box(x + w - 3, y, 3, h, tint)
	_box(x - 1, y - 2, w + 2, 2, _inks[TRIM])
	_box(x, y - 2, side, 1, _inks[BALCONY])
	_box(x + (w >> 1), y - 6, w >> 2, 4, tint)
	_box(x + side, y - 5, 4, 3, _inks[BLUE])
	if glazed:
		# Slanted glints on tinted glass.
		for i in range(0, h - 1):
			var stripe := (i + 3) % w
			var glint := _inks[GLASS] if _theme == 0 else _inks[BALCONY]
			if stripe < w - side - 4:
				_box(x + side + 2 + stripe, y + i, 2, 1, glint)
		for j in range(x + side + 5, x + w - 3, 5):
			_box(j, y, 1, h, _inks[BALCONY])
		_box(x + w - 4, y - 8, 1, h, _inks[TRIM])
	for floor_y in range(y + 2, HORIZON - 4, 5):
		if not glazed:
			_box(x - 1, floor_y + 2, side + 1, 1, _inks[BALCONY])
			_box(x + side, floor_y + 2, w - side + 1, 1, tint)
		for wx in range(x + side + 3, x + w - 3, 4):
			var lit := _rng.randf() < 0.23 and _theme != 0
			if lit or not glazed:
				_box(wx, floor_y, 2, 2, _inks[LIGHT] if lit else _inks[BLUE])
	if deco:
		# Stepped hotel crown and vertical trim.
		_box(x + 3, y - 6, w - 6, 5, tint)
		_box(x + 6, y - 10, w - 12, 5, tint)
		_box(x + 5, y - 8, w - 10, 1, _inks[TRIM])
		_box(x + 3, y - 5, w - 6, 1, _inks[TRIM])
		var spine := x + (w >> 1)
		_box(spine - 2, y - 12, 6, h, tint)
		_box(spine, y - 15, 2, h, _inks[TRIM])
		_box(spine, y - 21, 1, 7, _inks[BLUE])
		_box(spine, y - 21, 1, 1, _inks[LAMP])
	elif not glazed:
		_box(x + side, y - 4, w - side, 1, _inks[TRIM])

# Landmarks are scenery only. Keep warning colours for the runtime hazards.
func _special_skyline() -> void:
	for x in range(0, PLATES[2], 2):
		var peak := maxf(0.0, sin(x * 0.014 + 0.5))
		var h := 5 + roundi(22 * peak + 6 * sin(x * 0.029) + 3 * sin(x * 0.12))
		_box(x, HORIZON - h, 2, h + 1, _inks[FAR])
		_box(x, HORIZON - maxi(2, h / 3), 2, maxi(2, h / 3) + 1, _inks[BLUE])
	if _theme == 4:
		for x: int in [128, 343, 613, 890, 1150, 1296]:
			var y := HORIZON - (37 + x % 18)
			_box(x - 11, y + 5, 24, HORIZON - y - 5, _inks[BLUE])
			_box(x - 12, y + 4, 26, 2, _inks[BALCONY])
			_stroke(x, y + 4, 0, -13, _inks[FAR])
			_box(x, y - 10, 2, 2, _inks[PEACH])
			for dx in [-7, -1, 5]:
				_box(x + dx, y + 12, 3, 2, _inks[LIGHT].lerp(_inks[BLUE], 0.55))

func _special_shore() -> void:
	if _theme == 3:
		for island: Vector2i in [Vector2i(18,211),Vector2i(304,165),Vector2i(617,213),
				Vector2i(930,258),Vector2i(1280,177),Vector2i(1488,267),Vector2i(1870,212)]:
			_jetty(island.x, island.y, 10)
			for dx in range(12, island.y - 9, 13):
				_mangrove(island.x + dx, _rng.randi_range(17, 51))
			_box(island.x + 12, HORIZON - 4, island.y - 24, 2, _inks[SHAFT])
		_hut(82, 42)
		_lighthouse(667, 68, true)
		_hut(990, 37)
		_lighthouse(1489, 75, false)
		for x: int in [156, 523, 713, 1140, 1596, 1764]:
			# Pairs of orange feet and pale beaks make the rookeries legible.
			for j in 4:
				var bx := x + j * 11 + _rng.randi_range(-2, 2)
				var y := HORIZON - _rng.randi_range(13, 20)
				_stroke(bx, y + 2, 1, 6, _inks[PIER])
				_stroke(bx + 2, y + 2, 0, 6, _inks[PIER])
				_disc(bx, y, 5, 3, _inks[CHALK])
				_box(bx + 3, y - 5, 3, 6, _inks[CHALK])
				_box(bx + 6, y - 4, 3, 1, _inks[LIGHT])
	else:
		for base: Vector3i in [Vector3i(2, 245, 44), Vector3i(395, 192, 53), Vector3i(731, 305, 39),
				Vector3i(1134, 216, 59), Vector3i(1518, 284, 64), Vector3i(1915, 295, 42)]:
			_jetty(base.x, base.y, 8)
			_hangar(base.x + 6, base.y - 12, base.z)
		for antenna: Vector2i in [Vector2i(180, 98), Vector2i(520, 104), Vector2i(931, 91), Vector2i(1311, 105), Vector2i(1735, 95), Vector2i(2105, 97)]:
			_dish(antenna.x, HORIZON - antenna.y)

func _mangrove(x: int, height: int) -> void:
	var y := HORIZON - height
	var bend := _rng.randi_range(-9, 9)
	var base := HORIZON - 7
	for direction: int in [-1, 1]:
		for j in 3:
			_stroke(x, base - 9, direction * (5 + j * 4), 11 - j, _inks[SHAFT])
		_stroke(x, base, direction * (5 + height / 4), 4, _inks[INK])
	_stroke(x, base, bend, -(base - y), _inks[SHAFT])
	for i in 6:
		var spread := _rng.randi_range(-15, 15)
		var ry := _rng.randi_range(3, 7)
		var cy := y + _rng.randi_range(-4, 6)
		var cx := x + bend + spread
		_disc(cx, cy, 5 + ry, ry, _inks[TREE])
		_disc(cx + 2, cy - 2, 4 + ry, maxi(2, ry / 2), _inks[LEAF])
		_box(cx, cy - ry, 3, 1, _inks[GREEN])

func _hangar(x: int, width: int, height: int) -> void:
	var floor_y := HORIZON - 7
	var y := floor_y - height
	for u in width:
		var crown := roundi(9 * sin(float(u) / width * PI))
		var shadow := _inks[WALL].lerp(_inks[BLUE], lerpf(0.15, 0.55, float(u) / width))
		_box(x + u, y - crown, 1, height + crown, shadow)
		_box(x + u, y - crown, 1, 2, _inks[PIER])
		if u % 11 == 0: _box(x + u, y - crown + 2, 1, height + crown - 2, _inks[ROCK])
	_box(x, y + 6, width, 1, _inks[BALCONY])
	_box(x, floor_y - 3, width, 3, _inks[INK])
	var door := x + width / 2
	var span := width / 5
	_box(door - span, floor_y - height / 2, span * 2, height / 2, _inks[INK])
	_box(door - span, floor_y - height / 2, span * 2, 2, _inks[GLASS])
	for dx in range(-span + 5, span - 2, 7):
		_box(door + dx, floor_y - 7, 4, 2, _inks[LIGHT].lerp(_inks[INK], 0.45))
	for dx: int in [7, width - 8]:
		_box(x + dx, floor_y - 22, 2, 2, _inks[PAINT])

func _dish(x: int, y: int) -> void:
	_stroke(x - 4, HORIZON - 5, 4, y - HORIZON + 5, _inks[INK])
	_stroke(x + 5, HORIZON - 5, -5, y - HORIZON + 5, _inks[ROCK])
	for k in range(-25, 25):
		var h := roundi(float(k * k) / 63.0 + float(k) * 0.45)
		_box(x + k, y - h, 1, 3, _inks[TRIM] if k % 5 == 0 else _inks[GLASS])
	_stroke(x, y, 9, -17, _inks[GLASS])
	_box(x + 7, y - 19, 4, 3, _inks[LIGHT].lerp(_inks[GLASS], 0.35))

func _industrial_shore() -> void:
	# A working flood barrier: pilot piers, derelict gantries, beacon towers
	# and wind plants. Distinct equipment on one continuous parallax plate.
	for pad: Vector3i in [Vector3i(-8,225,0),Vector3i(293,92,1),Vector3i(552,222,0),
			Vector3i(964,218,1),Vector3i(1290,165,2),Vector3i(1659,228,0),Vector3i(2004,234,2)]:
		_jetty(pad.x,pad.y,7+2*pad.z)
		var x := pad.x+20
		_box(x,HORIZON-12,pad.y-41,7,_inks[INK])
		_box(x,HORIZON-14,pad.y-41,2,_inks[BALCONY])
		for rail in range(x+3,x+pad.y-44,9):
			_box(rail,HORIZON-17,1,5,_inks[GLASS])
			_box(rail,HORIZON-18,9,1,_inks[GLASS])
		match pad.z:
			0:
				_gantry(x+24,48,62)
				_gantry(x+101,59,72)
				_service_block(x+152,35,26)
			1:
				_service_block(x,32,25)
				_tank(x+38,20,34)
				_tank(x+62,29,39)
			2:
				_service_block(x+20,50,29)
				_gantry(x+74,55,53)
	_signal_mast(126,75)
	_signal_mast(629,99)
	_signal_mast(1843,79)
	_causeway(1188,264)

func _sector_landmarks() -> void:
	# Three authored sightlines per expansion course: arrival, midpoint, exit.
	# Keep meaningful gaps around the landmarks so the silhouettes read at speed.
	var u := int(Sea.LENGTHS[_route]*DISTANCE[3])
	var sites := [218, 250 + u/2, 260 + u]
	for i in sites.size():
		var x: int = sites[i]
		match _route:
			5: # Scatter islands, flood archive and weather station.
				if i==1: _intake(x,110,63)
				else: _breakoff(x,134,27+i*4)
			6: # Red-brown cut rock and old conveyor frames.
				_breakoff(x,180,59+i*8)
				_conveyor(x-38,124,80-i*12)
			7: # Dead cranes overlap the low funnel of grounded ferries.
				_ferry(x-75,118+i*13)
				_boom(x+37,90,44)
			8: # Bare repeater pylons and canted radio arrays.
				_array(x,119,75+i*8)
				if i==1: _array(x+102,69,56)
			9: # Salt plant sheds stand over colonies of flood-work birds.
				_trestle(x-59,110,38)
				_silos(x+15,i+2,49)
			10: # Cascaded flood gates; the water passage is scenery-only.
				_intake(x-82,154,82-i*9)
				_signal_mast(x+77,88)
			11: # A drowned string of caissons, cranes and the forebody of a wreck.
				_breakoff(x,180,26)
				_boom(x+19,88,55)
				if i==1: _ferry(x-102,130,true)
			12: # Connected round cisterns on a low saltworks bridge.
				_trestle(x-104,184,26)
				_silos(x-65,4,40+i*10)
			13: # Power coils and narrow substations against an empty basin.
				for j in 3: _reactor(x-58+j*38,58+int(j==1)*25+i*4)
				_trestle(x-64,127,20)
			14: # High shoreline, torn quarry faces, tiny warning platforms.
				_breakoff(x,163,109-i*8)
				_trestle(x-60,125,22)
			15: # Acid stacks, pipework and thin discharge grilles.
				_silos(x-70,5,57+i*7)
				_conveyor(x-93,138,34)
			16: # Near-empty horizon punctuated by radio interference fences.
				_array(x-82,165,77)
				_trestle(x-82,165,20)
			17: # Lighthouse relay leads into a stepped sea wall and an open horizon.
				if i==1:
					_relay(x,126)
					_breakoff(x,170,22)
				elif i==0:
					_intake(x-79,151,76)
					_relay(x+90,99)
				else: _relay(x-30,120)

func _sector_distance() -> void:
	var u := int(Sea.LENGTHS[_route]*DISTANCE[2])
	for band in 2:
		var c := _inks[HAZE].lerp(_inks[FAR],0.54+band*0.25)
		for x in range(0,PLATES[2],2):
			var phase := x*0.010+_route*0.79+band*2.9
			var ridge := maxf(0.0,sin(phase)*0.65+sin(phase*2.63+1.0)*0.29)
			var h := roundi((10 + (_route%5)*4 + int(_route==14)*45)*ridge)+5+band*2
			_box(x,HORIZON-h,2,h+3,c)
	for k in 18:
		var x := _rng.randi_range(5,u+600)
		var h := _rng.randi_range(5,28)
		var c := _inks[FAR].lerp(_inks[BLUE],0.40)
		_box(x,HORIZON-h,_rng.randi_range(4,18),h,c)
		_box(x+2,HORIZON-h-7,1,7,c)
		if k%4==0: _box(x+2,HORIZON-h-7,2,1,_inks[LIGHT].lerp(c,0.60))

func _trestle(x: int,w: int,height: int) -> void:
	var top := HORIZON-height
	for i in range(0,w,19):
		_box(x+i,top+4,3,height,_inks[INK])
		_stroke(x+i,top+8,13,12,_inks[ROCK])
		_stroke(x+i,top+18,13,-13,_inks[TRIM])
	_box(x-3,top,w+6,5,_inks[INK])
	_box(x-3,top,w+6,1,_inks[BALCONY])
	for j in range(0,w,8):
		_box(x+j,top-5,1,5,_inks[ROCK])
	_box(x,top-6,w,1,_inks[ROCK])

func _breakoff(x: int,w: int,height: int) -> void:
	var start := x-w/2
	for dx in range(0,w,2):
		var f := float(dx)/w
		var arc := pow(maxf(0.0,sin(f*PI)),0.60)
		var h := maxi(2,roundi(height*arc*clampf(0.51+0.31*sin(dx*0.041)+0.32*cos(dx*0.091),0.21,1.0)))
		var y := HORIZON-h-5
		_box(start+dx,y,2,h+7,_inks[ROCK])
		_box(start+dx,y,2,2,_inks[PIER])
		_box(start+dx,y+7+(dx%6),2,1,_inks[SHAFT])
		_box(start+dx,y+10+(dx%10),1,h/3,_inks[INK])
	_jetty(start,w,8)

func _conveyor(x: int,w: int,height: int) -> void:
	var top := HORIZON-height
	for i in [12,w/2,w-15]:
		var y := top+roundi(i*0.26)
		_box(x+i,y,4,HORIZON-y,_inks[ROCK])
		_stroke(x+i,y+7,-12,HORIZON-y-7,_inks[INK])
		_stroke(x+i,y+7,13,HORIZON-y-7,_inks[INK])
	for i in range(0,w):
		var y := top+roundi(i*0.26)
		_box(x+i,y,1,9,_inks[WALL])
		if i%7==0: _stroke(x+i,y+7,7,-6,_inks[ROCK])
		_box(x+i,y,1,1,_inks[TRIM])
		_box(x+i,y+9,1,1,_inks[INK])
	_box(x+w-13,top+w/4-7,15,15,_inks[INK])

func _intake(x: int,w: int,h: int) -> void:
	var end := HORIZON-4
	var top := end-h
	for i in 4:
		var left := x+i*w/4
		var span := w/4-3
		_box(left,top+6*(i%2),span,h,_inks[WALL])
		_box(left,top+6*(i%2),span,2,_inks[TRIM])
		_box(left+4,top+14,span-8,h-18,_inks[INK])
		for j in range(top+16,end-5,5):
			_box(left+5,j,span-10,1,_inks[GLASS])
		_box(left+17,top+5,4,1,_inks[LAMP])
	_box(x-5,top+11,w+7,3,_inks[ROCK])
	_trestle(x-8,w+14,16)

func _ferry(x: int,w: int,broken := false) -> void:
	var top := HORIZON-(24 if broken else 33)
	for i in range(5,w):
		var shift := roundi(i*0.19) if broken else maxi(0,i-w+10)/2
		_box(x+i,top+shift,1,18,_inks[INK])
		_box(x+i,top+shift+2,1,5,_inks[PAINT])
		_box(x+i,top+shift+4,1,1,_inks[PIER])
	_box(x+22,top-13,w/3,14,_inks[WALL])
	_box(x+22,top-13,w/3,2,_inks[TRIM])
	_box(x+37,top-24,8,11,_inks[ROCK])
	_box(x+39,top-24,3,1,_inks[PAINT])
	for j in range(3,w/3-4,7):
		_box(x+24+j,top-9,4,2,_inks[LIGHT].lerp(_inks[GLASS],0.55))

func _boom(x: int, height: int,reach: int) -> void:
	var top := HORIZON-height
	_stroke(x,HORIZON,-5,-height,_inks[INK])
	_stroke(x+4,HORIZON,-5,-height,_inks[ROCK])
	_stroke(x-5,top,reach,-12,_inks[TRIM])
	_stroke(x-5,top+7,reach,-17,_inks[INK])
	_stroke(x+reach-5,top-12,0,height/2,_inks[GLASS])
	_box(x+reach-9,top+height/2-14,7,3,_inks[PAINT])

func _array(x: int,w: int,h: int) -> void:
	var top := HORIZON-h
	_stroke(x+3,HORIZON,16,-h,_inks[INK])
	_stroke(x+w-5,HORIZON,-12,-h,_inks[INK])
	_stroke(x+15,top+7,w-31,-7,_inks[TRIM])
	_stroke(x+10,top+25,w-26,-7,_inks[GLASS])
	for i in range(20,w-21,7):
		_stroke(x+i,top+4,-5,20,_inks[ROCK])
		_box(x+i-1,top+12,3,1,_inks[GLASS])
	_box(x+w-16,top-1,4,2,_inks[LAMP])
	_dish(x+w/2,top+26)

func _silos(x: int,n: int,h: int) -> void:
	for i in n:
		var ht := h + (i*11)%23
		_tank(x+i*22,17,ht)
		var y := HORIZON-ht-15
		_box(x+i*22+7,y-12,4,13,_inks[ROCK])
		_box(x+i*22+6,y-12,6,2,_inks[TRIM])
		_box(x+i*22+7,HORIZON-21,18,2,_inks[BALCONY])
		_stroke(x+i*22+9,y-13,-7,-11,_inks[HAZE].lerp(_inks[WISP],0.38))

func _reactor(x: int,h: int) -> void:
	var top := HORIZON-h
	_box(x,top,14,h,_inks[ROCK])
	_box(x+3,top-5,7,7,_inks[GLASS])
	for i in 7:
		_box(x-i/2,top+6+i*6,14+i,3,_inks[INK])
		_box(x+4,top+7+i*6,6,1,_inks[GLASS].lerp(_inks[LAMP],0.49))
	_box(x-7,HORIZON-15,31,15,_inks[WALL])

func _relay(x: int,h: int) -> void:
	var top := HORIZON-h
	for j in h:
		var spread := 9+j/14
		_box(x-spread,top+j,2*spread,1,_inks[INK])
		_box(x-spread+1,top+j,4,1,_inks[WALL])
		if j%10==0: _box(x-spread+7,top+j,3,1,_inks[GLASS])
	_box(x-12,top-5,25,6,_inks[WALL])
	_box(x-8,top-4,13,2,_inks[LAMP])
	_box(x-5,top-17,3,12,_inks[ROCK])
	_box(x-5,top-17,3,2,_inks[PAINT])
	_stroke(x-4,top-14,14,5,_inks[GLASS])


func _gantry(x: int,h: int,w: int) -> void:
	var y := HORIZON-h
	var floor_y := HORIZON-16
	for anchor: int in [x,x+w]:
		_box(anchor,y,5,floor_y-y,_inks[INK])
		_box(anchor+1,y+2,1,floor_y-y-2,_inks[GLASS])
		_box(anchor-3,floor_y-2,11,3,_inks[PIER])
	_box(x-17,y,w+29,6,_inks[INK])
	_box(x-15,y+1,w+24,1,_inks[BALCONY])
	for k in range(-11,w+5,7):
		_stroke(x+k,y+5,5,-4,_inks[ROCK])
	_stroke(x+8,y+7,21,floor_y-y-9,_inks[BALCONY])
	_stroke(x+w-8,y+7,-21,floor_y-y-9,_inks[BALCONY])
	var hook := x+w-13
	_box(hook,y+6,1,18,_inks[GLASS])
	_box(hook-2,y+22,5,3,_inks[PEACH])
	_box(x+w+7,y+1,2,1,_inks[LAMP])

func _service_block(x: int,w: int,h: int) -> void:
	var y := HORIZON-12-h
	_box(x,y,w,h,_inks[WALL])
	_box(x,y,w,2,_inks[TRIM])
	_box(x+w-6,y+2,6,h-2,_inks[INK])
	for seam in range(x+3,x+w-7,6):
		_box(seam,y+3,1,h-3,_inks[GLASS])
		if seam%3==1: _box(seam+1,y+5,3,1,_inks[LIGHT])
	_box(x+7,y+h-9,w-19,9,_inks[INK])
	_box(x+9,y+h-9,w-22,1,_inks[PIER])
	_box(x+4,y-5,w/2,5,_inks[BLUE])
	_stroke(x+w-10,y,4,-12,_inks[GLASS])

func _tank(x: int,w: int,h: int) -> void:
	var y := HORIZON-13-h
	_disc(x+w/2,y+3,w/2,5,_inks[TRIM])
	_box(x,y+3,w,h-3,_inks[WALL])
	_box(x+w-5,y+5,5,h-5,_inks[INK])
	_box(x+1,y+3,w-2,1,_inks[PEACH])
	for ring in [h/3,2*h/3]:
		_box(x,y+ring,w,1,_inks[GLASS])
	for j in range(y+3,y+h-2,3):
		_box(x+3,j,3,1,_inks[ROCK])

func _signal_mast(x: int,h: int) -> void:
	var y := HORIZON-h
	_stroke(x-11,HORIZON-8,8,9-h,_inks[INK])
	_stroke(x+11,HORIZON-8,-8,9-h,_inks[INK])
	for j in range(7,h-12,7):
		var reach := 3+8*j/h
		_stroke(x-reach,y+j,reach*2,0,_inks[GLASS])
		_stroke(x-reach,y+j,reach*2,5,_inks[ROCK])
	_box(x-7,y-2,14,7,_inks[INK])
	_box(x-5,y,10,2,_inks[LAMP])
	_box(x-1,y-10,2,8,_inks[BALCONY])
	_box(x,y-11,2,1,_inks[PAINT])

func _wind_plant(x: int,y: int) -> void:
	_box(x-1,y,2,HORIZON-y,_inks[GLASS])
	_box(x-2,y-2,5,4,_inks[FAR])
	for i in 3:
		var angle := float(i)*TAU/3.0 + float(x%41)*0.05
		_stroke(x,y,roundi(cos(angle)*13),roundi(sin(angle)*13),_inks[GLASS])


func _jetty(x: int, width: int, height: int) -> void:
	for offset in range(0, width, 3):
		var raised := mini(height, mini(offset, width - offset) >> 3)
		var h := raised + _rng.randi_range(0, 4)
		var y := HORIZON - h
		var c := _inks[ROCK] if _rng.randf() > 0.3 else _inks[INK]
		_box(x + offset, y, 5, h + 2, c)
		_box(x + offset + 1, y - 1, 4, 1, _inks[PIER])
		_box(x + offset + 3, y + 2, 4, 2, _inks[INK])
	_box(x + 5, HORIZON, width - 10, 2, _inks[INK])

func _hut(x: int, w: int) -> void:
	var y := HORIZON - 19
	_box(x, y, w, 11, _inks[CHALK])
	_box(x, y, w >> 2, 11, _inks[PIER])
	_box(x + 3, y + 2, 5, 4, _inks[INK])
	_box(x + (w >> 1), y + 2, 5, 9, _inks[ROCK])
	for off in range(w - 13, w - 3, 4):
		_box(x + off, y + 2, 3, 4, _inks[LIGHT] if _theme != 0 else _inks[BLUE])
	for k in 6:
		_box(x - 2 + k, y - k, w + 4 - 2 * k, 1, _inks[PAINT])
		_box(x - 2 + k, y - k, (w >> 2) - k, 1, _inks[ROOF])
	_box(x - 2, y, w + 4, 1, _inks[ROOF])
	_box(x + 4, y - 5, w - 8, 1, _inks[TRIM])

func _lighthouse(x: int, height: int, red: bool) -> void:
	var top := HORIZON - height
	for k in height - 9:
		var w := 5 + (k >> 4)
		var stripe := (k + 5) % 28 < 13
		var lit := _inks[CHALK]
		var shade := _inks[BALCONY]
		if stripe:
			lit = _inks[PAINT if red else BLUE]
			shade = _inks[ROOF if red else ROCK]
		_box(x - w - 1, top + k, w * 2 + 2, 1, shade)
		_box(x - 1, top + k, w + 2, 1, lit)
	for k in range(11, height - 15, 18):
		_box(x + 1, top + k, 2, 4, _inks[INK])
		_box(x + 2, top + k + 1, 1, 2, _inks[LIGHT])
	_box(x - 2, HORIZON - 17, 5, 9, _inks[INK])
	_box(x - 10, top, 21, 2, _inks[INK])
	_box(x - 7, top + 2, 15, 2, _inks[ROOF])
	for dx in range(-10, 11, 4):
		_box(x + dx, top - 5, 1, 5, _inks[INK])
	_box(x - 10, top - 5, 21, 1, _inks[INK])
	_box(x - 5, top - 12, 11, 12, _inks[INK])
	_box(x - 3, top - 10, 7, 7, _inks[LIGHT])
	_disc(x, top - 7, 2, 2, _inks[LAMP])
	_box(x - 7, top - 13, 15, 2, _inks[INK])
	for k in 5:
		_box(x - 6 + k, top - 14 - k, 13 - k * 2, 1, _inks[ROOF])
		_box(x + 1, top - 14 - k, 6 - k, 1, _inks[PAINT])
	_box(x, top - 24, 1, 6, _inks[INK])
	_box(x, top - 24, 4, 2, _inks[PAINT])

func _causeway(x: int, length: int) -> void:
	for offset in length:
		var ramp := roundi(22 * sin(PI * offset / length))
		var y := HORIZON - ramp
		_box(x + offset, y - 2, 1, 4, _inks[ROCK])
		_box(x + offset, y - 2, 1, 1, _inks[BALCONY])
		if offset % 28 == 0:
			_box(x + offset - 1, y, 4, ramp + 1, _inks[ROCK])
			_box(x + offset, y - 9, 1, 7, _inks[ROCK])
			_box(x + offset - 2, y - 10, 3, 1, _inks[LIGHT])
		if offset % 51 == 3:
			_box(x + offset, y - 4, 6, 2, _inks[PAINT])
			_box(x + offset + 1, y - 5, 3, 1, _inks[BLUE])

func _make_glow() -> Texture2D:
	_top = 0
	_paper = Image.create(192, 106, false, Image.FORMAT_RGBA8)
	_paper.fill(Color.TRANSPARENT)
	for i in range(12, 0, -1):
		var light := Color(0.74, 0.87, 1.0, 0.012 * (13 - i))
		_disc(96, 53, 8 * i - 1, 4 * i, light)
	return ImageTexture.create_from_image(_paper)

func _distant_thunder() -> void:
	# A slow patch of sheet light inside the clouds. No bolts or screen flash.
	var phase := fposmod(_time + 3.7, 11.6)
	if phase >= 1.7:
		return
	var k := smoothstep(0.0, 0.45, phase) * (1.0 - smoothstep(0.45, 1.7, phase))
	var centre := 435 if floori((_time + 3.7) / 11.6) % 2 else 310
	var x := centre - _offset(1) - 96
	draw_texture(_storm_glow, Vector2(x, _waterline - 171), Color(1, 1, 1, k))

func _gulls() -> void:
	# Daylight pelicans cruise high, and a smaller flock skims the harbour.
	for i in (6 if _theme == 0 else 3):
		var high := i < 4
		var speed := 14.0 if high else -10.0
		var drift := 0.081 if high else 0.18
		var t := _time + float(i) * 0.57
		var bird: Vector2i = FLOCK[i % 4]
		var pos := _time * speed - _travel * drift + (125 if high else 471)
		var x := roundi(fposmod(pos, 740.0)) - 40 + bird.x
		var y := _waterline - (106 if high else 47) + roundi(7.0 * sin(t * 0.77)) + bird.y
		var wing := roundi(sin(t * 6.0) * smoothstep(-0.5, 0.2, sin(t * 1.22))) - 1
		var body := _inks[INK] if high else _inks[CHALK]
		draw_rect(Rect2i(x - 1, y, 3, 1), body)
		if high and _theme == 0:
			draw_rect(Rect2i(x + 2, y, 2, 1), _inks[CHALK])
		for sign_x in range(-1, 2, 2):
			draw_rect(Rect2i(x + sign_x * 2, y - 1, 1, 1), body)
			draw_rect(Rect2i(x + sign_x * 3 - 1, y + wing, 3, 1), body)

func _draw() -> void:
	if _plates.is_empty():
		return
	for i in _plates.size():
		var top := _waterline + 18 - _plates[i].get_height()
		draw_texture(_plates[i], Vector2(-_offset(i), top))
		if i == 1 and _storm_glow != null:
			_distant_thunder()
	if _theme >= 3:
		if _theme == 3: _gulls()
		_drift_mist()
		return
	for light: Vector2i in LIGHTS:
		var lx := light.x - _offset(3)
		var pulse := cos(_time * 2.1 + light.x * 0.001)
		if lx > -12 and lx < WIDTH + 12 and pulse > 0.83:
			var length := roundi((pulse - 0.83) * 52.0)
			draw_rect(Rect2i(lx - length, _waterline + light.y, length * 2 + 1, 1), _inks[LAMP])
	_drift_mist()
	if _theme == 0: _gulls()

func _drift_mist() -> void:
	if _route >= 5:
		# Long, layered banks below the skyline. Alpha falls at the top
		# and bottom so the coast recedes without screen-wide banding.
		for bank in 6:
			var x := int(fposmod(bank*151.0+_time*(7+bank%2)-_travel*0.09,985.0))-162
			var w := 122+bank%3*43
			var cy := _waterline - 6 - bank%3*9
			for row in range(-6,7):
				var taper := absi(row)*2
				var flicker := 0.86+0.11*sin(_time*0.32+bank)
				var opacity := (0.15 if _theme==2 else 0.11) * flicker * (1.0-0.14*absf(row))
				draw_rect(Rect2i(x+taper,cy+row,w-taper*2,1),Color(_inks[HAZE],opacity))
	for i in 12:
		var x := int(fposmod(i*113.0+_time*(6+i%3)-_travel*0.11,790.0))-135
		var y := _waterline - 6 - i%8
		draw_rect(Rect2i(x,y,45+i*7,1),Color(_inks[HAZE],0.20+i%4*0.044))