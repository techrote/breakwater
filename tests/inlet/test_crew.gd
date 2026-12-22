extends SceneTree

# Real Rapier constraints, fixed 60 Hz. These controls deliberately isolate
# the cast from course tuning, scoring and the shape of the current sea.
const Crew = preload("res://scripts/inlet/crew.gd")
const DT := 1.0 / 60.0
const LEVEL := 206.0
var hull: RigidBody2D
var crew: Crew
var failures := 0
var checks := 0

func _initialize() -> void:
	_begin.call_deferred()

func _check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		push_error(why)
		failures += 1

func _level(_x: float) -> float:
	return LEVEL

func _build(flying: bool, edges: bool = false, heavy := false) -> void:
	hull = RigidBody2D.new()
	hull.position = Vector2(200,40 if flying else 200)
	hull.freeze = not flying
	hull.mass = 28.0
	hull.inertia = 31000.0
	hull.gravity_scale = Crew.G / float(ProjectSettings.get_setting("physics/2d/default_gravity",980.0))
	hull.linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	if flying: hull.linear_velocity = Vector2(153,-129)
	hull.collision_layer = 1
	hull.collision_mask = 14
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(110,14)
	shape.shape = rect
	hull.add_child(shape)
	root.add_child(hull)
	crew = Crew.new()
	root.add_child(crew)
	var seats: Array[Vector2] = [Vector2(-24,-13),Vector2(25,-13)]
	if edges: seats.assign([Vector2(-53,-13),Vector2(51,-13)])
	if heavy:
		# Deliberately unsorted: selection must find actual bowmost position.
		seats.assign([Vector2(-39,-13),Vector2(41,-13),Vector2(-14,-13),Vector2(15,-13)])
	crew.setup(hull,seats,_level,heavy)
	_check(crew.aboard() == (4 if heavy else 2) and crew.overboard() == 0,"All fresh seats held")
	for r in crew._riders:
		_check(r.parts.size() == 10 and r.pins.size() == 10,"Body and pin inventory")

func _retire() -> void:
	crew.dispose()
	crew.dispose()
	await physics_frame
	_check(crew.get_child_count() == 0 and crew.aboard() == 0 and crew.overboard() == 0,"Reset clears limbs and joints")
	_check(crew.splash_positions().is_empty(),"Reset clears pending spray")
	crew.queue_free()
	hull.queue_free()
	await physics_frame

func _hip_error() -> float:
	var peak := 0.0
	for r in crew._riders:
		if r.seat != null:
			var pivot := r.seat.position
			var expected := hull.to_global(pivot - Vector2(200,40 if not hull.freeze else 200))
			peak = maxf(peak,r.vest.to_global(Vector2(0,5.5)).distance_to(expected))
	return peak

func _level_deck() -> void:
	_build(false)
	var idle_error := 0.0
	var idle_motion := 0.0
	var splash := 0
	for t in range(300):
		crew.tick(DT,t >= 155 and t < 235)
		crew.float_time(0.0)
		if t == 120: crew.impact(0.65)
		if t == 158: crew.impact(1.30)
		if t == 235:
			_check(crew.aboard() == 2,"Calm, mild strike and braced strike keep both seats")
			crew.impact(1.10)
			_check(crew.aboard() == 1 and crew.overboard() == 1,"Unbraced strike loses only the bow seat")
		if t == 245:
			crew.impact(1.30)
			_check(crew.aboard() == 0 and crew.overboard() == 2,"Both restraints can let go")
		await physics_frame
		if t >= 80 and t < 120:
			idle_error = maxf(idle_error,_hip_error())
			for r in crew._riders:
				idle_motion = maxf(idle_motion,absf(r.vest.angular_velocity))
		splash += crew.splash_positions().size()
	_check(idle_error < 0.10 and idle_motion < 0.1,"Held seats remain still")
	_check(splash == 0,"Release over deck is distinct from water entry")
	print("CAST deck idle ",idle_error," motion ",idle_motion," splashes ",splash)
	await _retire()

func _entry() -> void:
	_build(false,true)
	var splashes := 0
	var last_second := PackedVector2Array()
	for t in range(600):
		crew.tick(DT,false)
		crew.float_time(0.0)
		if t == 120: crew.impact(1.75)
		await physics_frame
		splashes += crew.splash_positions().size()
		if t == 539:
			for r in crew._riders: last_second.append(r.vest.global_position)
	_check(crew.overboard() == 2 and splashes == 2,"First water entry is reported once per loose rider")
	for r in crew._riders:
		print("CAST water ",r.vest.global_position," head ",r.face.global_position," velocity ",r.vest.linear_velocity," omega ",r.vest.angular_velocity)
		_check(absf(r.vest.global_position.y-LEVEL) < 3.0,"Jacket returns to surface")
		_check(r.face.global_position.y < LEVEL-2,"Jacket supports head")
		# Sample delivered pose, not the solver's gravity-offset velocity.
		var distance := r.vest.global_position.distance_to(last_second[r.vest.costume])
		print("CAST final 60-tick travel ",distance)
		_check(distance < 1.0,"Settled jacket stays within one unit over the last second")
	await _retire()

func _momentum_x() -> float:
	var total := hull.linear_velocity.x*hull.mass
	for r in crew._riders:
		for part in r.parts: total += part.linear_velocity.x*part.mass
	return total

