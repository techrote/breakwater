extends RigidBody2D

const Profile := preload("res://scripts/pixelboat_profile.gd")
const Pilot := preload("res://scripts/pixelboat_controller.gd")
const Sea := preload("res://scripts/inlet/swell.gd")
const MODELS := [&"pixelboat_motor", &"pixelboat_skiff", &"pixelboat_rescue", &"pixelboat_barge"]
const NAMES := ["INLET RUNNER", "LIGHT SKIFF", "RESCUE RUNNER", "HEAVY BARGE"]
const KEEL := [Vector2(-56,-7),Vector2(41,-7),Vector2(60,-11),
	Vector2(48,1),Vector2(30,8),Vector2(18,10),Vector2(-48,10),Vector2(-56,6)]
const G := 300.0
const BOOST_COOLDOWN := 1.10
const BOOST_DURATION := 0.24
const BOOST_ACCEL := 1040.0
const LAB_BOOST_ACCEL := 1550.0
var craft: int
var helm := preload("res://scripts/inlet/helm.gd").new()
var pilot := Pilot.new()
var beam := 1.0
var seats: Array[Vector2] = []
var wet := 0.0
var grip := 1.0
var air_time := 0.0
var last_air := 0.0
var impact := 0.0
var landing_force := 0.0 # Actual sampled water entry, without the audiovisual airtime floor.
var landing_airtime := 0.0
var impact_point := Vector2.ZERO
var nose_splash := 0.0
var stern_supported := false
var stern_boost_ready := true
var stern_boost_count := 0
var stern_boost_time := 0.0
var stern_boost_cooldown := 0.0
var _stern_boost_held := false
var sandbox_recharge := false
var sandbox_duration := false
var sandbox_dive := false
var stern_boost_diving := false
# Standard handling for every hull. Flags remain for matched test controls.
var bow_burial_trial := true
var bow_trim_trial := true
var bow_load := 0.0
var stern_reserve := 0.0
var pad_lift_per_weight := 0.0
var nose_down_recovery := 0.0
var bow_recovery_trial := true
var applied_steering_torque := 0.0
var _stern_burn_elapsed := 0.0
var _cooldown := 0.0
var _landing_cooldown := 0.0
var _pads := PackedVector2Array()
var _reference_draft := 0.0

func setup(id: int) -> void:
	craft = id
	var src := Profile.vessel_parameters(MODELS[id])
	beam = float(src.scale.x)
	mass = float(src.mass)*8.0
	inertia = mass * (1100.0 * beam * beam + 31.0)
	gravity_scale = G / float(ProjectSettings.get_setting("physics/2d/default_gravity",980.0))
	angular_damp_mode = DAMP_MODE_REPLACE
	linear_damp_mode = DAMP_MODE_REPLACE
	angular_damp = 0.60
	linear_damp = 0.018
	can_sleep = false
	collision_layer = 1
	collision_mask = 2 | 4 | 8 | 16 | 32
	var solid := CollisionPolygon2D.new()
	solid.build_mode = CollisionPolygon2D.BUILD_SOLIDS
	var verts := PackedVector2Array()
	for v: Vector2 in KEEL: verts.append(v * Vector2(beam,1))
	solid.polygon = verts
	add_child(solid)
	seats = [Vector2(-26*beam,-13), Vector2(24*beam,-13)]
	for i in 13:
		var x := -50.0 + i * 8.5
		_pads.append(Vector2(x*beam,10.0 - 0.0057*pow(maxf(x-14.0,0.0),2.0)))
	var settings := Profile.boat_defaults()
	settings.throttle_slew = 2.25 if id == 0 else 3.0
	settings.steering_torque = float(src.torque)
	settings.brace_damping = 2.0
	settings.thrust_multiplier = [2.35, 2.05, 1.55, 2.7][id]
	# Keep the same pilot slew, 55% reverse and dry-prop rule as the Workshop.
	# Convert its force units below. Only the arcade hull interprets these units.
	var configured := pilot.configure(settings,float(src.thrust))
	assert(configured)
	_reference_draft = [6.8,5.8,6.35,7.1][id]

func outboard_housings() -> Array[int]:
	var result: Array[int] = []
	result.assign([-64,-58] if craft >= 2 else [-62])
	return result

