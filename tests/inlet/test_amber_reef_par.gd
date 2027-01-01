extends SceneTree
## Native route proof: no teleport, no debug controls and no tuning changes.
const Game := preload("res://breakwater.tscn")
const Sea := preload("res://scripts/inlet/swell.gd")
const SLOT := "user://inlet-times.cfg"
const EASE_X := 1260.0
const BACK_ON_POWER_X := 1670.0
const JET_AFTER_X := 1880.0
var held := {}
var checks := 0
var failures := 0

func _initialize() -> void:
	run_all.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func key(code: Key, pressed: bool) -> void:
	if held.get(code,false)==pressed: return
	held[code]=pressed
	var event := InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	key(code,true)
	key(code,false)

func arm(boat: int, policy: String) -> Dictionary:
	var game := Game.instantiate()
	root.add_child(game)
	game.sound.set_muted(true)
	await physics_frame
	tap(KEY_E)
	tap(KEY_6)
	for n in boat:
		tap(KEY_TAB)
	tap(KEY_ENTER)
	var run: Node = game.run
	var hull: RigidBody2D = run.hull
	check(game.route==Sea.MOORING_ROUTE and not game.menu and game.boat==boat and game._ranked_origin()
		and run.tick==0 and run.crew.aboard()==2 and run.hazards==null, "Fresh ordinary two-crew ranked reef")
	var boosts: Array = []
	var seen := 0
	var jet_since := -1
	var reef_entered := false
	var reef_exited := false
	var reef_braced := true
	var prefix := HashingContext.new()
	prefix.start(HashingContext.HASH_SHA256)
	key(KEY_W,true)
	key(KEY_SPACE,true)
	for i in 2600:
		if not run.done.is_empty(): break
		var x := hull.position.x
		var in_reef := x>=EASE_X and x<Sea.REEF_LEE
		if x<JET_AFTER_X:
			prefix.update(var_to_bytes([run.tick,hull.position,hull.linear_velocity,hull.rotation,hull.angular_velocity,run.crew.aboard()]))
		if in_reef:
			reef_entered=true
			reef_braced=reef_braced and run.braced
		if x>=Sea.REEF_LEE: reef_exited=true
		key(KEY_CTRL,x>=EASE_X and x<BACK_ON_POWER_X)
		var eligible_zone := (policy!="no jet" and x>=JET_AFTER_X) or (policy=="outside reef" and x<950.0)
		if eligible_zone and jet_since<0: jet_since=run.tick
		key(KEY_SHIFT,eligible_zone and (run.tick-jet_since)%90<15)
		await physics_frame
		if int(hull.get("stern_boost_count"))>seen:
			seen=int(hull.get("stern_boost_count"))
			boosts.append({"tick":run.tick,"x":roundf(hull.position.x*10.0)/10.0})
	for code in [KEY_W,KEY_SPACE,KEY_CTRL,KEY_SHIFT]:
		key(code,false)
	var row := {
		"boat":boat,"policy":policy,"tick":run.tick,"seconds":float(run.tick)/60.0,
		"crew":run.crew.aboard(),"stars":run.stars,"outcome":run.done,
		"eligible":game._eligible_for_best(),"loss":run.loss_cause,
		"boosts":boosts,"throws":game.salvage.throw_count,"pre_jet_trace":prefix.finish().hex_encode(),
	}
	check(reef_entered and reef_exited and reef_braced, "Traversed the whole reef braced")
	check(run.done!="" and row.throws==0, "Native run settled without throws")
	check(row.eligible==(row.outcome=="HOME" and row.crew==2), "Record eligibility agrees with rescue")
	check((boosts.is_empty())==(policy=="no jet"), "Jet plan actually reached the hull")
	for burn in boosts:
		check(burn.x>Sea.REEF_LEE or (policy=="outside reef" and burn.x<EASE_X), "No ignition on the reef")
	print("REEF PAR ",JSON.stringify(row))
	game.queue_free()
	await process_frame
	await physics_frame
	return row

func run_all() -> void:
	if "--isolated-reef-par" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	var passes := 0
	var par := int(Sea.PAR[Sea.MOORING_ROUTE]*60.0)
	check(par==1680,"The existing 28-second par stays unchanged")
	for boat in [0,2]:
		var rows := {}
		for policy in ["no jet","after reef","outside reef"]:
			var row := await arm(boat,policy)
			rows[policy]=row
			if row.stars==3 and row.eligible and row.tick<=par: passes+=1
		var baseline: Dictionary = rows["no jet"]
		var late: Dictionary = rows["after reef"]
		check(baseline.pre_jet_trace==late.pre_jet_trace,
			"Baseline and late jet used the exact same trajectory through the reef")
		if boat==0:
			check(baseline.outcome=="HOME" and baseline.eligible and baseline.tick>par,
				"Inlet Runner comparison keeps both crew without reaching par")
			check(late.outcome=="HOME" and late.eligible and late.crew==2 and late.stars==3 and late.tick<=par,
				"Inlet Runner reaches par using only post-reef jets and retains both crew")
	print("REEF PAR CHECKS ",checks-failures,"/",checks," under_par_clean ",passes)
	quit(int(failures>0))
