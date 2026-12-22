extends RigidBody2D

enum { SHARK, GULL, BEAM }
enum { APPROACH, WINDUP, COMMIT, RECOVER, DISABLED }

var kind: int = SHARK
var entity_id: int = -1
var phase: int = APPROACH:
	set(value):
		phase = value
		queue_redraw()
var phase_ratio: float = 0.0:
	set(value):
		phase_ratio = clampf(value, 0.0, 1.0)
		queue_redraw()
var health: int = 1
var shape_for_hit: CollisionShape2D
var facing: float = 1.0

func setup_actor(actor_kind: int, actor_id: int, spawn: Vector2) -> void:
	kind = actor_kind
	entity_id = actor_id
	position = spawn
	phase = APPROACH
	phase_ratio = 0.0
	health = 2 if kind == BEAM else 1
	mass = 2.5 if kind == SHARK else (0.55 if kind == GULL else 3.5)
	gravity_scale = 0.0
	linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	linear_damp = 0.38
	angular_damp = 3.0
	lock_rotation = true
	can_sleep = false
	collision_layer = 16
	collision_mask = 1 | 64
	contact_monitor = true
	max_contacts_reported = 6
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	var surface := PhysicsMaterial.new()
	surface.bounce = 0.14
	surface.friction = 0.22
	physics_material_override = surface
	shape_for_hit = CollisionShape2D.new()
	var body_shape := CapsuleShape2D.new()
	body_shape.radius = 9.0 if kind == SHARK else (6.0 if kind == GULL else 12.0)
	body_shape.height = 54.0 if kind == SHARK else (28.0 if kind == GULL else 44.0)
	shape_for_hit.rotation = PI * 0.5
	shape_for_hit.shape = body_shape
	add_child(shape_for_hit)

func steer(goal: Vector2, speed_cap: float) -> void:
	if phase == DISABLED:
		return
	var delta := goal - global_position
	var desired := (delta * 2.9).limit_length(maxf(speed_cap, 0.0))
	var acceleration := (desired - linear_velocity) * 4.2
	acceleration = acceleration.limit_length(680.0 if kind == SHARK else (520.0 if kind == GULL else 320.0))
	apply_central_force(acceleration * mass)
	if kind != BEAM and absf(delta.x) > 5.0:
		facing = signf(delta.x)
	queue_redraw()

func disable_body() -> void:
	if phase == DISABLED:
		return
	health = 0
	phase = DISABLED
	phase_ratio = 0.0
	# The wreck still tumbles in view but cannot hit the boat a second time.
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	lock_rotation = false
	gravity_scale = 0.4 if kind == SHARK else 0.8
	angular_damp = 0.25
	apply_torque_impulse(mass * 170.0 * facing)
	apply_central_impulse(Vector2(-15.0 * facing, -46.0) * mass)

func _draw() -> void:
	var metal := Color("#243742")
	var rim := Color("#8da2a4")
	var lamp := Color("#6dd7df") if kind == BEAM else (Color("#b9df76") if kind == GULL else Color("#e26f50"))
	if phase == WINDUP:
		lamp = Color("#ffd776")
	elif phase == COMMIT:
		lamp = Color("#ff7653")
	elif phase == RECOVER:
		lamp = lamp.darkened(0.30)
	elif phase == DISABLED:
		metal = Color("#202629")
		rim = Color("#576063")
		lamp = Color("#684341")
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	match kind:
		SHARK:
			_draw_plate(PackedVector2Array([Vector2(-35, -8), Vector2(-23, -2), Vector2(-12, -8), Vector2(-2, -19), Vector2(2, -7), Vector2(17, -7), Vector2(28, -1), Vector2(22, 6), Vector2(-15, 8), Vector2(-25, 3), Vector2(-33, 11)]), metal, rim)
			draw_line(Vector2(-13, 4), Vector2(18, 2), lamp.darkened(0.3), 1.4, true)
			draw_circle(Vector2(19, -3), 2.1, lamp, true, -1.0, true)
		GULL:
			var wing := 9.0 + sin(phase_ratio * TAU * 2.0) * 3.0
			_draw_plate(PackedVector2Array([Vector2(-21, -wing), Vector2(-7, -4), Vector2(9, -5), Vector2(16, 0), Vector2(5, 4), Vector2(-6, 4), Vector2(-20, wing), Vector2(-12, 0)]), metal, rim)
			draw_line(Vector2(-7, 3), Vector2(5, 5), lamp, 1.9, true)
			draw_circle(Vector2(10, -1), 1.4, lamp, true, -1.0, true)
		BEAM:
			_draw_plate(PackedVector2Array([Vector2(-24, -8), Vector2(-15, -15), Vector2(15, -15), Vector2(24, -8), Vector2(23, 6), Vector2(12, 12), Vector2(-12, 12), Vector2(-23, 6)]), metal, rim)
			draw_rect(Rect2(-9.0, -14.0, 18.0, 7.0), Color("#473b32"))
			draw_arc(Vector2(0, 9), 9.0, 0.0, PI, 12, lamp, 2.4, true)
			draw_line(Vector2(-13, -2), Vector2(13, -2), lamp.darkened(0.25), 1.4, true)
	draw_set_transform(Vector2.ZERO)
	if phase == WINDUP:
		var charge := maxf(0.10, phase_ratio)
		draw_arc(Vector2.ZERO, 24.0 + 10.0 * (1.0 - charge), -PI * 0.5, -PI * 0.5 + TAU * charge, 30, lamp, 2.2, true)
	elif phase == COMMIT:
		draw_arc(Vector2.ZERO, 24.0 + 9.0 * phase_ratio, 0.0, TAU, 30, Color(lamp.r, lamp.g, lamp.b, 0.60 * (1.0 - phase_ratio)), 1.6, true)

func _draw_plate(points: PackedVector2Array, fill: Color, edge: Color) -> void:
	draw_colored_polygon(points, fill)
	var outline := points.duplicate()
	outline.append(outline[0])
	draw_polyline(outline, edge, 1.2, true)
