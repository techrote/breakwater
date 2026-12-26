extends SceneTree
const Game := preload("res://breakwater.tscn")
var checks := 0
var failures := 0
const DEVICE := 7

func _initialize() -> void:
	run_all.call_deferred()

func button(code: JoyButton, pressed: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device=DEVICE; e.button_index=code; e.pressed=pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code: JoyButton) -> void:
	button(code,true); button(code,false)

func input_key(code: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.keycode=code; e.physical_keycode=code; e.pressed=pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func trigger(axis: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device=DEVICE; e.axis=axis; e.axis_value=value
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func check(ok: bool, msg: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(msg)

func ticks(n: int = 3) -> void:
	for i in n: await physics_frame

func run_all() -> void:
	if "--isolated-pad-precision" not in OS.get_cmdline_user_args() or FileAccess.file_exists("user://inlet-times.cfg"):
		quit(2); return
	var g := Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await ticks()
	var initial: bool = g.toggle_brace
	button(JOY_BUTTON_LEFT_STICK,true)
	check(g.toggle_brace != initial,"L3 still toggles brace at the dock")
	tap(JOY_BUTTON_A)
	trigger(JOY_AXIS_TRIGGER_RIGHT,1.0)
	await ticks(32)
	check(g._ranked_origin() and not g.precision_throttle,"Held dock L3 does not bleed into ranked departure")
	button(JOY_BUTTON_LEFT_STICK,false)
	await ticks()
	var normal: float = g.run.hull.pilot.throttle
	button(JOY_BUTTON_LEFT_STICK,true)
	await ticks(32)
	var precise: float = g.run.hull.pilot.throttle
	check(g.precision_throttle,"Fresh controller L3 should activate precision")
	check(precise < normal and precise > 0.0,"Real steering path receives a lower positive throttle")
	check(g.toggle_brace != initial and g._throw_input==0,"L3 does not change brace settings or throw under way")
	button(JOY_BUTTON_LEFT_STICK,false)
	await ticks(32)
	check(not g.precision_throttle and g.run.hull.pilot.throttle > precise,"L3 release restores normal drive")
	input_key(KEY_CTRL,true)
	await ticks(32)
	check(g.precision_throttle and absf(g.run.hull.pilot.throttle-precise)<.001,"Keyboard precision still reaches the same reduced drive")
	input_key(KEY_CTRL,false)
	button(JOY_BUTTON_LEFT_STICK,true)
	await ticks()
	tap(JOY_BUTTON_START)
	check(g.frozen,"Start pauses")
	tap(JOY_BUTTON_START)
	await ticks()
	check(not g.frozen and not g.precision_throttle,"Resume cannot inherit a held L3")
	button(JOY_BUTTON_LEFT_STICK,false)
	button(JOY_BUTTON_LEFT_STICK,true)
	await ticks()
	check(g.precision_throttle,"Fresh L3 after pause restores precision")
	g._pad_connection(DEVICE,false)
	check(g.frozen and g.pad_device==-1,"Losing the active controller still pauses")
	button(JOY_BUTTON_LEFT_STICK,false)
	tap(JOY_BUTTON_START)
	await ticks()
	check(not g.precision_throttle and not g.frozen,"Reconnected controller has neutral precision")
	check(g._ranked_origin() and g.run.crew.aboard()==2,"Ordinary eligibility and crew preserved")
	print("PAD PRECISION CHECKS ",checks," failures ",failures," normal ",normal," precise ",precise)
	g.queue_free()
	await process_frame
	quit(int(failures>0))
