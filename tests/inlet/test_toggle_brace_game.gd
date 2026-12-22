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

func physics(count: int) -> void:
	for i in range(count): await physics_frame

func key(code: Key, down: bool, echo := false) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	e.echo = echo
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap_key(code: Key) -> void:
	key(code,true)
	key(code,false)

func button(code: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 7
	e.button_index = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code: JoyButton) -> void:
	button(code,true)
	button(code,false)

func forward(value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 7
	e.axis = JOY_AXIS_TRIGGER_RIGHT
	e.axis_value = value
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func main() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await physics(3)
	if "--read-toggle" in OS.get_cmdline_user_args():
		check(game.menu and game.toggle_brace and not game._brace_latched,"Fresh process reads preference, never reloads a latched action")
		print("BRACE REOPEN CHECKS ",checks," failures ",failures)
		quit(0 if failures==0 else 1)
		return
	check(game.menu and not game.toggle_brace,"Hold is default")
	tap_key(KEY_ENTER)
	key(KEY_SPACE,true)
	await physics(4)
	check(game.run.braced,"Stock keyboard hold braces")
	key(KEY_SPACE,false)
	await physics(4)
	check(not game.run.braced,"Stock keyboard release unbraces")
	tap_key(KEY_ESCAPE)
	tap(JOY_BUTTON_LEFT_STICK)
	check(game.menu and game.toggle_brace,"L3 switches to toggle at the dock")
	button(JOY_BUTTON_LEFT_SHOULDER,true)
	tap(JOY_BUTTON_A)
	await physics(3)
	check(not game.run.braced,"Dock-held shoulder never braces a new attempt")
	button(JOY_BUTTON_LEFT_SHOULDER,false)
	tap_key(KEY_SPACE)
	await physics(4)
	check(game.run.braced,"Fresh Space press stays braced after release")
	key(KEY_SPACE,true,true)
	key(KEY_SPACE,false)
	await physics(4)
	check(game.run.braced,"Keyboard repeat does not toggle the latch")
	tap(JOY_BUTTON_LEFT_SHOULDER)
	await physics(4)
	check(not game.run.braced,"Mapped controller shoulder toggles shared brace off")
	button(JOY_BUTTON_LEFT_SHOULDER,true)
	button(JOY_BUTTON_LEFT_SHOULDER,true)
	await physics(4)
	check(game.run.braced,"Duplicate pad-down is not a second toggle")
	tap(JOY_BUTTON_START)
	check(game.frozen and not game._brace_latched,"Pause clears held toggle")
	tap(JOY_BUTTON_START)
	await physics(4)
	check(not game.run.braced,"Resume does not consume previously held shoulder")
	button(JOY_BUTTON_LEFT_SHOULDER,false)
	tap(JOY_BUTTON_LEFT_SHOULDER)
	await physics(4)
	check(game.run.braced,"Post-resume fresh shoulder works")
	Input.joy_connection_changed.emit(7,false)
	check(game.frozen and not game._brace_latched,"Pad disconnect clears toggle and pauses")
	tap_key(KEY_P)
	tap_key(KEY_SPACE)
	await physics(4)
	check(game.run.braced,"Keyboard can deliberately rearm after disconnect")
	tap_key(KEY_R)
	await physics(4)
	check(not game.run.braced and not game._brace_latched and game.toggle_brace,"Retry clears latch but keeps preference")
	tap_key(KEY_ESCAPE)
	tap_key(KEY_F10)
	tap(JOY_BUTTON_A)
	tap(JOY_BUTTON_RIGHT_SHOULDER)
	await physics(4)
	check(game.run.braced and game.run.hull.stern_boost_count==0,"Swapped brace is recognized without firing boost")
	forward(1.0)
	for i in range(3300):
		if game.run.done!="": break
		await physics_frame
	check(game.run.done=="HOME" and game.run.crew.aboard()==2,"Native controller route finishes with both crew")
	print("BRACE ROUTE END ",game.run.done," riders ",game.run.crew.aboard()," tick ",game.run.tick)
	tap(JOY_BUTTON_A)
	await physics(5)
	check(game.run.done=="" and not game.run.braced and not game._brace_latched,"Results A starts unbraced")
	print("BRACE GAME CHECKS ",checks," failures ",failures)
	quit(0 if failures==0 else 1)
