extends SceneTree
const Game := preload("res://breakwater.tscn")
var checks := 0
var failures := 0

func _initialize() -> void:
	main.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func button(code: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 7
	e.button_index = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code: JoyButton) -> void:
	button(code,true)
	button(code,false)

func axis(code: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 7
	e.axis = code
	e.axis_value = value
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func physics(count: int) -> void:
	for _n in range(count): await physics_frame

func main() -> void:
	if FileAccess.file_exists("user://inlet-times.cfg"):
		push_error("test requires an isolated profile")
		quit(2)
		return
	var game := Game.instantiate()
	root.add_child(game)
	await physics(2)
	check(game.menu and not game.pad_prompt,"Keyboard prompts remain default")
	tap(JOY_BUTTON_DPAD_RIGHT)
	check(game.pad_prompt and game.route==1,"D-pad switches course at the dock")
	tap(JOY_BUTTON_DPAD_LEFT)
	button(JOY_BUTTON_RIGHT_SHOULDER,true)
	tap(JOY_BUTTON_A)
	await physics(10)
	check(not game.menu and game.route==0 and game.run.hull.stern_boost_count==0,"Dock-held boost does not ignite on departure")
	button(JOY_BUTTON_RIGHT_SHOULDER,false)
	await physics(2)
	tap(JOY_BUTTON_RIGHT_SHOULDER)
	# The physics poll needs a real held interval, not two same-frame edges.
	button(JOY_BUTTON_RIGHT_SHOULDER,true)
	await physics(4)
	check(game.run.hull.stern_boost_count==1,"Fresh right shoulder edge ignites actual stern boost")
	button(JOY_BUTTON_RIGHT_SHOULDER,false)
	axis(JOY_AXIS_TRIGGER_RIGHT,1.0)
	button(JOY_BUTTON_LEFT_SHOULDER,true)
	await physics(70)
	check(game.run.hull.position.x>115.0 and game.run.launched,"Forward trigger drives the real course")
	axis(JOY_AXIS_LEFT_X,.65)
	key(KEY_W,true)
	check(game._pad_motion.x>.5,"Active analog stick exceeds rest deadzone")
	Input.joy_connection_changed.emit(7,false)
	check(Input.is_key_pressed(KEY_W),"Disconnect does not erase simultaneous keyboard state")
	key(KEY_W,false)
	Input.joy_connection_changed.emit(7,true)
	check(not game.pad_prompt and is_zero_approx(game._pad_motion.length()),"Reconnect has neutral inputs until deliberate use")
	check(game.frozen and game.pad_device==-1 and is_zero_approx(game._pad_motion.length()) and not game._raw_boost(),"Disconnect clears analog/held state and pauses")
	button(JOY_BUTTON_RIGHT_SHOULDER,true)
	tap(JOY_BUTTON_START)
	await physics(4)
	check(not game.frozen and game.run.hull.stern_boost_count==1,"Resume needs deliberate Start and does not fire held boost")
	button(JOY_BUTTON_RIGHT_SHOULDER,false)
	axis(JOY_AXIS_TRIGGER_RIGHT,1.0)
	button(JOY_BUTTON_LEFT_SHOULDER,true)
	for _n in range(3300):
		if game.run.done!="": break
		await physics_frame
	check(game.run.done!="","Native drive reaches a results state")
	var result: String = game.run.done
	button(JOY_BUTTON_RIGHT_SHOULDER,true)
	tap(JOY_BUTTON_A)
	await physics(5)
	check(not game.menu and game.run.done=="" and game.run.hull.stern_boost_count==0,"Results A retries without re-firing held boost")
	button(JOY_BUTTON_RIGHT_SHOULDER,false)
	button(JOY_BUTTON_LEFT_SHOULDER,false)
	axis(JOY_AXIS_TRIGGER_RIGHT,0.)
	key(KEY_ESCAPE,true)
	key(KEY_ESCAPE,false)
	tap(JOY_BUTTON_RIGHT_STICK)
	check(game.menu and game.pad_swap_shoulders,"Dock right-stick click swaps shoulders")
	game.pad_swap_shoulders = false
	game._load_options()
	check(game.pad_swap_shoulders,"Swapped controller preset survives reload")
	button(JOY_BUTTON_LEFT_SHOULDER,true)
	tap(JOY_BUTTON_A)
	await physics(5)
	check(not game.menu and game.run.hull.stern_boost_count==0,"Swapped dock-held boost remains suppressed")
	button(JOY_BUTTON_LEFT_SHOULDER,false)
	button(JOY_BUTTON_RIGHT_SHOULDER,true)
	await physics(3)
	check(game.run.braced and not game._raw_boost(),"Swapped right shoulder braces without boosting")
	button(JOY_BUTTON_RIGHT_SHOULDER,false)
	button(JOY_BUTTON_LEFT_SHOULDER,true)
	await physics(4)
	check(game.run.hull.stern_boost_count==1,"Fresh swapped left shoulder boosts")
	button(JOY_BUTTON_LEFT_SHOULDER,false)
	print("CONTROLLER GAME CHECKS ",checks," failures ",failures," result ",result," using synthetic engine events")
	quit(0 if failures==0 else 1)
