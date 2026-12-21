extends SceneTree
const Run := preload("res://scripts/inlet/crossing.gd")
const HarnessRoute := 5
const Rescue := 2
const Hull := preload("res://scripts/inlet/hull.gd")
const Sea := preload("res://scripts/inlet/swell.gd")
const Hazard := preload("res://scripts/inlet/hazards.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func fixture(craft := Rescue) -> Run:
	var stage := Run.new()
	root.add_child(stage)
	stage.prepare(HarnessRoute,craft)
	return stage

func start_at(stage: Run, depth: float) -> void:
	var hull := stage.hull
	hull.position.y = stage.sea.height(hull.position.x) + depth
	hull.rotation = 0.0
	hull.linear_velocity = Vector2.ZERO
	hull.angular_velocity = 0.0

func _run() -> void:
	if OS.get_cmdline_user_args().has("--native-swat"):
		await _native_swat()
		return
	for craft in [0, 1]:
		var other := fixture(craft)
		await physics_frame
		start_at(other, -60.0)
		other.step(0.0,0.0,true,true,true)
		expect(other.hull.stern_boost_count == 1 and not other.hull.stern_supported,
			"fresh hull %d did not start its rocket in air" % craft)
		other.queue_free()
		await process_frame

	var ocean := Sea.new(HarnessRoute)
	ocean.update(0.0,Run.START)
	var dry := Hull.new()
	dry.setup(Rescue)
	dry.position = Vector2(Run.START,ocean.height(Run.START) - 650.0)
	root.add_child(dry)
	await physics_frame
	var initial_x := dry.position.x
	dry.sail(ocean,1.0/60.0,0.0,0.0,true,true)
	expect(not dry.stern_supported and dry.stern_boost_count == 1
		and dry.stern_boost_time > 0.0, "fresh airborne rocket failed to ignite")
	var later_acceleration := 0
	var burning_samples := 0
	var prev_vx := dry.linear_velocity.x
	for i in 22:
		await physics_frame
		var vx := dry.linear_velocity.x
		if dry.stern_boost_time > 0.0 and not dry.stern_supported:
			burning_samples += 1
			if i >= 3 and vx > prev_vx + 0.5: later_acceleration += 1
		prev_vx = vx
		dry.sail(ocean,1.0/60.0,0.0,0.0,true,true)
	expect(burning_samples >= 8 and burning_samples <= 18 and later_acceleration >= 5,
		"rocket was not a bounded multi-tick force in air")
	expect(dry.position.x > initial_x and dry.stern_boost_time <= 0.0,
		"rocket did not move the hull or failed to end")
	# Reject one early edge, then hold it across the whole remaining timer.
	await physics_frame
	dry.sail(ocean,1.0/60.0,0.0,0.0,true,false)
	await physics_frame
	dry.sail(ocean,1.0/60.0,0.0,0.0,true,true)
	expect(not dry.stern_boost_ready and dry.stern_boost_count == 1, "early airborne edge bypassed timer")
	var rearm_ticks := 0
	while not dry.stern_boost_ready and rearm_ticks < 80:
		await physics_frame
		rearm_ticks += 1
		dry.sail(ocean,1.0/60.0,0.0,0.0,true,true)
	expect(not dry.stern_supported and dry.stern_boost_ready and rearm_ticks in [40,41,42,43],
		"air charge did not return on the 1.10s timer; remaining ticks %d" % rearm_ticks)
	expect(dry.stern_boost_count == 1, "held early edge was queued through recharge")
	await physics_frame
	dry.sail(ocean,1.0/60.0,0.0,0.0,true,false)
	await physics_frame
	dry.sail(ocean,1.0/60.0,0.0,0.0,true,true)
	expect(dry.stern_boost_count == 2 and dry.stern_boost_time > 0.0 and not dry.stern_supported,
		"fresh airborne edge failed after the recharge timer")
	var post_burn_dvx := dry.linear_velocity.x
	print("RECHARGE AIR remaining_wait_ticks=",rearm_ticks," relights=",dry.stern_boost_count,
		" first_burn_post_vx=",post_burn_dvx)
	dry.queue_free()
	await process_frame

	var wet := fixture()
	await physics_frame
	start_at(wet,6.0)
	wet.step(0.0,0.0,true,true,false)
	expect(wet.hull.stern_supported, "water launch fixture is not supported")
	await physics_frame
	wet.step(0.0,0.0,true,true,true)
	expect(wet.hull.stern_boost_count == 1, "water launch failed to ignite")
	var max_height := 0.0
	var dry_during_burn := false
	var continued_dry_acceleration := 0
	var genuine_landing := false
	var dry_ticks := 0
	var prev := wet.hull.linear_velocity.x
	for i in 220:
		await physics_frame
		var vx := wet.hull.linear_velocity.x
		wet.step(0.0,0.0,true,true,true)
		var altitude := wet.sea.height(wet.hull.position.x) - wet.hull.position.y
		max_height = maxf(max_height,altitude)
		if not wet.hull.stern_supported and wet.hull.wet < 0.05:
			dry_ticks += 1
			if wet.hull.stern_boost_time > 0.0:
				dry_during_burn = true
				if vx > prev + 0.5: continued_dry_acceleration += 1
		if dry_ticks >= 3 and wet.hull.stern_supported:
			genuine_landing = true
		prev = vx
		if genuine_landing and wet.hull.stern_boost_ready: break
		if wet.done != "": break
	expect(dry_ticks >= 3 and max_height > 8.0, "water launch did not clear the surface")
	expect(genuine_landing and wet.hull.stern_boost_ready and wet.crew.aboard() == 2,
		"rocket did not land and rearm with both passengers")
	expect(wet.hull.stern_boost_count == 1, "held boost repeated after a water landing")
	await physics_frame
	wet.step(0.0,0.0,true,true,false)
	await physics_frame
	wet.step(0.0,0.0,true,true,true)
	expect(wet.hull.stern_boost_count == 2, "fresh press after settling did not relight")
	print("ROCKET ACCEPTANCE ", checks, " checks ", failures, " failures; air burn frames=",burning_samples,
		" rising air speed frames=",later_acceleration," post-exit accel frames=",continued_dry_acceleration,
		" burn while fully dry on water launch=",dry_during_burn," max hull altitude=",max_height," dry frames=",dry_ticks," crew=",wet.crew.aboard())
	wet.queue_free()
	await process_frame
	quit(int(failures > 0))

func _swat_trial(power: float, bow: float, reach: float, allow_boost := true) -> Dictionary:
	var run := Run.new()
	root.add_child(run)
	run.prepare(3, 2, 1)
	var b := run.hull
	var fired := false
	var fire_at := -1
	var nearest := INF
	var encounter_at := -1
	var crest := 0.0
	var launch_velocity := Vector2.ZERO
	var swat_velocity := Vector2.ZERO
	var land_velocity := Vector2.ZERO
	var sent := false
	var recovered := false
	for i in range(1400):
		await physics_frame
		var press := false
		var want := -0.12
		for row: Dictionary in run.hazards.targets():
			var actor: RigidBody2D = row.body
			if int(actor.get("kind")) != Hazard.GULL: continue
			var diff := actor.position - (b.position + Vector2(48.0*b.beam,-8).rotated(b.rotation))
			nearest = minf(nearest, diff.length())
			if not sent and diff.x > 0 and diff.x < reach + 120:
				want = bow
			if not sent and diff.x > 0 and diff.x < reach and b.stern_boost_ready and diff.y < -3:
				press = allow_boost
				fire_at = i
				launch_velocity = b.linear_velocity
			break
		var trim := clampf((want-b.rotation)*3.0-b.angular_velocity*0.4,-1.0,1.0)
		run.step(power, trim, true, true, press)
		if fire_at >= 0:
			sent = true
			crest = maxf(crest,run.sea.height(b.position.x)-b.position.y)
		if run.hazards.swats > 0 and encounter_at < 0:
			encounter_at = i
			swat_velocity = b.linear_velocity
		if encounter_at>=0 and i>encounter_at+6 and b.stern_supported and absf(b.rotation)<0.45:
			recovered = true
			land_velocity = b.linear_velocity
			break
		if run.done != "" or b.position.x > 1600: break
	var out := {"gas":power,"bow":bow,"reach":reach,"tried":fire_at,"boost":b.stern_boost_count,
		"nearest":snappedf(nearest,0.01),"height":snappedf(crest,0.01),"swats":run.hazards.swats,
		"crew":run.crew.aboard(),"recovered":recovered,"encounter":encounter_at,"launch_v":launch_velocity,"swat_v":swat_velocity,"land_v":land_velocity,"tick":run.tick,"x":snappedf(b.position.x,0.01)}
	run.queue_free()
	await process_frame
	return out


func _native_swat() -> void:
	var record: Dictionary = await _swat_trial(0.54,-0.44,190.0)
	expect(record.boost == 1, "stock Fowl witness did not ignite")
	expect(record.swats == 1 and record.encounter > record.tried, "stock Fowl gull was not swatted after ignition")
	expect(record.crew == 2 and record.recovered, "stock swat did not rewet upright with both aboard")
	var control: Dictionary = await _swat_trial(0.54,-0.44,190.0,false)
	expect(control.tried>=0 and control.boost==0 and control.swats==0 and control.crew==2,
		"matched no-boost arm should miss the gull with both passengers still safe")
	print("NATIVE ROCKET SWAT ",record," NEGATIVE ",control,"; failures=",failures)
	quit(int(failures > 0))
