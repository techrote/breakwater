extends Node2D

## Fictional arcade pulse and harmless visual debris. Nothing here applies
## a rigid body impulse or writes to the sea, hull, crew or race records.
const DT := 1.0 / 60.0
const COOLDOWN := 12
const MAX_SHOTS := 28
const MAX_SPARKS := 96
const PULSE_LIFE := 72
const CORE := Color("e7fff2")
const BRIGHT := Color("9effe1")
const SHELL := Color("47c9ac")
const DEBRIS := Color("e9a06a")

class Pulse:
	var position: Vector2
	var previous: Vector2
	var velocity: Vector2
	var age := 0

class Spark:
	var position: Vector2
	var velocity: Vector2
	var life: float
	var life_max: float
	var tint: Color

var _pulses: Array[Pulse] = []
var _sparks: Array[Spark] = []
var _cooldown := 0
var heat := 0.0
var locked := false
var _noise := RandomNumberGenerator.new()
var shot_count := 0
var hit_count := 0

func _ready() -> void:
	_noise.seed = 47321

# A target row is {"id": int, "rect": Rect2}; callback returns true if it broke.
func step(origin: Vector2, aim_world: Vector2, firing: bool, targets: Array, on_hit: Callable) -> void:
	_cooldown = maxi(_cooldown - 1, 0)
	if firing:
		if locked: heat = maxf(0.0,heat-0.015)
	else:
		heat = maxf(0.0,heat-0.021)
	if locked and heat<=0.24: locked = false
	if firing and not locked and _cooldown == 0 and _pulses.size() < MAX_SHOTS:
		var heading := (aim_world - origin).normalized()
		if heading.length_squared() < 0.01: heading = Vector2(1.0, -0.32).normalized()
		var p := Pulse.new()
		p.position = origin
		p.previous = origin
		p.velocity = heading * 660.0
		_pulses.append(p)
		shot_count += 1
		heat = minf(1.0,heat+0.22)
		locked = heat>=1.0
		_cooldown = COOLDOWN
		_burst(origin, 3, false)
	var destroyed := {}
	for i in range(_pulses.size() - 1, -1, -1):
		var p := _pulses[i]
		p.age += 1
		p.previous = p.position
		p.velocity.y += 138.0 * DT
		p.position += p.velocity * DT
		var contact := Vector2.INF
		var contact_id := -1
		var closest := INF
		for target: Dictionary in targets:
			var id: int = target["id"]
			if destroyed.has(id): continue
			var hit := Vector2.INF
			if is_instance_valid(target.get("body")):
				var ray:=PhysicsRayQueryParameters2D.create(p.previous,p.position,16)
				ray.hit_from_inside=true
				var collision:=get_world_2d().direct_space_state.intersect_ray(ray)
				if not collision.is_empty() and collision.collider==target.body: hit=collision.position
			else:
				# Standalone pure ordnance geometry fixture only; production targets carry bodies.
				hit=_sweep(p.previous,p.position,target.rect)
			if hit == Vector2.INF: continue
			var d := p.previous.distance_squared_to(hit)
			if d >= closest: continue
			contact = hit
			closest = d
			contact_id = id
		if contact_id >= 0:
			var broke := bool(on_hit.call(contact_id, contact)) if on_hit.is_valid() else false
			hit_count += 1
			if broke: destroyed[contact_id] = true
			_burst(contact, 24 if broke else 9, broke)
			_pulses.remove_at(i)
		elif p.age >= PULSE_LIFE:
			_pulses.remove_at(i)
	for i in range(_sparks.size() - 1, -1, -1):
		var s := _sparks[i]
		s.life -= DT
		if s.life <= 0.0:
			_sparks.remove_at(i)
		else:
			s.velocity.y += 220.0 * DT
			s.position += s.velocity * DT
	queue_redraw()

static func _sweep(a: Vector2, b: Vector2, rect: Rect2) -> Vector2:
	if rect.has_point(a): return a
	var dirs := b - a
	var near := 0.0
	var far := 1.0
	for axis in 2:
		if is_zero_approx(dirs[axis]):
			if a[axis] < rect.position[axis] or a[axis] > rect.end[axis]:
				return Vector2.INF
			continue
		var t0 := (rect.position[axis] - a[axis]) / dirs[axis]
		var t1 := (rect.end[axis] - a[axis]) / dirs[axis]
		near = maxf(near, minf(t0, t1))
		far = minf(far, maxf(t0, t1))
		if near > far: return Vector2.INF
	return a + dirs * near

func _burst(at: Vector2, count: int, broke: bool) -> void:
	for i in count:
		if _sparks.size() >= MAX_SPARKS: _sparks.pop_front()
		var s := Spark.new()
		s.position = at
		var pace := _noise.randf_range(19.0, 136.0) if broke else _noise.randf_range(13.0, 72.0)
		s.velocity = Vector2.from_angle(_noise.randf_range(-PI, PI)) * pace
		s.life_max = _noise.randf_range(0.25, 0.72) if broke else _noise.randf_range(0.12, 0.29)
		s.life = s.life_max
		s.tint = DEBRIS if broke and i % 4 == 0 else BRIGHT if i % 3 else CORE
		_sparks.append(s)

func _draw() -> void:
	for p in _pulses:
		var pos := p.position.round()
		var tail := (p.position - p.velocity.normalized() * minf(20.0, p.age * 7.0)).round()
		draw_line(tail, pos, Color(SHELL, 0.23), 6.0)
		draw_line(tail, pos, Color(SHELL, 0.75), 3.0)
		draw_line(pos.lerp(tail, 0.67), pos, BRIGHT, 1.0)
		draw_rect(Rect2(pos - Vector2(1, 1), Vector2(3, 3)), CORE)
	for s in _sparks:
		var f := s.life / s.life_max
		var size := 2.0 if f >= 0.32 else 1.0
		draw_rect(Rect2(s.position.round(), Vector2.ONE * size), Color(s.tint, minf(f * 1.6, 1.0)))