func outboard_rotor_world(housing: int) -> Vector2:
	# The lower hub in the visible motor casing, not the propulsion force
	# anchor inside the stern. Keep propulsion and water grip unchanged.
	return to_global(Vector2((float(housing)+4.5)*beam,9.5))

func sail(sea: Sea, dt: float, gas: float, trim: float, hold: bool, boost := false, dive := false) -> void:
	impact = 0.0
	landing_force = 0.0
	landing_airtime = 0.0
	nose_splash = 0.0
	_cooldown = maxf(0.0, _cooldown - dt)
	_landing_cooldown = maxf(0.0, _landing_cooldown - dt)
	var w := 0.0
	var slam := 0.0
	var aft_support := 0
	var forward := transform.x
	var speed := linear_velocity.dot(forward)
	var planing := smoothstep(40,190,speed)
	var total_weight := mass*G
	bow_load=0.0
	stern_reserve=0.0
	pad_lift_per_weight=0.0
	if bow_burial_trial:
		# Sample the upper bow rather than the keel. Flat running and a lifted bow keep stock lift.
		var tip := to_global(Vector2(47.0*beam,-5.0))
		var tip_depth := tip.y-sea.height(tip.x)
		bow_load = smoothstep(1.0,15.0,tip_depth)*smoothstep(0.015,0.18,rotation)*(1.0-smoothstep(0.70,1.05,rotation))
		var aft := to_global(Vector2(-39.0*beam,-20.0))
		stern_reserve=smoothstep(24.0,104.0,aft.y-sea.height(aft.x))
	helm.reset_contacts()
	for pin: Vector2 in _pads:
		var offset := pin.rotated(rotation)
		var p := position + offset
		var water := sea.height(p.x)
		var depth := p.y - water
		if depth <= 0.0: continue
		var slope := clampf((sea.height(p.x+4)-sea.height(p.x-4))*0.125,-1.0,1.0)
		var v := linear_velocity + Vector2(-offset.y,offset.x)*angular_velocity
		var into := v.y - sea.velocity(p.x) - slope*v.x
		var fraction := smoothstep(0.0,3.4,depth)
		helm.point(offset.x,water-position.y,fraction)
		w += fraction
		var sub := minf(depth,21.0)/_reference_draft
		var planing_lift := planing * (0.34 + pin.x*0.0035) * maxf(forward.x,0.0)
		if bow_burial_trial: planing_lift *= 1.0-smoothstep(6.0,30.0,depth)
		var support := sub
		if bow_load>0.0:
			# Remove hydrostatic lift; keep local velocity damping and planing.
			var fore := smoothstep(-42.0,33.0,pin.x)
			var buried_scale := lerpf(0.15,0.12,fore)
			var reserve_scale := lerpf(0.43,0.34,fore)
			support *= lerpf(1.0,lerpf(buried_scale,reserve_scale,stern_reserve),bow_load)
		var pressure := clampf(support + fraction*(into*0.022 + planing_lift),0.0,7.0)
		pad_lift_per_weight += pressure/float(_pads.size())
		apply_force(Vector2(slope*0.30,-1.0)*pressure*total_weight/float(_pads.size()),offset)
		if pin.x < -18.0 * beam and fraction >= 0.62 and pressure >= 0.20:
			aft_support += 1
		if into > slam:
			slam = into
			impact_point = p
		if pin.x > 30.0:
			nose_splash = maxf(nose_splash,depth + maxf(0.0,into)*0.07)
	var old_wet := wet
	wet = w / _pads.size()
	if wet < 0.055:
		air_time += dt
	else:
		if air_time > 0.06 or (old_wet < 0.32 and slam > 120.0) or slam > 220.0:
			var water_load := maxf(0.0,(slam + maxf(0.0,linear_velocity.y)*0.36)/281.0)
			if _landing_cooldown <= 0 and water_load > 0.28:
				landing_force = water_load
				landing_airtime = air_time
				_landing_cooldown = 0.34
			if _cooldown <= 0:
				last_air = air_time
				impact = maxf(water_load,air_time*0.7)
				if impact > 0.28: _cooldown = 0.34
		air_time = 0.0
	var prop := position + Vector2(-52.0*beam,11.0).rotated(rotation)
	grip = smoothstep(0.0,4.0,prop.y-sea.height(prop.x))
	var demand := helm.input(trim,rotation,beam,dt)
	var pose := wrapf(rotation,-PI,PI)
	nose_down_recovery = smoothstep(0.20,0.50,-pose)*(1.0-smoothstep(1.55,2.15,-pose)) if bow_recovery_trial and trim>0.0 else 0.0
	# A manual correction may not be suppressed by the fitted wave datum.
	nose_down_recovery *= maxf(grip,smoothstep(0.0,3.0,float(aft_support)))
	demand = lerpf(demand,maxf(demand,trim),nose_down_recovery)
	var thrust := pilot.advance({"move":Vector2(demand,-gas),"boat":{"brace":hold}},rotation,
		Vector2(-52.0*beam,6.0),grip,dt,angular_velocity,inertia,speed,mass)
	var drive_scale := 7.5
	apply_central_force(Vector2(thrust.force) * drive_scale)
	# More authority on deliberate nose-down trim, but no target attitude.
	var steering_gain := lerpf(1.0,lerpf(1.78,0.11,smoothstep(0.18,0.56,pose)),smoothstep(0.0,1.0,trim)) if bow_trim_trial else 1.0
	applied_steering_torque = float(thrust.steering_torque)*22.0*lerpf(steering_gain,maxf(2.25,steering_gain),nose_down_recovery)
	apply_torque(float(thrust.propulsion_torque)*drive_scale + applied_steering_torque + float(thrust.brace_torque))
	var drag := (0.0008 + 0.0033 * wet) * (1.15 if hold else 1.0)
	apply_central_force(Vector2(-linear_velocity.x*(0.065*wet + absf(linear_velocity.x)*drag),0.0)*mass)
	apply_torque(-angular_velocity*inertia*wet*0.9)

	_step_stern_boost(dt, boost, aft_support >= 2 and wet >= 0.19, dive)

