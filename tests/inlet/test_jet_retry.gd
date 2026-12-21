extends SceneTree

const Game := preload("res://breakwater.tscn")
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func expect(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(why)

func raw_f(pressed: bool) -> void:
	var evt := InputEventKey.new()
	evt.keycode = KEY_F
	evt.physical_keycode = KEY_F
	evt.pressed = pressed
	Input.parse_input_event(evt)
	Input.flush_buffered_events()

func _run() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await physics_frame
	game._key(KEY_ENTER)
	await physics_frame
	expect(not game.menu and game.pilot == "" and not game.sandbox_run,"official manual stock start")
	raw_f(true)
	expect(Input.is_key_pressed(KEY_F),"synthetic key did not reach the real Input raw F channel")
	for i in 4: await physics_frame
	var old_hull = game.run.hull
	expect(old_hull.stern_boost_count == 1,"manual raw F did not reach the first hull")
	game._key(KEY_R)
	var retry_hull = game.run.hull
	expect(old_hull != retry_hull and retry_hull.stern_boost_ready and retry_hull.stern_boost_count == 0,
		"real in-game Retry did not replace hull with a full charge")
	for i in 75: await physics_frame
	expect(Input.is_key_pressed(KEY_F) and retry_hull.stern_boost_ready
		and retry_hull.stern_boost_count == 0,"pre-Retry held F consumed new charge")
	raw_f(false)
	await physics_frame
	expect(not Input.is_key_pressed(KEY_F),"raw F release did not reach the Input channel")
	raw_f(true)
	for i in 4: await physics_frame
	expect(retry_hull.stern_boost_count == 1 and retry_hull.stern_boost_time > 0.0,
		"fresh raw F press did not fire after Retry")
	raw_f(false)
	game.queue_free()
	await process_frame
	print("REAL RETRY JET CHECKS ",checks," FAILURES ",failures)
	quit(int(failures>0))
