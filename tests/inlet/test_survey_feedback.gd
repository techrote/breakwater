extends SceneTree
const Game := preload("res://breakwater.tscn")
var checks := 0
var failures := 0

func _initialize() -> void:
	check_cards.call_deferred()

func tap(code: Key) -> void:
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func expect(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(detail)

func check_cards() -> void:
	if "--isolated-survey-feedback" not in OS.get_cmdline_user_args() or FileAccess.file_exists("user://inlet-times.cfg"):
		quit(2)
		return
	var game := Game.instantiate()
	root.add_child(game)
	await physics_frame
	tap(KEY_3)
	tap(KEY_TAB)
	var dock := Vector2i(game.route,game.boat)
	for key_code: Key in [KEY_O,KEY_F6]:
		tap(key_code)
		expect(game.dive_survey_run and not game._ranked_origin(),"Survey launched from its own dock entry")
		# Exercise result classification on the real scene, deliberately injecting
		# native terminal statuses instead of claiming to have driven those failures.
		for cause: String in ["CAPSIZED","TOWED"]:
			game.run.launched = true
			game.run.done = cause
			game._step_dive_survey()
			expect(game.dive_survey_result_text()=="SURVEY MISSED","Survey outcome is not a campaign result")
			expect(game.dive_survey_miss_hint()==("BOAT CAPSIZED" if cause=="CAPSIZED" else "TIME LIMIT / KEEP MOVING"),
				"Survey must not hide the terminal reason behind a jet hint")
			tap(KEY_R)
			expect(game.run.tick==0 and game.dive_survey_miss_hint().is_empty(),"Retry must clear the old result reason")
		game.run.done = "SURVEY MISSED"
		expect(game.dive_survey_miss_hint()=="DIVE 1 / JET NEVER FIRED","Objective miss still explains absent jet")
		game.run.hull.stern_boost_count = 1
		expect(game.dive_survey_miss_hint()=="DIVE 1 / 0 OF 2 MARKS","A fired jet without marks is not a missed ignition")
		game.dive_survey.mark_count = 2
		expect(game.dive_survey_miss_hint()=="DIVE 1 / NO UPRIGHT RECOVERY","Two marks are not sufficient without recovery")
		tap(KEY_ESCAPE)
		expect(game.menu and not game.dive_survey_run and Vector2i(game.route,game.boat)==dock,"Return to the original dock")
	expect(not FileAccess.file_exists("user://inlet-times.cfg"),"Survey feedback must not create campaign records")
	print("SURVEY FEEDBACK CHECKS ",checks," failures ",failures)
	game.queue_free()
	await process_frame
	quit(int(failures>0))