# Synchronize key state across a new attempt or a context where input is not
# allowed to fire. A held F is not a new press when control resumes.
func sync_stern_boost_input(pressed: bool) -> void:
	_stern_boost_held = pressed

# Charge returns on a timer, independent of whether the hull is in water.
# Ignition still takes a fresh press, even while the timer has expired.
func _step_stern_boost(dt: float, pressed: bool, supported: bool, dive := false) -> void:
	stern_supported = supported
	stern_boost_cooldown = maxf(0.0, stern_boost_cooldown - dt)
	stern_boost_ready = stern_boost_time <= 0.0 and (stern_boost_cooldown <= 0.0 or sandbox_recharge)

	var edge := pressed and not _stern_boost_held
	_stern_boost_held = pressed
	if edge and stern_boost_ready:
		stern_boost_count += 1
		stern_boost_time = BOOST_DURATION
		_stern_burn_elapsed = 0.0
		stern_boost_diving = sandbox_dive and dive
		stern_boost_cooldown = BOOST_COOLDOWN
		stern_boost_ready = false

	if stern_boost_time > 0.0:
		var time_fraction := minf(dt, stern_boost_time) / dt
		# Visible stern is the rear. The fixed nozzle cant lets a level
		# hull hop, and bow-up trim redirects the burn into a steeper climb.
		var cant := deg_to_rad(28.0 if stern_boost_diving else -22.0)
		var axis := Vector2.from_angle(rotation + cant)
		var taper := 1.0 - smoothstep(280.0, 420.0, linear_velocity.dot(axis))
		var mount := Vector2(-48.0 * beam, (-25.5 if stern_boost_diving else 23.0) * beam).rotated(rotation)
		var thrust_accel := LAB_BOOST_ACCEL if sandbox_duration or stern_boost_diving else BOOST_ACCEL
		apply_force(axis * (mass * thrust_accel * time_fraction * taper), mount)
		stern_boost_time = maxf(0.0, stern_boost_time - dt)
		_stern_burn_elapsed += dt * time_fraction
		if sandbox_duration and pressed and stern_boost_time < dt and _stern_burn_elapsed < 1.80:
			stern_boost_time = minf(dt, 1.80 - _stern_burn_elapsed)
	if stern_boost_time <= 0.0:
		stern_boost_diving = false
