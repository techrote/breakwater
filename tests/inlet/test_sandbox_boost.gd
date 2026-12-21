extends SceneTree
const Game := preload("res://breakwater.tscn")
const Hull := preload("res://scripts/inlet/hull.gd")
const Helm := preload("res://scripts/inlet/helm.gd")
const Sea := preload("res://scripts/inlet/swell.gd")
const FLAGS := [&"sandbox_torque",&"sandbox_recharge",&"sandbox_duration",&"sandbox_dive"]
const KEYS := [KEY_K,KEY_J,KEY_L,KEY_U]
const DT := 1.0/60.0
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func air_hull(ocean: Sea, mode: StringName) -> Hull:
	ocean.update(0.0,138.0)
	var b := Hull.new()
	b.setup(2)
	if mode != &"": b.set(mode,true)
	b.position = Vector2(138.0,ocean.height(138.0)-1300.0)
	root.add_child(b)
	return b

func ignition(mode: StringName, dive: bool, hold: bool) -> Dictionary:
	var ocean := Sea.new(5)
	var b := air_hull(ocean,mode)
	await physics_frame
	var initial_vy := b.linear_velocity.y
	b.sail(ocean,DT,0.0,0.0,true,true,dive)
	var diving: bool = b.stern_boost_diving
	var active := 0
	var vy := 0.0
	var early_ready := false
	for i in 132:
		await physics_frame
		if b.stern_boost_time > 0.0: active += 1
		if i == 11: vy = b.linear_velocity.y-initial_vy
		if i == 30: early_ready = b.stern_boost_ready
		b.sail(ocean,DT,0.0,0.0,true,hold,dive)
	var before := b.stern_boost_count
	var fully_airborne := not b.stern_supported
	b.sail(ocean,DT,0.0,0.0,true,false,false)
	await physics_frame
	b.sail(ocean,DT,0.0,0.0,true,true,false)
	var out := {"active":active,"vy":vy,"diving":diving,"before":before,
		"after":b.stern_boost_count,"air":fully_airborne,"early_ready":early_ready}
	b.queue_free()
	await process_frame
	return out

func _run() -> void:
	var neutral := Helm.new()
	neutral.rescue_pitch_curve = true
	var lab := Helm.new()
	lab.rescue_pitch_curve = true
	lab.sandbox_torque = true
	expect(neutral.input(1.0,deg_to_rad(89.0),1.0,DT)<0.1,
		"stock outward authority no longer capped")
	expect(is_equal_approx(lab.input(1.0,deg_to_rad(89.0),1.0,DT),1.0)
		and is_equal_approx(lab.input(-0.5,deg_to_rad(-89.0),1.0,DT),-0.5)
		and is_zero_approx(lab.input(0.0,deg_to_rad(89.0),1.0,DT)),
		"torque bypass must be direct, signed, and not auto-right")

	var stock: Dictionary = await ignition(&"",true,true)
	var recharge: Dictionary = await ignition(&"sandbox_recharge",false,true)
	var duration: Dictionary = await ignition(&"sandbox_duration",false,true)
	var released: Dictionary = await ignition(&"sandbox_duration",false,false)
	var dive: Dictionary = await ignition(&"sandbox_dive",true,true)
	var ordinary: Dictionary = await ignition(&"sandbox_dive",false,true)
	expect(stock.air and stock.active>=10 and stock.active<=17 and stock.before==1 and stock.after==2
		and not stock.diving and stock.vy<0.0 and not stock.early_ready, "default must retain finite/upward rocket, no early airborne rearm or dive")
	expect(recharge.air and recharge.before==1 and recharge.after==2 and recharge.active==stock.active
		and not recharge.diving and recharge.early_ready, "air recharge should change only when fresh airborne ignition is available")
	expect(duration.air and duration.active>=90 and duration.active<=112 and duration.before==1
		and duration.after==2 and not duration.diving, "duration should extend a held burn but cap and not restart")
	expect(released.active<duration.active and released.after==2, "release should end or limit the extended burn")
	expect(dive.diving and dive.vy>0.0 and dive.active==stock.active and dive.after==2,
		"dive should change actual jet direction only")
	expect(not ordinary.diving and ordinary.vy<0.0 and ordinary.after==2, "F alone should not dive with dive enabled")

	var game := Game.instantiate()
	root.add_child(game)
	game._key(KEY_ENTER)
	game.run.done="HOME"
	expect(game._eligible_for_best() and not game.sandbox_run,"unmodified solo run no longer record eligible")
	for n in FLAGS.size():
		game._key(KEY_ESCAPE)
		for flag in FLAGS: game.set(flag,false)
		game._key(KEYS[n])
		expect(bool(game.get(FLAGS[n])),"dock shortcut did not toggle %s" % FLAGS[n])
		game._key(KEY_ENTER)
		var b: Hull = game.run.hull
		for j in FLAGS.size():
			var actual: bool = b.helm.sandbox_torque if j==0 else bool(b.get(FLAGS[j]))
			expect(actual==(n==j),"flag override crossed into %s" % FLAGS[j])
		expect(game.sandbox_run,"any enabled override must taint the attempt before use")
		game._key(KEYS[n])
		expect(bool(game.get(FLAGS[n])) and game.sandbox_run,
			"shortcut changed the active attempt outside the dock")
		game.set(FLAGS[n],false)
		var pb: float = game.best()
		var medal: int = game.clearance(game.route)
		var splits: Array = game.records.get_value(game.SPLIT_RECORDS,game._record_key(),[]).duplicate()
		game.run.done="HOME"
		game.run.stars=3
		game.run.tick=1
		game.run.split_ticks.clear()
		game.run.split_ticks.append(1)
		expect(not game._eligible_for_best() and game.sandbox_run,"disabling config laundered sandbox attempt")
		game._end()
		expect(game.best()==pb and game.clearance(game.route)==medal
			and game.records.get_value(game.SPLIT_RECORDS,game._record_key(),[])==splits,
			"unranked sandbox run changed PB, split, or medal")
	game._key(KEY_ESCAPE)
	game._key(KEY_ENTER)
	game.run.done="HOME"
	expect(game._eligible_for_best() and not game.sandbox_run,"fresh clean attempt inherited old sandbox exposure")
	game.queue_free()
	await process_frame
	print("SANDBOX CHECKS ",checks," FAILURES ",failures," STOCK ",stock," RECHARGE ",recharge,
		" DURATION ",duration," RELEASED ",released," DIVE ",dive," ORDINARY ",ordinary)
	quit(int(failures>0))
