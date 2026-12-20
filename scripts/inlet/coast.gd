extends Node2D

# Original 640-wide postcard for the inlet course. These four strips have no
# World occupancy. They are rasterized at setup, then sampled at integer offsets.
# The water renderer owns the horizon and everything in front of the shore.
const HORIZON := 296
const WIDTH := 640
const PLATES := [640, 1024, 1408, 2304]
const DISTANCE := [0.0, 0.049, 0.176, 0.414]
const LIGHTS := [Vector2i(629, -90), Vector2i(1843, -70)]
const FLOCK := [Vector2i(-28, -1), Vector2i(-15, -6), Vector2i(0, 0), Vector2i(-12, 5)]
enum {
	ZENITH, SKY, HAZE, LOW_SKY, SUN, HALO, LIT, CLOUD, RIM, SHADE, WISP,
	FAR, GLASS, BLUE, WALL, PEACH, TRIM, BALCONY, LIGHT,
	LEAF, TREE, SHAFT, GREEN, ROCK, PIER, CHALK, PAINT, ROOF, INK, LAMP
}
const PALETTES := [
	[
		"207dc5", "45c4e7", "93e4eb", "ffeec9", "fffad4", "fff5c6", "fff9df", "ffe8c7", "f1dcc7", "b6dfea", "a2e7f0",
		"93ced9", "83bfd0", "66abc6", "f7e7c5", "f2b49d", "fff1d1", "91b9c1", "ffdf9b",
		"428e84", "20616c", "795c5b", "71ae79", "426478", "9f7462", "ffefd2", "ef7359", "b84448", "214862", "ffffbd"
	], [
		"6558af", "ce789c", "ff996b", "ffe89b", "fffbac", "ffdb72", "ffda86", "ffb475", "eb7c69", "ad597e", "ffbd86",
		"cf8186", "b97584", "845c82", "efa380", "eb8780", "ffdc97", "ad677d", "ffda76",
		"8e5470", "55466c", "634160", "b96f6e", "474168", "9e5961", "ffca86", "e9654e", "96425e", "342e55", "fff1a4"
	], [
		"182948", "394d72", "607385", "ddab8c", "ffdd98", "feca8e", "a4a4a7", "6b7b91", "455674", "2b3b58", "70859e",
		"6f7789", "53667e", "40516b", "84929f", "a88181", "beb1a6", "637587", "ffd177",
		"384966", "213554", "493e52", "536075", "304259", "745568", "c6b1a4", "be6252", "663654", "16273e", "ffe7a2"
	]
]

var _inks: Array[Color] = []
var _plates: Array[Texture2D] = []
var _paper: Image
var _top := 0
var _storm_glow: Texture2D
var _rng := RandomNumberGenerator.new()
var _theme := -1
var _travel := 0.0
var _waterline := 190
var _time := 0.0

func setup(theme: int) -> void:
	theme = clampi(theme, 0, PALETTES.size() - 1)
	if theme == _theme:
		return
	_theme = theme
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_inks.clear()
	for code: String in PALETTES[theme]:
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
		_top = HORIZON - 118
	_paper = Image.create(PLATES[layer], HORIZON + 18 - _top, false, Image.FORMAT_RGBA8)
	_paper.fill(Color.TRANSPARENT)
	_rng.seed = 16787 + layer
	match layer:
		0: _sky()
		1: _clouds()
		2: _city()
		3: _inlet()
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
	var sx := 483
	var sy := HORIZON - int([100, 62, 39][_theme])
	# Broad, flat bands of backlight, with a sharply stepped disc.
	for radius: int in [79, 59, 42, 32, 26]:
		for dy in range(-radius, mini(radius + 1, HORIZON + 18 - sy)):
			var dx := roundi(sqrt(float(radius * radius - dy * dy)))
			var tint := _paper.get_pixel(sx, sy + dy).lerp(_inks[HALO], 0.08 if _theme == 2 else 0.17)
			_box(sx - dx, sy + dy, 2 * dx + 1, 1, tint)
	var size := int([21, 26, 14][_theme])
	_disc(sx, sy, size, size, _inks[SUN])
	for i in 4:
		_box(sx - 28 - i * 3, sy + 9 + 4 * i, 30 + i * 11, 1 + (i >> 1), _inks[HALO])
	for i in 34:
		var x := _rng.randi_range(0, WIDTH - 10)
		var y := _rng.randi_range(HORIZON - 133, HORIZON - 12)
		var c := _paper.get_pixel(x, y).lerp(_inks[WISP], 0.47)
		_box(x, y, _rng.randi_range(12, 75), 1, c)

func _clouds() -> void:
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

