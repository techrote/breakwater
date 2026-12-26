extends SceneTree
const Game := preload("res://breakwater.tscn")

class FlatSea:
	func height(_x: float) -> float: return 0.0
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

func verify_aborted_mark(game: Node) -> void:
	# Isolate the actual survey sensor and move a real polygon through its
	# sampled boundary. This tests the evidence and wording, not free sailing.
	var hull := RigidBody2D.new()
	var shape := CollisionPolygon2D.new()
	shape.polygon = PackedVector2Array([Vector2(-4,-2),Vector2(4,-2),Vector2(4,2),Vector2(-4,2)])
	hull.add_child(shape)
	root.add_child(hull)
	hull.freeze = true
	var sea := FlatSea.new()
	var survey: RefCounted = game.dive_survey
	survey.setup(10.0,30.0)
	hull.position = Vector2(5,10)
	survey.step(hull,sea)
	hull.position = Vector2(11,10)
	survey.step(hull,sea)
	expect(survey.mark_count==1,"Submerged polygon registers the first marker")
	hull.position = Vector2(15,0)
	survey.step(hull,sea)
	expect(survey.mark_count==0 and game.dive_survey_miss_hint()=="DIVE 1 / SURFACED AFTER MARK 1",
		"Surfacing after mark one is not reported as never reaching it")
	hull.position = Vector2(5,10)
	survey.step(hull,sea)
	hull.position = Vector2(11,10)
	survey.step(hull,sea)
	hull.position = Vector2(8,10)
	survey.step(hull,sea)
	expect(survey.mark_count==0 and game.dive_survey_miss_hint()=="DIVE 1 / BACKED OUT AFTER MARK 1",
		"An underwater reversal is not reported as surfacing")
	hull.position = Vector2(11,10)
	survey.step(hull,sea)
	hull.position = Vector2(31,10)
	survey.step(hull,sea)
	expect(survey.mark_count==2 and survey.lost_first_mark.is_empty(),"A valid second approach clears stale miss evidence")
	survey.setup(10.0,30.0)
	expect(survey.lost_first_mark.is_empty() and survey.mark_count==0,"A new leg starts with no inherited miss")
	hull.queue_free()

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
		verify_aborted_mark(game)
		game.dive_survey.mark_count = 2
		expect(game.dive_survey_miss_hint()=="DIVE 1 / NO UPRIGHT RECOVERY","Two marks are not sufficient without recovery")
		tap(KEY_ESCAPE)
		expect(game.menu and not game.dive_survey_run and Vector2i(game.route,game.boat)==dock,"Return to the original dock")
	expect(not FileAccess.file_exists("user://inlet-times.cfg"),"Survey feedback must not create campaign records")
	print("SURVEY FEEDBACK CHECKS ",checks," failures ",failures)
	game.queue_free()
	await process_frame
	quit(int(failures>0))
