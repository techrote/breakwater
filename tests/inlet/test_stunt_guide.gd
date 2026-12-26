extends SceneTree

const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var checks := 0
var failures := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func tap(code: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = 7
		e.button_index = code
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func reverse(value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 7
	e.axis = JOY_AXIS_TRIGGER_LEFT
	e.axis_value = value
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func render_if_requested(g: Node) -> void:
	var path := OS.get_environment("BREAKWATER_GUIDE_SHOT")
	if path.is_empty(): return
	await process_frame
	await RenderingServer.frame_post_draw
	check(g.hud.targets.values().has(KEY_LEFT) and g.hud.targets.values().has(KEY_RIGHT),
		"Both classic stunt docks have visible clickable targets")
	var palm := Rect2()
	var fume := Rect2()
	for area: Rect2 in g.hud.targets:
		if g.hud.targets[area]==KEY_UP: palm=area
		if g.hud.targets[area]==KEY_DOWN: fume=area
	check(palm.has_area() and fume.has_area() and not palm.intersects(fume),
		"Two separate ranked bonus docks have visible targets")
	if fume.has_area():
		var click := InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.pressed=true
		click.position=g.hud.get_global_transform_with_canvas()*fume.get_center()
		Input.parse_input_event(click)
		Input.flush_buffered_events()
		check(g.route==15 and g.menu and not g.show_help and g.boat==1,"Fume button selects the dock")
		tap(JOY_BUTTON_Y)
	check(root.get_texture().get_image().save_png(path)==OK,"Saved graphical guide witness")

func run() -> void:
	if "--isolated-stunt-guide" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	var g := Game.instantiate()
	root.add_child(g)
	await physics_frame
	tap(JOY_BUTTON_X)
	check(g.boat==1 and g.menu,"Original hull selection still works")
	tap(JOY_BUTTON_Y)
	check(g.show_help and g.menu,"Controller opens the guide")
	await render_if_requested(g)
	tap(JOY_BUTTON_DPAD_UP)
	check(g.route==0 and g.boat==1 and g.menu and not g.show_help,"D-pad Up selects Palm, does not depart")
	tap(JOY_BUTTON_A)
	check(g.route==0 and g._ranked_origin() and not g.menu and g.run.tick==0 and g.run.crew.aboard()==2,"Palm launches as ordinary ranked rescue")
	key(KEY_ESCAPE)
	tap(JOY_BUTTON_Y)
	tap(JOY_BUTTON_DPAD_DOWN)
	check(g.route==15 and g.boat==1 and g.menu and not g.show_help,"D-pad Down selects Fume, not Cargo")
	tap(JOY_BUTTON_A)
	check(g.route==15 and g._ranked_origin() and not g.menu and g.run.tick==0 and g.run.crew.aboard()==2,"Fume launches as ordinary ranked rescue")
	key(KEY_ESCAPE)
	key(KEY_I)
	key(KEY_UP)
	check(g.route==0 and g.menu and g.boat==1 and not g.show_help,"Keyboard Up selects Palm dock")
	key(KEY_I)
	key(KEY_DOWN)
	check(g.route==15 and g.menu and g.boat==1 and not g.show_help,"Keyboard Down selects Fume dock")
	tap(JOY_BUTTON_Y)
	tap(JOY_BUTTON_DPAD_LEFT)
	check(g.route==5 and g.boat==1 and g.menu and not g.show_help and not g.still_mooring_run,
		"Left selects Still Reach without launching or changing hull")
	reverse(1.0)
	reverse(0.0)
	check(g.still_mooring_run and not g._ranked_origin() and g.run.tick==0,
		"LT still launches fresh unranked Mooring separately")
	key(KEY_ESCAPE)
	check(g.menu and g.boat==1 and g.route==5,"Mooring Back preserves selected berth")
	key(KEY_I)
	key(KEY_RIGHT)
	check(g.route==14 and g.boat==1 and g.menu and not g.show_help and not g.cape_reserve_run,
		"Keyboard Right selects Black Cape but does not launch")
	tap(JOY_BUTTON_A)
	check(g.route==14 and g.boat==1 and not g.menu and g._ranked_origin(),
		"Ordinary Black Cape departure still ranked after using the guide")
	check(not FileAccess.file_exists(SLOT),"No ranked save in navigation or unranked launch")
	print("STUNT GUIDE CHECKS ", checks, " failures ", failures)
	quit(int(failures>0))
