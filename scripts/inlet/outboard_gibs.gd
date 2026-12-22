extends Node2D
## Cosmetic only. The crossing supplies confirmed strikes; this node never queries or changes physics.

const LIMIT := 24
const TONES := [Color("74e7cf"),Color("b6ffcc"),Color("fae594"),Color("55b5d5")]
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
		var bright := i < 4
		var launch := away.rotated(rng.randf_range(-1.05, 1.05)) * energy * rng.randf_range(0.35, 1.1)
		launch += motor.limit_length(130.0) * 0.25 + Vector2(0.0, -rng.randf_range(38.0, 118.0))
		flecks.append({
			"point": point, "velocity": launch, "age": 0.0,
			"life": rng.randf_range(0.46, 0.78) if bright else rng.randf_range(0.27, 0.56),
			"size": rng.randi_range(2, 3),
			"spark": bright,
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
		if bool(fleck["spark"]):
			draw_line(Vector2(-size,0),Vector2(size*1.4,0),color,1.2)
		else:
			draw_circle(Vector2.ZERO,size*0.48,color)
	draw_set_transform(Vector2.ZERO)
