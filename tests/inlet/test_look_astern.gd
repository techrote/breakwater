extends SceneTree
const Game := preload("res://breakwater.tscn")
const DEVICE := 7
var checks := 0
var failures := 0

func _initialize() -> void:
	run_all.call_deferred()

func send_key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func button(code: JoyButton, down: bool, device: int = DEVICE) -> void:
	var e := InputEventJoypadButton.new()
	e.device = device
	e.button_index = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code: JoyButton) -> void:
	button(code,true)
	button(code,false)

func frames(n: int = 5) -> void:
	for i in n:
		await process_frame

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func boat_screen_x(g: Node) -> float:
	var point: Vector2 = g.get_viewport().canvas_transform * g.run.hull.position
	return point.x

func run_all() -> void:
	if "--isolated-look-astern" not in OS.get_cmdline_user_args() or FileAccess.file_exists("user://inlet-times.cfg"):
		quit(2)
		return
	var g := Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await frames()
	var old_swap: bool = g.pad_swap_shoulders
	button(JOY_BUTTON_RIGHT_STICK,true)
	await frames()
	check(g.pad_swap_shoulders != old_swap and not g.look_astern,"Dock R3 preserves shoulder swap and does not look astern")
	tap(JOY_BUTTON_A)
	await frames(30)
	var forward := boat_screen_x(g)
	check(not g.menu and g._ranked_origin() and not g.look_astern,"Dock hold never carries into departure")
	button(JOY_BUTTON_RIGHT_STICK,false)
	send_key(KEY_V,true)
	await frames(35)
	check(g.look_astern and boat_screen_x(g)>forward+100.0,"Advertised V holds the real camera astern")
	send_key(KEY_V,false)
	await frames(35)
	check(not g.look_astern and absf(boat_screen_x(g)-forward)<40.0,"V release restores forward framing")
	send_key(KEY_F10,true)
	await frames()
	check(g.look_astern,"Legacy F10 remains a camera shortcut under way")
	send_key(KEY_F10,false)
	button(JOY_BUTTON_RIGHT_STICK,true,5)
	await frames()
	check(not g.look_astern,"Unpaired controller cannot drive the camera")
	button(JOY_BUTTON_RIGHT_STICK,false,5)
	button(JOY_BUTTON_RIGHT_STICK,true)
	await frames(35)
	check(g.look_astern and boat_screen_x(g)>forward+100.0,"Paired R3 holds the real camera astern")
	check(g.pad_swap_shoulders!=old_swap and g._ranked_origin() and g.run.crew.aboard()==2,"Underway R3 doesn't change shoulder settings, origin, or crew")
	tap(JOY_BUTTON_START)
	await frames()
	check(g.frozen and not g.look_astern,"Start pause clears controller look")
	tap(JOY_BUTTON_START)
	await frames()
	check(not g.frozen and not g.look_astern,"Resume does not inherit a held stick button")
	button(JOY_BUTTON_RIGHT_STICK,false)
	button(JOY_BUTTON_RIGHT_STICK,true)
	await frames()
	check(g.look_astern,"Fresh R3 restores look after resume")
	button(JOY_BUTTON_RIGHT_STICK,false)
	await frames()
	check(not g.look_astern,"R3 release restores forward view")
	g.queue_free()
	await process_frame
	await process_frame
	print("LOOK ASTERN CHECKS ", checks, " failures ", failures)
	quit(int(failures>0))
