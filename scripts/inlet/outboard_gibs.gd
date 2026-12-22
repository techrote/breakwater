extends Node2D
## Cosmetic only. The crossing supplies confirmed strikes; this node never queries or changes physics.

const LIMIT := 24
const TONES := [Color("a7404b"), Color("f57e73"), Color("99565b"), Color("ffe3b4")]
const CHUNK_EDGE := Color("472531")
const FALL := Vector2(0.0, 310.0)
var flecks: Array[Dictionary] = []
var fired := {}
var enabled := true

func set_effect_enabled(value: bool) -> void:
	enabled = value
	if not enabled:
		flecks.clear()
		queue_redraw()

func burst(event: Dictionary) -> void:
	if not enabled:
		return
	var rider := int(event.get("rider", -1))
	if rider < 0 or fired.has(rider):
		return
	fired[rider] = true
	var point: Vector2 = to_local(event["point"])
	var motor: Vector2 = event["motor_velocity"]
	var body: Vector2 = event["rider_velocity"]
	var away := (body - motor).normalized()
	if away.is_zero_approx():
		away = Vector2.UP
	var rng := RandomNumberGenerator.new()
	rng.seed = int(event["tick"]) * 941 + rider * 31
	var energy := clampf(float(event["relative_speed"]) * 0.46, 48.0, 175.0)
	for i in range(12):
		if flecks.size() >= LIMIT:
			flecks.pop_front()
		var chunk := i < 4
		var launch := away.rotated(rng.randf_range(-1.05, 1.05)) * energy * rng.randf_range(0.35, 1.1)
		launch += motor.limit_length(130.0) * 0.25 + Vector2(0.0, -rng.randf_range(38.0, 118.0))
		flecks.append({
			"point": point, "velocity": launch, "age": 0.0,
			"life": rng.randf_range(0.66, 0.94) if chunk else rng.randf_range(0.33, 0.62),
			"size": rng.randi_range(5, 8) if chunk else rng.randi_range(2, 3),
			"chunk": chunk,
			"angle": rng.randf_range(-PI, PI), "spin": rng.randf_range(-9.0, 9.0),
			"color": TONES[i % TONES.size()],
		})
	queue_redraw()

func tick(delta: float) -> void:
	if flecks.is_empty():
		return
	for i in range(flecks.size() - 1, -1, -1):
		var fleck: Dictionary = flecks[i]
		fleck["age"] += delta
		if fleck["age"] >= fleck["life"]:
			flecks.remove_at(i)
			continue
		fleck["velocity"] += FALL * delta
		fleck["point"] += fleck["velocity"] * delta
		fleck["angle"] += fleck["spin"] * delta
	queue_redraw()

func _draw() -> void:
	for fleck in flecks:
		var point: Vector2 = fleck["point"]
		var size: float = float(fleck["size"])
		var color: Color = fleck["color"]
		color.a *= clampf((float(fleck["life"]) - float(fleck["age"])) * 7.0, 0.0, 1.0)
		draw_set_transform(point.round(), float(fleck["angle"]))
		if bool(fleck["chunk"]):
			var shape := PackedVector2Array([Vector2(-0.55,-0.2),Vector2(-0.18,-0.55),Vector2(0.44,-0.4),Vector2(0.6,0.25),Vector2(0.1,0.47),Vector2(-0.48,0.33)])
			var outline := PackedVector2Array()
			for vertex in shape: outline.append(vertex*(size+2.0))
			draw_colored_polygon(outline,Color(CHUNK_EDGE,color.a))
			for i in shape.size(): shape[i] *= size
			draw_colored_polygon(shape,color)
			draw_line(Vector2(-0.25,-0.24)*size,Vector2(0.24,-0.28)*size,Color(TONES[3],color.a*0.9),1.0)
		else:
			draw_rect(Rect2(-size * 0.5, -size * 0.4, size, size * 0.8), color)
	draw_set_transform(Vector2.ZERO)