func _flight(braced: bool, duplicate: bool) -> PackedVector2Array:
	_build(true)
	var lift := 0.0
	var slip := 0.0
	var bow := -1
	var stern := -1
	var first_px := _momentum_x()
	var peak := 0.0
	for step in range(1,81):
		crew.tick(DT,braced)
		crew.float_time(step*DT)
		if crew.aboard() == 1 and bow < 0: bow = step
		if crew.aboard() == 0 and stern < 0:
			stern = step
		await physics_frame
		slip = maxf(slip,_hip_error())
		for r in crew._riders:
			for p in r.parts: peak = maxf(peak,absf(p.angular_velocity))
		if step == 34:
			var rider = crew._riders[0]
			lift = rider.vest.global_position.y - rider.parts[9].global_position.y
	var residual := _momentum_x() - first_px
	_check(bow == -1 and stern == -1 and crew.aboard()==2,"More than one second aloft never releases a seat, braced or not")
	_check(slip < 0.40,"No seat drift before release")
	_check(peak < 70.0,"No high-rate joint spin")
	_check(absf(residual) < 0.25,"No unexplained horizontal impulse")
	# A single limb can be moving backwards relative to its own centre.
	var bow_momentum := 0.0
	var bow_mass := 0.0
	for part in crew._riders[1].parts:
		bow_momentum += part.linear_velocity.x * part.mass
		bow_mass += part.mass
	print("CAST bow centre velocity ",bow_momentum/bow_mass)
	_check(bow_momentum / bow_mass > 150,"Bow rider inherits forward travel")
	if not braced: _check(lift > 2.0,"Hands lift before the restraint gives way")
	print("CAST velocity ",crew._riders[1].vest.linear_velocity," head ",crew._riders[1].face.linear_velocity)
	print("CAST flight brace ",braced," lift ",lift," residual px ",residual," peak omega ",peak," hip error ",slip," losses ",bow,"/",stern)
	crew.impact(0.70,4.0)
	_check(crew.aboard()==2,"Long airtime cannot convert a gentle landing into a wipeout")
	crew.impact(2.0,1.0)
	_check(crew.aboard()==0,"A genuinely hard landing can still eject both")
	if duplicate:
		crew.float_time(4.0)
		crew.impact(2.0,4.0)
		crew.release_all()
	await physics_frame
	var sample := PackedVector2Array()
	for r in crew._riders:
		for p in r.parts:
			sample.append(p.global_position)
			sample.append(p.linear_velocity)
	await _retire()
	return sample

func _landing_thresholds() -> void:
	_build(false)
	crew.tick(DT,false)
	crew.impact(0.97,0.0)
	_check(crew.aboard()==2,"Short landing at 0.97 remains below the stock bow threshold")
	crew.impact(0.97,1.3)
	_check(crew.aboard()==1 and crew._riders[0].seat!=null,"Same landing after long airtime only ejects the unbraced bow")
	await _retire()
	_build(false)
	crew.tick(DT,true)
	crew.impact(0.97,1.3)
	_check(crew.aboard()==2,"Bracing still protects both on the same landing")
	await _retire()
	_build(false,false,true)
	crew.tick(DT,false)
	crew.float_time(12.0)
	_check(crew.aboard()==4,"No automatic bow release on a four-seat boat")
	crew.impact(0.86,0.0)
	_check(crew.aboard()==4,"Four-seat fore passenger still holds on a moderate short landing")
	crew.impact(0.86,1.3)
	_check(crew.aboard()==3 and crew._riders[1].seat==null and crew._riders[3].seat!=null,"Only the actual bowmost rider is exposed on a marginal four-seat landing")
	await _retire()

func _breakaway_fixture() -> void:
	_build(false)
	var hit := Vector2.ZERO
	_check(crew.shatter_robot(1,3,hit,60.0).is_empty(),"Seated robots cannot break apart")
	crew.release_all()
	var rider = crew._riders[1]
	var ids: Array[int] = []
	for body in rider.parts: ids.append(body.get_instance_id())
	var opened := crew.shatter_robot(1,0,hit,60.0)
	_check(not opened.is_empty() and opened.part_ids==ids and ids.size()==10,"Core hit preserves the ten original bodies without substitution")
	_check(rider.parents.is_empty() and rider.pins.is_empty() and int(opened.pins_before)==9 and rider.cables.size()==9,
		"All nine hard pins become cables")
	var full := true
	for body in rider.parts:
		full = full and body.detached and body.collision_layer==1024 and body.collision_mask==2
	_check(full and not crew._riders[0].root_broken,"The struck robot is isolated, other rider remains intact")
	_check(rider.cables.filter(func(c: Dictionary) -> bool: return bool(c.core)).size()==2,
		"Head and lower assembly share the continuous cable through the chassis")
	_check(crew.shatter_robot(1,3,hit,60.0).is_empty() and crew.aboard()==0,
		"Duplicate contacts do not re-shatter the robot or modify custody")
	await _retire()

func _begin() -> void:
	_check(Engine.physics_ticks_per_second == 60,"Requires the inlet 60 Hz clock")
	await _level_deck()
	await _entry()
	await _landing_thresholds()
	await _breakaway_fixture()
	var clean := await _flight(false,false)
	var duplicate := await _flight(false,true)
	_check(clean == duplicate,"Repeated release commands leave the same body positions and velocities")
	await _flight(true,false)
	print("CAST checks ",checks," failures ",failures)
	quit(0 if failures == 0 else 1)
