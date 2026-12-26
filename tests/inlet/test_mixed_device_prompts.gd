extends SceneTree

const Game := preload("res://breakwater.tscn")
const PAD := 7
var checks := 0
var failures := 0

func _initialize() -> void:
	main.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func button(code: JoyButton, down: bool, device := PAD) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = code
	event.pressed = down
	send(event)

func tap(code: JoyButton) -> void:
	button(code, true)
	button(code, false)

func axis(code: JoyAxis, value: float, device := PAD) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = code
	event.axis_value = value
	send(event)

func key(down: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_F24
	event.physical_keycode = KEY_F24
	event.pressed = down
	event.echo = echo
	send(event)

func mouse() -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = Vector2(639, 359)
	send(event)
	event = event.duplicate()
	event.pressed = false
	send(event)

func main() -> void:
	if FileAccess.file_exists("user://inlet-times.cfg"):
		push_error("Use a clean isolated profile")
		quit(2)
		return
	var game := Game.instantiate()
	root.add_child(game)
	await physics_frame
	check(game.menu and game._palm_boost_label()=="SHIFT", "Keyboard captions at startup")
	axis(JOY_AXIS_LEFT_X, .12)
	check(game.pad_device==-1 and not game.pad_prompt, "Deadzone cannot claim controller")
	tap(JOY_BUTTON_DPAD_RIGHT)
	check(game.pad_device==PAD and game.route==1 and game._palm_boost_label()=="RB", "First pad press claims controller and routes input")
	key(true)
	check(not game.pad_prompt and game.pad_device==PAD and game._palm_boost_label()=="SHIFT", "Keyboard switches cues without discarding paired pad")
	axis(JOY_AXIS_LEFT_X, .08)
	button(JOY_BUTTON_LEFT_SHOULDER, false)
	axis(JOY_AXIS_RIGHT_Y, .9)
	button(JOY_BUTTON_A, true, 9)
	button(JOY_BUTTON_A, false, 9)
	check(not game.pad_prompt and game.menu and game.pad_device==PAD, "Drift, release, unused axis and second pad do not steal prompts or start")
	tap(JOY_BUTTON_DPAD_LEFT)
	check(game.route==0 and game.pad_prompt and game._palm_boost_label()=="RB", "Same connected pad restores captions on fresh button")
	key(true, true)
	key(false)
	check(game.pad_prompt, "Repeating or releasing the earlier key cannot steal captions")
	mouse()
	check(game.menu and not game.pad_prompt, "Real mouse press restores keyboard/mouse captions")
	axis(JOY_AXIS_TRIGGER_RIGHT, .75)
	check(game.pad_prompt and game._pad_motion.y>.5 and game.menu, "Same pad restores captions on active analog movement without launching")
	key(true)
	key(false)
	axis(JOY_AXIS_TRIGGER_RIGHT, 0.)
	check(not game.pad_prompt and is_zero_approx(game._pad_motion.y), "Returning trigger to neutral clears input without switching cues")
	tap(JOY_BUTTON_A)
	await physics_frame
	check(not game.menu and game.pad_prompt and game.run.done=="", "Same pad A starts ordinary run with appropriate cues")
	tap(JOY_BUTTON_START)
	key(true)
	key(false)
	check(game.frozen and not game.pad_prompt, "Keyboard prompt changes while paused without restarting")
	tap(JOY_BUTTON_START)
	check(not game.frozen and game.pad_prompt, "Same pad resumes with gamepad captions")
	Input.joy_connection_changed.emit(PAD, false)
	check(game.frozen and game.pad_device==-1 and not game.pad_prompt, "Existing disconnect safety still applies")
	print("MIXED DEVICE PROMPT CHECKS ",checks," failures ",failures)
	quit(0 if failures==0 else 1)

