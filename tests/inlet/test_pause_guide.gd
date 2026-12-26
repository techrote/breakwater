extends SceneTree
const Game := preload("res://breakwater.tscn")
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func tap(button: JoyButton) -> void:
	for down in [true,false]:
		var e := InputEventJoypadButton.new()
		e.device = 7
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func run() -> void:
	if "--isolated-pause-guide" not in OS.get_cmdline_user_args():
		quit(2)
		return
	var game := Game.instantiate()
	root.add_child(game)
	game.sound.set_muted(true)
	await physics_frame
	tap(JOY_BUTTON_A)
	await physics_frame
	tap(JOY_BUTTON_START)
	var tick: int = game.run.tick
	await physics_frame
	check(game.frozen and game.pad_prompt and game.run.tick == tick,"Pad Start freezes the hull")
	var guide := Callable(game.hud,"_pause_guide")
	if not guide.is_valid():
		check(false,"Stock pause card provides no controller-aware instructions")
	else:
		check(guide.call()[0]=="LEFT STICK TRIMS THE HULL","Mapped trim")
		check(guide.call()[1]=="HOLD LB BEFORE IMPACT TO BRACE","Default shoulder")
		game.pad_swap_shoulders=true
		game.toggle_brace=true
		check(guide.call()[1]=="TAP RB TO TOGGLE BRACE","Swapped latch")
		check(guide.call()[2]=="FRESH RT OR LT DISENGAGES CRUISE","Trigger wording")
		game.pad_prompt=false
		check(guide.call()[0]=="A RAISES BOW / D LOWERS BOW","Keyboard trim")
		check(guide.call()[1]=="TAP SPACE TO TOGGLE BRACE","Keyboard latch")
		game.toggle_brace=false
		check(guide.call()[1]=="HOLD SPACE BEFORE IMPACT TO BRACE","Keyboard hold")
		game.deep_survey_run=true
		game.survey_tap_helm=true
		check(guide.call()[1]=="TAP SPACE TO LATCH OR RELEASE BRACE","Tap Helm keyboard")
		game.pad_prompt=true
		check(guide.call()[1]=="HOLD RB BEFORE IMPACT TO BRACE","Tap Helm pad hold")
		game.deep_survey_run=false
		game.survey_tap_helm=false
	tap(JOY_BUTTON_START)
	check(not game.frozen and not game.menu and game.run.tick == tick,"Pad Start resumes the same run")
	var old_run = game.run
	tap(JOY_BUTTON_START)
	tap(JOY_BUTTON_X)
	check(game.run!=old_run and not game.frozen and not game.menu and game.run.tick==0,"Pad X from pause immediately retries, not resumes or throws")
	check(game.run.crew.aboard()==2 and game._ranked_origin(),"Fresh ordinary retry retains ranked route and both crew")
	tap(JOY_BUTTON_START)
	tap(JOY_BUTTON_B)
	check(game.menu and not game.frozen,"Pad B still returns to dock")
	tap(JOY_BUTTON_DPAD_UP)
	check(not game.menu and game.practice_run and not game._ranked_origin(),"Pad enters unranked practice over its ordinary dock shortcut")
	var practice_run = game.run
	var leg: int = game.practice_slot
	var route: int = game.route
	var hull: int = game.boat
	tap(JOY_BUTTON_START)
	if not OS.get_environment("BREAKWATER_PAUSE_SHOT").is_empty():
		await process_frame
		await RenderingServer.frame_post_draw
		var retry := Rect2()
		for area: Rect2 in game.hud.targets:
			if game.hud.targets[area]==KEY_R: retry=area
		check(retry.has_area(),"Rendered pause menu offers a Retry click target")
		check(root.get_texture().get_image().save_png(OS.get_environment("BREAKWATER_PAUSE_SHOT"))==OK,
			"Captured the actual pause card")
	tap(JOY_BUTTON_X)
	check(game.run!=practice_run and not game.frozen and game.run.tick==0,"Pad X also retries the paused practice attempt")
	check(game.practice_run and not game._ranked_origin() and game.practice_slot==leg and game.route==route and game.boat==hull,
		"Retry keeps practice leg, route, and hull, without opening ranked records")
	check(not FileAccess.file_exists("user://inlet-times.cfg"),"No time record is written by pause or retry")
	game.queue_free()
	await process_frame
	print("PAUSE GUIDE ",checks," CHECKS / ",failures," FAILURES")
	quit(int(failures>0))
