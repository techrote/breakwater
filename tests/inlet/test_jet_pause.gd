extends SceneTree
const Game := preload("res://breakwater.tscn")
var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func expect(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(why)

func raw(key: Key, state: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.physical_keycode = key
	e.pressed = state
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func frames(n: int) -> void:
	for i in n: await physics_frame

func _run() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await frames(2)
	game._key(KEY_ENTER)
	await frames(2)
	game._pause(true)
	raw(KEY_SHIFT,true)
	raw(KEY_F,true)
	raw(KEY_F,false)
	await frames(8)
	expect(Input.is_key_pressed(KEY_SHIFT) and not game.assist and game.run.hull.stern_boost_count==0,
		"pause allowed queued Shift ignition or old-F cruise")
	game._pause(false)
	await frames(8)
	expect(game.run.hull.stern_boost_count==0 and game.run.hull.stern_boost_ready,
		"Shift pressed during pause fired after resume")
	raw(KEY_SHIFT,false)
	await frames(2)
	raw(KEY_SHIFT,true)
	await frames(4)
	var b = game.run.hull
	expect(b.stern_boost_count==1 and b.stern_boost_time>0.0,"fresh Shift edge after pause did not fire")
	game._pause(true)
	var count: int = b.stern_boost_count
	var tick: int = game.run.tick
	var burn: float = b.stern_boost_time
	var cool: float = b.stern_boost_cooldown
	await frames(90)
	expect(game.run.tick==tick and b.stern_boost_time==burn and b.stern_boost_cooldown==cool
		 and b.stern_boost_count==count,"pause consumed active tick, burn time, or recharge")
	game._pause(false)
	await frames(75)
	expect(b.stern_boost_ready and b.stern_boost_count==1,"held Shift after resumed burn auto-fired instead of simply rearming")
	raw(KEY_SHIFT,false)
	await frames(2)
	raw(KEY_SHIFT,true)
	await frames(4)
	expect(b.stern_boost_count==2 and b.stern_boost_time>0.0,"new Shift after resumed recharge did not fire")
	raw(KEY_SHIFT,false)
	game.queue_free()
	await process_frame
	print("SHIFT PAUSE EDGE ",checks," FAILURES ",failures," frozen_tick=",tick," burn=",burn," cooldown=",cool)
	quit(int(failures>0))
