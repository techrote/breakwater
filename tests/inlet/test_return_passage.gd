extends SceneTree
const Game := preload("res://breakwater.tscn")
const Sea := preload("res://scripts/inlet/swell.gd")
const SLOT := "user://inlet-times.cfg"
var game: Node
var failures := 0
var checks := 0

func _initialize() -> void: run_test.call_deferred()
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
func key(code: Key) -> void:
	for down: bool in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
func axis(which: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = which
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()
func shoulder(which: JoyButton, value: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = which
	event.pressed = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()
func capture(label: String) -> void:
	var output := OS.get_environment("BREAKWATER_PROOF")
	if output.is_empty(): return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(output.path_join(label+".png"))==OK,"Saved "+label)
func drive(arm: String) -> Dictionary:
	var seen: Array[String] = []
	var pitch: float
	var crew_at_amber := -1
	var ticks_at_amber := -1
	var peak_at_half := -1.0
	var jet_at := -1
	var supported_m := 0.0
	var last_x: float = game.run.hull.position.x
	var wet_max := 0.0
	axis(JOY_AXIS_TRIGGER_RIGHT,1.0)
	shoulder(JOY_BUTTON_LEFT_SHOULDER, true)
	while game.run.done.is_empty() and game.run.tick<3100:
		var x: float = game.run.hull.position.x
		if arm=="late-jet" and jet_at<0 and x>=Sea.RETURN_CLEAR+380.0:
			jet_at=game.run.tick
		if arm=="late-jet" and jet_at>=0:
			shoulder(JOY_BUTTON_RIGHT_SHOULDER,game.run.tick<jet_at+15)
		var greedy := arm=="unbraced" and x>=Sea.RETURN_SET-40.0 and x<Sea.RETURN_CLEAR
		if x>Sea.RETURN_SET and last_x<Sea.RETURN_CLEAR and game.run.hull.stern_supported and not greedy:
			supported_m += maxf(0.0,minf(x,Sea.RETURN_CLEAR)-maxf(last_x,Sea.RETURN_SET))
		last_x=x
		if x>Sea.RETURN_SET and x<Sea.RETURN_CLEAR: wet_max=maxf(wet_max,game.run.hull.wet)
		var skim := arm=="trim-only" and x>=2840.0 and x<Sea.RETURN_CLEAR
		shoulder(JOY_BUTTON_LEFT_SHOULDER, not greedy and not skim)
		pitch = clampf((-.10-game.run.hull.rotation)*2.0-game.run.hull.angular_velocity*.40,-1.0,1.0) if not greedy else 0.0
		axis(JOY_AXIS_LEFT_X, signf(pitch)*(.18+.82*absf(pitch)) if absf(pitch)>0.00001 else 0.0)
		var hint: String = game.outer_return_hint()
		if not hint.is_empty() and hint not in seen:
			seen.append(hint)
			if hint.begins_with("LEE"): peak_at_half = game.run.worst
			if hint.begins_with("RETURN"):
				crew_at_amber = game.run.crew.aboard()
				ticks_at_amber = game.run.tick
			if arm=="braced": await capture("return-"+str(seen.size()))
		await physics_frame
	axis(JOY_AXIS_TRIGGER_RIGHT,0.0)
	axis(JOY_AXIS_LEFT_X,0.0)
	shoulder(JOY_BUTTON_LEFT_SHOULDER, false)
	shoulder(JOY_BUTTON_RIGHT_SHOULDER, false)
	return {"arm":arm,"passage":game.return_passage_outcome(),"credited":game.return_passage_distance,"supported_m":supported_m,"wet_max":wet_max,"hint":seen,"half":game.soft_deck_outcome(),"half_peak":peak_at_half,"amber_crew":crew_at_amber,
		"amber_tick":ticks_at_amber,"done":game.run.done,"crew":game.run.crew.aboard(),"ticks":game.run.tick,
		"burns":game.run.hull.stern_boost_count,"impact":game.run.worst,"loss":game.run.first_loss_tick,"cause":game.run.loss_cause}

func run_test() -> void:
	if "--isolated-outer-return" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	var cfg := ConfigFile.new()
	cfg.set_value("course_clearances_v1","2",1)
	check(cfg.save(SLOT)==OK,"Seed isolated ranked slot")
	var seed := FileAccess.get_file_as_bytes(SLOT)
	var special := Sea.new(2,true)
	var heavy := Sea.new(2,true,false,true)
	var base := Sea.new(2)
	check(special.outer_return and not heavy.outer_return and not base.outer_return,"Return excludes ranked and four-crew seas")
	var equal := true
	var change := 0.0
	for x in range(0,Sea.RETURN_CLEAR+1,10):
		for phase in [0.0, 2.0, 4.0]:
			var d := absf(special.sample(x,phase)-heavy.sample(x,phase))
			if x<=2010: equal = equal and d<0.00001
			else: change = maxf(change,d)
	check(equal and change>12.0,"Opening is identical; the return changes actual water height")
	game = Game.instantiate()
	root.add_child(game)
	await physics_frame
	var dock := Vector2i(game.route,game.boat)
	key(KEY_Y)
	check(game.soft_deck_enabled() and not game._ranked_origin(),"Launch the ordinary unranked two-crew barge")
	var safe: Dictionary = await drive("braced")
	print("OUTER RETURN ",JSON.stringify(safe))
	await capture("return-home")
	key(KEY_R)
	check(game.run.tick==0 and game.run.crew.aboard()==2 and game.return_passage_distance==0.0,"Retry restores both riders, progress and the launch")
	var rash: Dictionary = await drive("unbraced")
	print("OUTER RETURN ",JSON.stringify(rash))
	check(safe.done=="HOME" and safe.crew==2 and safe.hint.size()==3,"Full brace and early trim carry both riders home")
	check(safe.half=="SOFT SPLIT CLEARED" and rash.half==safe.half and rash.amber_crew==2,"Both share the intact first half")
	check(rash.loss>=rash.amber_tick and rash.crew<2,"Dropping brace and trim at the return set loses a rider")
	key(KEY_R)
	var jet: Dictionary = await drive("late-jet")
	print("OUTER RETURN ",JSON.stringify(jet))
	check(jet.done=="HOME" and jet.crew==2 and jet.burns==1 and jet.ticks<safe.ticks,"A measured late jet is a faster intact alternative")
	check(safe.passage=="RETURN PASSAGE CLEARED" and safe.credited>=game.RETURN_PASSAGE_TARGET,"Real braced stern support earns the objective")
	check(rash.passage=="PASSAGE: CREW NOT INTACT" and rash.credited<game.RETURN_PASSAGE_TARGET,"Unsafe return earns neither distance nor intact objective")
	check(jet.passage==safe.passage and absf(jet.credited-safe.credited)<0.01,"Post-window thrust preserves completed passage")
	check(absf(safe.credited-safe.supported_m)<5.0 and safe.credited<=Sea.RETURN_CLEAR-Sea.RETURN_SET,"Independent observed support distance matches and is bounded")
	key(KEY_R)
	var skim_arm: Dictionary = await drive("trim-only")
	print("OUTER RETURN ",JSON.stringify(skim_arm))
	check(skim_arm.passage!="RETURN PASSAGE CLEARED","Late unbraced skim cannot earn the objective")
	key(KEY_ESCAPE)
	check(game.menu and Vector2i(game.route,game.boat)==dock,"Back restores previous dock")
	check(FileAccess.get_file_as_bytes(SLOT)==seed,"Ranked profile bytes unchanged")
	print("OUTER RETURN CHECKS ",checks-failures,"/",checks)
	quit(int(failures>0))


