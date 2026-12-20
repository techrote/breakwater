extends SceneTree
const Run := preload("res://scripts/inlet/crossing.gd")
const HarnessRoute := 5
const Rescue := 2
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

func start_at(stage: Run, delta_y: float) -> void:
	var hull := stage.hull
	hull.position.y = stage.sea.height(hull.position.x) + delta_y
	hull.rotation = 0.0
	hull.linear_velocity = Vector2.ZERO
	hull.angular_velocity = 0.0

func _run() -> void:
	for craft in [0, 1]:
		var other := fixture(craft)
		await physics_frame
		start_at(other,6.0)
		for i in 45:
			other.step(0.0,0.0,true,true,false)
			if other.hull.stern_boost_ready: break
			await physics_frame
		other.step(0.0,0.0,true,true,true)
		expect(other.hull.stern_boost_count == 1, "eligible hull %d did not boost" % craft)
		other.queue_free()
		await process_frame

	var dry := fixture()
	await physics_frame
	start_at(dry,-50.0)
	dry.step(0.0,0.0,true,true,true)
	expect(not dry.hull.stern_supported and dry.hull.stern_boost_count == 0,
		"dry boost fired")
	var dry_landed := false
	for i in 200:
		await physics_frame
		dry.step(0.0,0.0,true,true,true)
		dry_landed = dry_landed or dry.hull.stern_supported
		if dry.done != "": break
	expect(dry_landed, "dry fixture never landed to exercise rejection across rewet")
	expect(dry.hull.stern_boost_count == 0, "dry held boost was queued through landing")
	dry.queue_free()
	await process_frame

	var stage := fixture()
	await physics_frame
	start_at(stage, 6.0)
	for i in 45:
		stage.step(0.0,0.0,true,true,false)
		if stage.hull.stern_boost_ready: break
		await physics_frame
	expect(stage.hull.stern_supported and stage.hull.stern_boost_ready,
		"wet test fixture did not warm up and become supported")
	await physics_frame
	var x0 := stage.hull.position.x
	stage.step(0.0,0.0,true,true,true)
	expect(stage.hull.stern_boost_count == 1 and stage.hull.stern_boost_time > 0,
		"supported tap did not launch and start cooldown")
	var max_speed := 0.0
	var supported_again := false
	var wet_during_hold := false
	for i in 180:
		await physics_frame
		stage.step(0.0,0.0,true,true,true)
		max_speed = maxf(max_speed, stage.hull.linear_velocity.x)
		supported_again = supported_again or (i > 20 and stage.hull.stern_supported)
		wet_during_hold = wet_during_hold or stage.hull.stern_boost_ready
		if stage.done != "": break
	expect(stage.hull.stern_boost_count == 1, "held key started more than one pulse")
	expect(max_speed > 10.0 and stage.hull.position.x > x0, "wet level pulse produced no forward acceleration")
	expect(stage.hull.stern_boost_time <= 0.0,
		"cooldown did not elapse after the configured window")
	expect(supported_again and stage.crew.aboard() == 2, "supported level run did not settle with both held")
	await physics_frame
	stage.step(0.0,0.0,true,true,false)
	for i in 120:
		if stage.hull.stern_boost_ready: break
		await physics_frame
		stage.step(0.0,0.0,true,true,false)
	expect(stage.hull.stern_boost_ready, "clean settled hull never rearmed after released input")
	await physics_frame
	stage.step(0.0,0.0,true,true,true)
	expect(stage.hull.stern_boost_count == 2, "fresh eligible press did not retrigger")
	print("BOOST ACCEPTANCE ", checks, " checks ", failures, " failures; level max vx=", max_speed,
		" ready during hold=",wet_during_hold, " crew=", stage.crew.aboard())
	stage.queue_free()
	await process_frame
	quit(int(failures > 0))
