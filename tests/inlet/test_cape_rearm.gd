extends SceneTree
const Game := preload("res://breakwater.tscn")
var checks := 0
var failures := 0

func _initialize() -> void:
	go.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func pad(button: JoyButton, pressed: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 7
	e.button_index = button
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(button: JoyButton) -> void:
	pad(button, true)
	pad(button, false)

func key(code: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func arm(device: String, swap: bool) -> void:
	var g := Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await physics_frame
	for i in range(4):
		tap(JOY_BUTTON_DPAD_LEFT)
	if g.pad_swap_shoulders != swap:
		tap(JOY_BUTTON_RIGHT_STICK)
	tap(JOY_BUTTON_A)
	check(g.route == 14 and g._ranked_origin() and not g.menu, "ordinary Black Cape")
	var r: Node = g.run
	var boost: JoyButton = JOY_BUTTON_LEFT_SHOULDER if swap else JOY_BUTTON_RIGHT_SHOULDER
	var brace: JoyButton = JOY_BUTTON_RIGHT_SHOULDER if swap else JOY_BUTTON_LEFT_SHOULDER
	var hold_text := "RELEASE SHIFT" if device == "keys" else ("RELEASE LB" if swap else "RELEASE RB")
	if device == "keys":
		key(KEY_SPACE, true)
	else:
		pad(brace, true)
		check(g.hud.jet_status_text() == "JET READY", "brace alone does not request jet rearm")
	if device == "keys":
		key(KEY_SHIFT, true)
	else:
		pad(boost, true)
	for i in range(220):
		await physics_frame
		if r.hull.stern_boost_count == 1 and r.hull.stern_boost_ready:
			break
	check(r.hull.stern_boost_count == 1 and r.hull.stern_boost_ready, "one burn while held through recharge")
	var held_text: String = g.hud.jet_status_text()
	check(held_text == hold_text, "held cue: got %s expected %s" % [held_text, hold_text])
	if device == "keys":
		key(KEY_SHIFT, false)
	else:
		pad(boost, false)
	var released_at: int = r.tick
	for i in range(30):
		await physics_frame
		if int(r.tick) >= released_at + 2:
			break
	check(int(r.tick) > released_at and g.hud.jet_status_text() == "JET READY", "release reaches an actual simulation step and re-arms cue")
	if device == "keys":
		key(KEY_SHIFT, true)
	else:
		pad(boost, true)
	for i in range(8):
		await physics_frame
		if r.hull.stern_boost_count == 2:
			break
	check(r.hull.stern_boost_count == 2 and g.hud.jet_status_text() == "JET BURNING", "fresh press really refires")
	print("CAPE REARM ", JSON.stringify({"device":device,"swap":swap,"held":held_text,"burns":r.hull.stern_boost_count,"crew":r.crew.aboard()}))
	if device == "keys":
		key(KEY_SHIFT, false)
		key(KEY_SPACE, false)
	else:
		pad(boost, false)
		pad(brace, false)
	g.queue_free()
	await process_frame
	await physics_frame

func go() -> void:
	if "--isolated-cape-rearm" not in OS.get_cmdline_user_args() or FileAccess.file_exists("user://inlet-times.cfg"):
		quit(2)
		return
	await arm("pad", false)
	await arm("pad", true)
	await arm("keys", false)
	print("CAPE REARM CHECKS ", checks, " failures ", failures)
	quit(int(failures > 0))