func _inlet() -> void:
	# The leeward marina gives way to the red light, causeway, then outer key.
	# Landmarks are placed once over the three courses.
	_marina(31, 5)
	_jetty(-6, 211, 7)
	_hut(82, 49)
	_group_palms(148, 6)
	_palm(105, 54, -15)
	_palm(220, 32, 12)
	_sail(415, 41, -1)
	_sail(452, 27, 1)
	_jetty(568, 195, 8)
	_group_palms(690, 8)
	_hut(665, 39)
	_lighthouse(629, 83, true)
	_palm(709, 44, 11)
	_marina(825, 7)
	_jetty(1017, 143, 6)
	_hut(1040, 45)
	_group_palms(1101, 6)
	_palm(1053, 53, -13)
	_palm(1139, 38, 5)
	_causeway(1202, 303)
	_sail(1389, 37, -1)
	_sail(1464, 23, -1)
	_jetty(1554, 131, 3)
	_group_palms(1582, 5)
	_jetty(1732, 255, 9)
	_group_palms(1942, 7)
	_marina(1894, 5)
	_hut(1787, 41)
	_hut(1861, 46)
	_lighthouse(1843, 63, false)
	_palm(1915, 60, 13)
	_palm(1945, 39, -14)
	_sail(2092, 46, -1)
	_sail(2156, 28, 1)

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

func _group_palms(x: int, count: int) -> void:
	for i in count:
		var dx := x + (i - (count >> 1)) * 9
		_palm(dx, _rng.randi_range(21, 34), _rng.randi_range(-7, 7))
	for i in count * 4:
		var dx := x + _rng.randi_range(-count * 5, count * 5)
		var h := HORIZON - _rng.randi_range(6, 12)
		_disc(dx, h - 2, 7, 5, _inks[LEAF])
		_disc(dx, h, 8, 5, _inks[TREE])

func _palm(x: int, height: int, bend: int) -> void:
	var y := HORIZON - height
	for k in range(0, height - 4):
		var dx := x + roundi(bend * pow(1.0 - float(k) / height, 1.7))
		_box(dx, y + k, 2 if height < 42 else 3, 1, _inks[SHAFT])
		_box(dx, y + k, 1, 1, _inks[TREE])
		if k % 5 == 0:
			_box(dx - 1, y + k, 2, 1, _inks[INK])
	# A crown of arching, split fronds. Break up the edges of each leaf.
	for i in 8:
		var side := -1 if i % 2 else 1
		var length := roundi(height * _rng.randf_range(0.36, 0.51) * (0.75 if i < 2 else 1.0))
		var up := _rng.randf_range(0.9, 1.1) - (i >> 1) * 0.26
		for k in length:
			var t := float(k) / length
			var px := x + bend + k * side
			var py := y + roundi(length * (-up * t * 1.9 + 1.19 * t * t))
			var thick := 1 + roundi((0.15 + sin(t * PI)) * height * 0.088)
			_box(px, py, 1, thick + (k % 3), _inks[TREE])
			var lit := _inks[GREEN if i < 3 else LEAF]
			_box(px, py, 1, maxi(1, thick - (k % 3)), lit)
			if k % 3 == 0:
				_stroke(px, py + 1, side, thick, _inks[TREE])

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

func _marina(x: int, count: int) -> void:
	for k in count:
		_sail(x + 29 * k + _rng.randi_range(-4, 6), _rng.randi_range(21, 40), 0)
	for off in range(-22, 29 * count, 10):
		_box(x + off, HORIZON - 8, 2, 10, _inks[ROCK])
		_box(x + off, HORIZON - 8, 2, 1, _inks[CHALK])
	_box(x - 22, HORIZON - 5, count * 29 + 18, 2, _inks[PIER])

func _sail(x: int, height: int, side: int) -> void:
	var y := HORIZON - 5
	var w := (height >> 1) - 3
	_box(x, y - height, 1, height, _inks[ROCK])
	_box(x - 3, y - height, 4, 2, _inks[PAINT])
	_box(x - w, y, 2 * w, 2, _inks[CHALK])
	_box(x - w + 2, y + 2, 2 * w - 5, 2, _inks[BLUE])
	_box(x - w + 4, y + 4, 2 * w - 8, 1, _inks[ROCK])
	_box(x - 4, y - 2, 8, 2, _inks[CHALK])
	_stroke(x, y - height, -w + 2, height, _inks[BALCONY])
	_stroke(x, y - height, w - 3, height, _inks[BALCONY])
	if side != 0:
		for k in range(1, height - 4):
			var sail_w := roundi(w * float(k) / height)
			var start := x + 2 if side == 1 else x - sail_w - 1
			_box(start, y - height + k, sail_w, 1, _inks[CHALK])
			if k < 6 or (k > 9 and k < 14):
				_box(start, y - height + k, sail_w, 1, _inks[PAINT])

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
	for light: Vector2i in LIGHTS:
		var lx := light.x - _offset(3)
		var pulse := cos(_time * 2.1 + light.x * 0.001)
		if lx > -12 and lx < WIDTH + 12 and pulse > 0.83:
			var length := roundi((pulse - 0.83) * 52.0)
			draw_rect(Rect2i(lx - length, _waterline + light.y, length * 2 + 1, 1), _inks[LAMP])
	_gulls()
