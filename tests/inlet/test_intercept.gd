extends SceneTree
## Raw Game lifecycle and a native Fowl Play no-ignition control.
## No actor transforms, hazard counters or game outcome are injected here.
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
const TARGET_ID := 1
const GULL := 1
var checks := 0
var failures := 0
var game: Node
var pressed := {}
var proof := ""
var saved: Array[String] = []
var simple := false

func _initialize() -> void:
	_main.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func key(k: Key, down: bool) -> void:
	if bool(pressed.get(k,false)) == down: return
	pressed[k] = down
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(k: Key) -> void:
	key(k,true)
	key(k,false)

func _fresh_trial() -> void:
	check(game.intercept_run and not game.menu and game.intercept_job!=null,"F4 opens Intercept")
	check(game.route==3 and game.boat==2 and game.run.crew.aboard()==2
		and absf(game.run.hull.position.x-138.0)<2.0,"Native Fowl Play rescue hull and two riders at normal dock")
	check(not game.cargo_run and not game.outer_bar_run and not game.dive_survey_run and not game.demo_run
		and not game.sandbox_run and not game._ranked_origin() and game._reference_splits.is_empty(),
		"Trial is exclusive, non-demo, non-Lab and unranked")
	var hull = game.run.hull
	check(not hull.helm.sandbox_torque and not hull.sandbox_recharge
		and not hull.sandbox_duration and not hull.sandbox_dive,"Dock Lab settings do not change stock Intercept rocket or helm")
	var job = game.intercept_job
	check(game.run.tick==0 and job.ignition_tick<0 and job.swat_tick<0
		and job.recovery_ticks==0 and job.recovery_distance==0 and str(job.outcome).is_empty(),
		"Trial begins with clean evidence and counters")

func _save_frame(label: String) -> void:
	var img := root.get_texture().get_image()
	if not img.is_empty() and img.save_png(proof.path_join(label+".png"))==OK:
		saved.append(label)

func _frame(label: String, active: bool) -> void:
	if active and not proof.is_empty():
		RenderingServer.frame_post_draw.connect(_save_frame.bind(label),CONNECT_ONE_SHOT)

func _drive(boost: bool) -> void:
	# Native Game and raw keyboard only. The same control law/decision
	# arms both runs; negative withholds just the one Shift key edge.
	tap(KEY_F)
	tap(KEY_Z)
	tap(KEY_X)
	await physics_frame
	check(not game.assist and not game.careful_cruise and game.salvage.throw_count==0,
		"Trial uses raw helm, no assist/cruise/salvage shortcut")
	const REACH := 110.0
	var hull: RigidBody2D = game.run.hull
	var windup := false
	var target_seen := false
	var target := RID()
	var launch_attempt := -1
	var swat_capture := false
	var sampled_airborne := false
	var armed := false
	for _i: int in range(1300):
		key(KEY_W,true)
		key(KEY_SPACE,true)
		var want := -0.10
		var offset := Vector2.ZERO
		var live := false
		var lane = game.run.hazards
		for row: Dictionary in lane.targets():
			if int(row.id)!=TARGET_ID or int(row.body.kind)!=GULL: continue
			var bird: RigidBody2D = row.body
			live = true
			target_seen = true
			target = bird.get_rid()
			offset = bird.position - (hull.position + Vector2(48.0*hull.get("beam"),-8).rotated(hull.rotation))
			if not windup and int(bird.get("phase"))==lane.WINDUP:
				windup = true
				_frame("01-native-gull-windup",boost)
			break
		if live and launch_attempt<0 and offset.x>0.0 and offset.x<REACH+115.0:
			want = -0.45
			armed = true
		var spatial_cue := hull.position.x>=1250.0 if simple else armed and live and offset.x<=REACH and offset.x>=-5.0 and offset.y< -3.0
		if launch_attempt<0 and spatial_cue:
			launch_attempt = int(game.run.tick)
			key(KEY_SHIFT,boost)
		elif launch_attempt>=0:
			key(KEY_SHIFT,false)
		var trim := (want-hull.rotation)*3.0 - hull.angular_velocity * 0.45
		key(KEY_A,hull.position.x>=1160.0 and hull.position.x<1330.0 if simple else trim< -0.09)
		key(KEY_D,not simple and trim>0.09)
		await physics_frame
		if int(game.intercept_job.swat_tick)>=0 and not swat_capture:
			swat_capture = true
			sampled_airborne = float(hull.get("air_time"))>0.0 and not bool(hull.get("stern_supported"))
			_frame("02-native-bow-contact",boost)
		if game.run.done!="": break
	for k: Key in [KEY_W,KEY_SPACE,KEY_SHIFT,KEY_A,KEY_D]: key(k,false)
	var job = game.intercept_job
	check(target_seen and windup and launch_attempt>=0,
		"Native Fowl gull ID 1 enters windup and the same launch cue occurs")
	if boost:
		var swat: Dictionary = game.run.hazards.last_bow_swat
		check(game.run.done=="INTERCEPT COMPLETE" and game.run.crew.aboard()==2
			and hull.get("stern_boost_count")==1 and game.run.hazards.swats==1 and sampled_airborne,
			"One real ignition and one airborne native bow contact, both crew recovered")
		check(job.ignition_tick>launch_attempt and job.swat_tick>job.ignition_tick
			and int(swat.get("id",-1))==TARGET_ID and swat.get("rid",RID())==target
			and int(swat.get("tick",-1))==job.swat_tick,
			"Bounded ordered receipt from the same genuine native gull")
		check(job.recovery_ticks>=12 and job.recovery_distance>=12.0
			and bool(hull.get("stern_supported")) and float(hull.get("wet"))>=0.12
			and absf(wrapf(hull.rotation,-PI,PI))<0.45 and hull.linear_velocity.x>=15.0,
			"Stable upright supporting-water recovery while advancing")
		_frame("03-stable-recovery",true)
	else:
		check(hull.get("stern_boost_count")==0 and job.ignition_tick<0
			and game.run.done=="INTERCEPT MISSED" and job.swat_tick<0,
			"Same native cue without Shift cannot score")
	print("INTERCEPT RAW ",JSON.stringify({"boost_arm":boost,"simple":simple,"result":game.run.done,
		"x":hull.position.x,"plan_tick":launch_attempt,"ignition":job.ignition_tick,
		"swat":job.swat_tick,"swats":game.run.hazards.swats,"airborne_at_contact":sampled_airborne,
		"recovery_ticks":job.recovery_ticks,"recovery_px":job.recovery_distance,
		"crew":game.run.crew.aboard(),"tick":game.run.tick,"warning":windup}))
	if boost and not proof.is_empty():
		await create_timer(1.25,true).timeout
		check(float(game._finish_wait)<=0.0,"Terminal results overlay is actually visible")
		_frame("04-results-card",true)
		for _i: int in 15:
			if saved.size()>=4: break
			await process_frame
		check(saved.size()==4,"Actual renderer saved warning, contact, recovery and results")

