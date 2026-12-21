extends SceneTree

# Lifecycle/record boundary test only. Injected HOME is an adversarial witness;
# this test makes no claim to have driven or completed the trial physically.
const Game := preload("res://breakwater.tscn")
const Sea := preload("res://scripts/inlet/swell.gd")
const SLOT := "user://inlet-times.cfg"
const TRIAL_ROUTE := 2
const TRIAL_BOAT := 3
const NORMAL_BOAT := 2
const PRIOR_ROUTE := 9
const PRIOR_BOAT := 1
const MODE := 3
const SPLITS := [601, 1202, 1803]
var failures := 0
var checks := 0

func _initialize() -> void:
	run_test.call_deferred()

func expect(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(note)

func press(game: Node, key: int) -> void:
	var input := InputEventKey.new()
	input.keycode = key
	input.physical_keycode = key
	input.pressed = true
	input.echo = false
	game._unhandled_input(input)

func dock_flags(game: Node) -> Array:
	return [game.sandbox_torque, game.sandbox_recharge, game.sandbox_duration, game.sandbox_dive]

func verify_trial(game: Node, expected_flags: Array) -> void:
	expect(game.outer_bar_run and not game.menu and game.route == TRIAL_ROUTE and game.boat == TRIAL_BOAT,
		"dock Y must start Outer Bar at the pinned route and fourth craft")
	expect(game.run.hull.craft == TRIAL_BOAT and game.run.tick == 0 and game.run.split == 0,
		"fresh Outer Bar must start with Heavy Barge at the beginning")
	expect(not game.sandbox_run and not game.practice_run and not game.demo_run and not game.dive_survey_run,
		"Outer Bar must remain distinct from the Lab, practice, demo and survey")
	expect(not game.run.hull.helm.sandbox_torque and not game.run.hull.sandbox_recharge
		and not game.run.hull.sandbox_duration and not game.run.hull.sandbox_dive,
		"dock Lab options leaked into Outer Bar hull controls")
	expect(dock_flags(game) == expected_flags, "Outer Bar modified dock Lab preferences")
	expect(game._reference_splits.is_empty(), "Outer Bar consumed ranked split comparisons")

func seed_records() -> PackedByteArray:
	var cfg := ConfigFile.new()
	for craft in [NORMAL_BOAT, TRIAL_BOAT]:
		var k := "%d_%d_%d" % [TRIAL_ROUTE, craft, MODE]
		cfg.set_value("solo_rides_v1",k,99.0)
		cfg.set_value("solo_splits_v1",k,SPLITS.duplicate())
	cfg.set_value("course_clearances_v1",str(TRIAL_ROUTE),1)
	if cfg.save(SLOT) != OK:
		return PackedByteArray()
	return FileAccess.get_file_as_bytes(SLOT)

func inject_home(game: Node) -> void:
	game.run.done = "HOME"
	game.run.tick = 120
	game.run.stars = 3
	game.run.split_ticks.assign([20, 60, 100])

func run_test() -> void:
	if "--isolated-outer-bar-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		push_error("Outer Bar test needs explicit --isolated-outer-bar-profile and a fresh user profile; no records changed")
		quit(2)
		return
	var seed := seed_records()
	if seed.is_empty():
		push_error("Empty scratch sentinel file")
		quit(2)
		return
	var game := Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.muted = true
	game.sound.set_muted(true)
	game.route = PRIOR_ROUTE
	game.boat = PRIOR_BOAT
	game.mode = MODE
	game.practice_slot = 3
	var stock := Sea.new(TRIAL_ROUTE)

	# These are deliberately enabled dock preferences, not trial allowances.
	for key in [KEY_K, KEY_J, KEY_L, KEY_U]:
		press(game,key)
	var lab_on := [true,true,true,true]
	expect(dock_flags(game) == lab_on, "starting Lab preference fixture not live")
	press(game,KEY_Y)
	if not game.outer_bar_run:
		expect(false,"production raw Y input did not enter Outer Bar")
		quit(1)
		return
	verify_trial(game,lab_on)
	var trial_peak := 0.0
	var stock_peak := 0.0
	var changed := false
	for x in range(600,3601,100):
		for t in [0.0,0.75,1.5,3.0]:
			var trial_height: float = game.run.sea.sample(float(x),t)
			var stock_height: float = stock.sample(float(x),t)
			changed = changed or not is_equal_approx(trial_height,stock_height)
			trial_peak = maxf(trial_peak,absf(trial_height-Sea.LEVEL))
			stock_peak = maxf(stock_peak,absf(stock_height-Sea.LEVEL))
	expect(changed and trial_peak > stock_peak,"trial water samples did not increase peak swell relative to stock route")

	# Retry while paused has priority in the actual input handler.
	var active: Node = game.run
	press(game,KEY_P)
	expect(game.frozen,"the unranked trial could not pause normally")
	press(game,KEY_R)
	expect(not game.frozen and game.run != active,"paused R must rebuild an unpaused trial")
	verify_trial(game,lab_on)

	# This intentionally bypasses finish conditions to probe record defence.
	inject_home(game)
	expect(not game._eligible_for_best(),"injected trial HOME became eligible for ranked PB")
	game._end()
	expect(FileAccess.get_file_as_bytes(SLOT) == seed and game.clearance(TRIAL_ROUTE) == 1,
		"injected trial HOME changed PB, split or clearance records")
	active = game.run
	press(game,KEY_N)
	expect(game.run == active and game.outer_bar_run and game.route == TRIAL_ROUTE and not game.menu,
		"direct N advanced the campaign from trial results")
	press(game,KEY_ENTER)
	expect(game.run != active,"results Enter did not retry")
	verify_trial(game,lab_on)
	inject_home(game)
	press(game,KEY_TAB)
	expect(game.menu and not game.outer_bar_run and game.route == PRIOR_ROUTE and game.boat == PRIOR_BOAT,
		"results Tab did not restore stock dock selection")
	expect(game.mode == MODE and game.practice_slot == 3 and dock_flags(game) == lab_on,
		"trial modified ordinary dock configuration")
	press(game,KEY_Y)
	verify_trial(game,lab_on)
	press(game,KEY_ESCAPE)
	expect(game.menu and not game.outer_bar_run and game.route == PRIOR_ROUTE and game.boat == PRIOR_BOAT,
		"active Escape did not restore stock dock selection")

	# Ordinary dock hull cycle must not offer the special fourth craft.
	game.boat = NORMAL_BOAT
	press(game,KEY_TAB)
	expect(game.boat == 0,"ordinary dock hull cycle exposed Heavy Barge")
	for key in [KEY_K, KEY_J, KEY_L, KEY_U]:
		press(game,key)
	expect(dock_flags(game) == [false,false,false,false],"Lab fixture did not switch back off")
	game.route = TRIAL_ROUTE
	game.boat = NORMAL_BOAT
	press(game,KEY_B)
	expect(game.practice_run and not game.outer_bar_run and game.run.split == 3,
		"normal practice lost its independent quarter-marker setting")
	press(game,KEY_ESCAPE)
	press(game,KEY_ENTER)
	expect(not game.outer_bar_run and not game.sandbox_run and not game.practice_run and not game.menu
		and game.run.hull.craft == NORMAL_BOAT and game.run.split == 0,
		"clean ordinary Enter did not restore a stock ranked run")
	expect(is_equal_approx(game.run.sea.sample(1200.0,1.5), stock.sample(1200.0,1.5)),
		"stock sea inherited the trial swell")
	expect(game._reference_splits == SPLITS,"stock ranked run lost reference splits")
	expect(FileAccess.get_file_as_bytes(SLOT) == seed,"lifecycle changed record bytes before ranked positive control")

	# Injected clean ordinary HOME is a positive control for the same boundary,
	# not a claim of a played victory.
	inject_home(game)
	expect(game._eligible_for_best(),"ordinary clean HOME lost record eligibility")
	game._end()
	var verified := ConfigFile.new()
	expect(verified.load(SLOT) == OK,"ranked positive did not leave a readable record file")
	var normal_key := "%d_%d_%d" % [TRIAL_ROUTE,NORMAL_BOAT,MODE]
	var trial_key := "%d_%d_%d" % [TRIAL_ROUTE,TRIAL_BOAT,MODE]
	expect(verified.get_value("solo_rides_v1",normal_key,0.0) == 2.0
		and verified.get_value("solo_splits_v1",normal_key,[]) == [20,60,100]
		and verified.get_value("course_clearances_v1",str(TRIAL_ROUTE),0) == 3,
		"ordinary ranked positive should update PB, split and clearance")
	expect(verified.get_value("solo_rides_v1",trial_key,0.0) == 99.0
		and verified.get_value("solo_splits_v1",trial_key,[]) == SPLITS,
		"ranked save unexpectedly mutated trial-key decoys")
	print("OUTER BAR LIFECYCLE ",checks," CHECKS ",failures," FAILURES ",
		JSON.stringify({"trial_peak":trial_peak,"stock_peak":stock_peak,"home":"injected scoring boundary only"}))
	game.queue_free()
	await process_frame
	quit(int(failures > 0))
