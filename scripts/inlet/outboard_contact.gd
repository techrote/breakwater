extends RefCounted
## Observe the real Rapier geometry; never impart an impulse or change custody.
const RADIUS := 4.5
const MIN_SPEED := 48.0
const MAX_STRIKES := 2
var _tip := CircleShape2D.new()
var _previous := Vector2.ZERO
var _primed := false
var _powered := false
var _rotor_speed := 0.0
var _parts: Dictionary = {}
var _struck: Dictionary = {}
var _strike_cap := MAX_STRIKES

func _init(cap := MAX_STRIKES) -> void:
	_strike_cap = clampi(cap,MAX_STRIKES,4)
	_tip.radius = RADIUS

func observe(space: PhysicsDirectSpaceState2D, point: Vector2, powered: bool, rows: Array[Dictionary], tick: int, dt: float, rotor_speed := 0.0) -> Array[Dictionary]:
	var emitted: Array[Dictionary] = []
	var excluded: Array[RID] = []
	var next_parts := {}
	for row in rows:
		var p: RigidBody2D = row.body
		excluded.append(p.get_rid())
		if row.released:
			next_parts[p.get_rid()] = p.global_transform
	if _primed and _powered and dt > 0.0 and _struck.size() < _strike_cap:
		var earliest := {}
		for row in rows:
			var p: RigidBody2D = row.body
			var passenger: int = row.passenger
			var rid := p.get_rid()
			if not row.released or _struck.has(passenger) or not _parts.has(rid):
				continue
			var old_pose: Transform2D = _parts[rid]
			var new_pose := p.global_transform
			var rider_velocity := (new_pose.origin-old_pose.origin)/dt
			var motor_velocity := (point-_previous)/dt
			var sweep_speed := (motor_velocity-rider_velocity).length()
			# The enclosing circle is the game rotor's swept volume. A seated
			# or near-miss body still cannot be hit. A turning rotor does not
			# require forward motion of the boat once native overlap is proved.
			var blade_speed := minf(rotor_speed,_rotor_speed)
			var relative_speed := maxf(sweep_speed,blade_speed)
			if relative_speed < MIN_SPEED:
				continue
			# Trace the old motor location in this body's local frame, then express
			# it in the current native collider pose. Bounded chord, not exact arc CCD.
			var a: Vector2 = new_pose * (old_pose.affine_inverse() * _previous)
			if Geometry2D.get_closest_point_to_segment(new_pose.origin,a,point).distance_squared_to(new_pose.origin)>324.0:
				continue
			var q := PhysicsShapeQueryParameters2D.new()
			q.shape = _tip
			q.collision_mask = p.collision_layer
			var others: Array[RID] = excluded.duplicate()
			others.erase(rid)
			q.exclude = others
			q.transform = Transform2D(0.0,a)
			var fraction := 0.0
			var hit := space.get_rest_info(q)
			if hit.get("rid",RID()) != rid:
				q.motion = point-a
				var pair := space.cast_motion(q)
				if pair.size()!=2 or pair[0]>=1.0:
					continue
				fraction=pair[1]
				q.motion=Vector2.ZERO
				q.transform.origin=a.lerp(point,minf(1.0,fraction+0.01))
				hit=space.get_rest_info(q)
			if hit.get("rid",RID()) != rid:
				continue
			if earliest.has(passenger) and float(earliest[passenger].fraction)<=fraction:
				continue
			var contact: Vector2 = hit.point
			var event_point: Vector2 = old_pose.interpolate_with(new_pose,fraction) * (new_pose.affine_inverse()*contact)
			earliest[passenger]={"tick":tick,"passenger":passenger,"rider":passenger,"part":row.part,"part_index":int(row.get("part_index",-1)),
				"point":event_point,"velocity":motor_velocity,"motor_velocity":motor_velocity,
				"rider_velocity":rider_velocity,"relative_speed":relative_speed,"sweep_speed":sweep_speed,
				"rotor_speed":blade_speed,"fraction":fraction}
		var ids := earliest.keys()
		ids.sort()
		for passenger in ids:
			if _struck.size()>=_strike_cap: break
			_struck[passenger]=true
			emitted.append(earliest[passenger])
	_previous=point
	_parts=next_parts
	_primed=true
	_powered=powered
	_rotor_speed=rotor_speed
	return emitted