func _main() -> void:
	if "--isolated-intercept-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		push_error("Use an explicit, empty isolated Intercept profile")
		quit(2)
		return
	simple = "--simple-intercept" in OS.get_cmdline_user_args()
	proof = OS.get_environment("BREAKWATER_PROOF")
	if not proof.is_empty() and DisplayServer.get_name()=="headless":
		push_error("Real rendering required for Intercept proof frames")
		quit(2)
		return
	var cfg := ConfigFile.new()
	cfg.set_value("solo_rides_v1","3_2_3",121.0)
	cfg.set_value("solo_splits_v1","3_2_3",[111,222,333])
	cfg.set_value("course_clearances_v1","3",1)
	check(cfg.save(SLOT)==OK,"Seeded ordinary Fowl campaign records")
	var seeded := FileAccess.get_file_as_bytes(SLOT)
	game = Game.instantiate()
	root.add_child(game)
	await physics_frame
	tap(KEY_5)
	tap(KEY_TAB)
	var old_dock := Vector2i(game.route,game.boat)
	for k: Key in [KEY_K,KEY_J,KEY_L,KEY_U]: tap(k)
	tap(KEY_F4)
	if not game.intercept_run or game.intercept_job==null:
		check(false,"No complete Intercept mode to test")
		quit(1)
		return
	_fresh_trial()
	# A late retry from a live paused run resets even after native time advanced.
	key(KEY_W,true)
	for _i: int in 24: await physics_frame
	key(KEY_W,false)
	var old_hull: RID = game.run.hull.get_rid()
	check(game.run.tick>0,"Real active run advanced")
	tap(KEY_P)
	check(game.frozen,"Pause via raw input")
	tap(KEY_R)
	await physics_frame
	check(not game.frozen and game.run.hull.get_rid()!=old_hull,"Paused R creates fresh native boat")
	_fresh_trial()
	await _drive(true)
	check(FileAccess.get_file_as_bytes(SLOT)==seeded,"Unranked delivery leaves ordinary records byte-identical")
	tap(KEY_N)
	check(game.intercept_run and not game.menu,"Next course unavailable on successful trial")
	tap(KEY_ENTER)
	await physics_frame
	_fresh_trial()
	if proof.is_empty():
		await _drive(false)
	else:
		tap(KEY_ESCAPE)
		game.queue_free()
		game = null
		for _i: int in 4: await physics_frame
		print("INTERCEPT GRAPHICAL CHECKS ",checks-failures,"/",checks)
		quit(int(failures>0))
		return
	check(FileAccess.get_file_as_bytes(SLOT)==seeded,"Unranked result leaves ordinary medals, PB and split records untouched")
	tap(KEY_N)
	check(game.intercept_run and not game.menu,"Next course disabled from trial result")
	old_hull = game.run.hull.get_rid()
	tap(KEY_ENTER)
	await physics_frame
	check(game.run.hull.get_rid()!=old_hull,"Result Enter creates fresh native hull")
	_fresh_trial()
	tap(KEY_ESCAPE)
	check(game.menu and not game.intercept_run and game.intercept_job==null
		and Vector2i(game.route,game.boat)==old_dock,"Escape restores earlier course and craft")
	for k: Key in [KEY_O,KEY_Y,KEY_T,KEY_F3]:
		tap(k)
		check(not game.intercept_run and game.intercept_job==null and not game.menu,
			"Sibling side mode still starts: "+str(k))
		tap(KEY_ESCAPE)
		await process_frame
	check(FileAccess.get_file_as_bytes(SLOT)==seeded,"No side mode mutated campaign profile")
	game.queue_free()
	game = null
	for _i: int in 4: await physics_frame
	print("INTERCEPT CHECKS ",checks-failures,"/",checks)
	quit(int(failures>0))