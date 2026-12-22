extends Node2D
## Cosmetic only. The crossing supplies confirmed strikes; this node never queries or changes physics.

const SPRAY_PER_HIT := 6
const LIMIT := 104
const TONES := [Color("71ff15"),Color("caff56"),Color("00ecac"),Color("efffc1")]
const FALL := Vector2(0.0, 310.0)
var flecks: Array[Dictionary] = []
var fired := {}
var enabled := true
var water: Callable
var flash_point := Vector2.ZERO
var flash_age := 1.0

func set_effect_enabled(value: bool) -> void:
	enabled = value
	if not enabled:
		flecks.clear()
		flash_age = 1.0
		queue_redraw()

func burst(event: Dictionary) -> void:
	if not enabled:
		return
	var rider := int(event.get("rider", -1))
	var serial := int(event.get("serial",0))
	var key := rider*64 + serial
	if rider < 0 or fired.has(key):
		return
	fired[key] = true
	var point: Vector2 = to_local(event["point"])
	if serial == 0:
		flash_point = point
		flash_age = 0.10
	var motor: Vector2 = event["motor_velocity"]
	var body: Vector2 = event["rider_velocity"]
	var away := (body - motor).normalized()
	if away.is_zero_approx():
		away = Vector2.UP
	var rng := RandomNumberGenerator.new()
	rng.seed = int(event["tick"]) * 941 + rider * 31 + serial * 199
	var energy := clampf(195.0 + float(event["relative_speed"]) * 0.58, 225.0, 380.0)
	for i in range(2 if bool(event.get("grinding",false)) else (4 if serial>0 else SPRAY_PER_HIT)):
		if flecks.size() >= LIMIT:
			flecks.pop_front()
		var bright := i < (1 if serial>0 else 3)
		var radial := away.rotated(rng.randf_range(-0.88,0.88))
		var launch := radial * energy * rng.randf_range(0.4, 1.0)
		launch += motor.limit_length(130.0) * 0.27 + Vector2(0.0,-rng.randf_range(55.0,120.0))
		flecks.append({
			"point": point + radial * rng.randf_range(2.0, 7.0), "velocity": launch, "age": 0.0,
			"life": rng.randf_range(0.40, 0.67) if bright else rng.randf_range(0.60, 0.94),
			"size": rng.randi_range(3, 6),
			"spark": bright, "splatted": false,
			"color": TONES[i % TONES.size()],
		})
	queue_redraw()

func tick(delta: float) -> void:
	if flecks.is_empty() and flash_age >= 0.22:
		return
	flash_age += delta
	for i in range(flecks.size() - 1, -1, -1):
		var fleck: Dictionary = flecks[i]
		fleck["age"] += delta
		if fleck["age"] >= fleck["life"]:
			flecks.remove_at(i)
			continue
		if not bool(fleck["splatted"]):
			var previous: Vector2 = fleck["point"]
			fleck["velocity"] += FALL * delta
			fleck["point"] += fleck["velocity"] * delta
			if not bool(fleck["spark"]) and water.is_valid():
				var pos: Vector2 = fleck["point"]
				var surface := float(water.call(pos.x))
				if previous.y < surface and pos.y >= surface:
					fleck["point"] = Vector2(pos.x,surface)
					fleck["splatted"] = true
					fleck["velocity"] = Vector2.ZERO
					fleck["life"] = minf(float(fleck["life"]),float(fleck["age"])+0.30)
	queue_redraw()

func _draw() -> void:
	for fleck in flecks:
		var point: Vector2 = fleck["point"]
		var size: float = float(fleck["size"])
		var color: Color = fleck["color"]
		color.a *= clampf((float(fleck["life"]) - float(fleck["age"])) * 7.0, 0.0, 1.0)
		var v: Vector2 = fleck["velocity"]
		if bool(fleck["splatted"]):
			var radius := size * (1.1 + 3.0 * float(fleck["age"]))
			draw_arc(point, radius, PI*1.10,PI*1.90,8,Color(color, color.a * 0.56),1.4)
			draw_line(point-Vector2(radius,0),point+Vector2(radius,0),color,1.6)
		else:
			var tail := point - v.limit_length(320.0) * (0.037 if bool(fleck["spark"]) else 0.018)
			draw_line(tail,point,Color(color, color.a * 0.52),size * 0.82)
			draw_line(tail,point,color,size * 0.36)
			draw_circle(point,size * 0.36,color)
			if bool(fleck["spark"]):
				draw_circle(point,1.2,Color(0.91,1.0,0.81,color.a))
	if flash_age < 0.22:
		var strength := 1.0 - flash_age/0.22
		draw_line(flash_point+Vector2(-6,-2),flash_point+Vector2(2,1),Color(0.66,1.0,0.24,strength),1.6)
		draw_circle(flash_point, 5.0 * strength, Color(0.80,1.0,0.39,strength))
