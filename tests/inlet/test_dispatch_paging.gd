extends SceneTree

const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var checks := 0
var failures := 0

func _initialize() -> void: go.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func tap(code: Key) -> void:
	for pressed in [true,false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = pressed
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func pad(code: JoyButton) -> void:
	for pressed in [true,false]:
		var e := InputEventJoypadButton.new()
		e.device = 7
		e.button_index = code
		e.pressed = pressed
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func click(g: Node, p: Vector2) -> void:
	# Logical HUD coordinate as received by the game after viewport transforms.
	var e := InputEventMouseButton.new()
	e.position = p
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	g._unhandled_input(e)

func redraw() -> void:
	await process_frame
	await process_frame

func go() -> void:
	if "--isolated-dispatch-paging" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	var cfg := ConfigFile.new()
	cfg.set_value("solo_rides_v1","3_2_3",112.0)
	check(cfg.save(SLOT)==OK,"Isolated record seed")
	var seed := FileAccess.get_file_as_bytes(SLOT)
	var g := Game.instantiate()
	root.add_child(g)
	await physics_frame
	tap(KEY_4)
	tap(KEY_TAB)
	var selected := Vector2i(g.route,g.boat)
	tap(KEY_F7)
	await redraw()
	check(g.menu and g.show_stunt_board and g.stunt_cursor==0,"Initial board")
	tap(KEY_PAGEUP)
	check(g.stunt_cursor==16,"Previous wraps backward to partial page")
	tap(KEY_PAGEDOWN)
	check(g.stunt_cursor==0,"Next returns to first page")
	tap(KEY_UP)
	tap(KEY_RIGHT)
	check(g.stunt_cursor==7,"Choose last card")
	tap(KEY_PAGEDOWN)
	check(g.stunt_cursor==15,"Unvisited page inherits slot")
	tap(KEY_PAGEDOWN)
	check(g.stunt_cursor==16,"Visited partial page restores its valid slot")
	tap(KEY_RIGHT)
	check(g.stunt_cursor==17,"Choose Carrier Thread")
	pad(JOY_BUTTON_LEFT_SHOULDER)
	check(g.stunt_cursor==15,"Left shoulder restores page 2")
	pad(JOY_BUTTON_LEFT_SHOULDER)
	check(g.stunt_cursor==7,"Left shoulder restores page 1")
	pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(g.stunt_cursor==15,"Right shoulder restores page 2")
	pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(g.stunt_cursor==17,"Right shoulder restores Carrier Thread")
	root.size = Vector2i(480,270)
	await redraw()
	check(g.hud.click(Vector2(360,57))==KEY_PAGEUP and g.hud.click(Vector2(550,57))==KEY_PAGEDOWN,"Separate previous and next targets at small window")
	check(g.hud.click(Vector2(475,57))==0,"Page indicator is not a button")
	check(g.hud.click(Vector2(45,110))==KEY_1 and g.hud.click(Vector2(330,110))==KEY_2,"Full card bodies clickable")
	check(g.hud.click(Vector2(45,170))==0,"Blank third-page slot has no target")
	click(g,Vector2(360,57))
	check(g.hud.click(Vector2(330,110))==0,"Stale card target retired before redraw")
	click(g,Vector2(330,110))
	check(g.menu and g.show_stunt_board and g.stunt_cursor==15,"Rapid stale click cannot launch a different page job")
	await redraw()
	check(g.stunt_cursor==15,"Mouse previous uses same page memory")
	click(g,Vector2(550,57))
	await redraw()
	check(g.stunt_cursor==17,"Mouse next uses same page memory")
	click(g,Vector2(330,110))
	check(not g.menu and g.null_trial_run and not g._ranked_origin() and g.run.tick==0,"Card body starts correct unranked actual job")
	tap(KEY_ESCAPE)
	check(g.menu and g.show_stunt_board and g.stunt_cursor==17 and Vector2i(g.route,g.boat)==selected,"Back restores exact board and dock")
	tap(KEY_PAGEUP)
	check(g.stunt_cursor==15,"Page memory survives a dispatched job")
	tap(KEY_ESCAPE)
	check(g.menu and not g.show_stunt_board and FileAccess.get_file_as_bytes(SLOT)==seed,"Ranked bytes untouched")
	g.queue_free()
	await process_frame
	print("DISPATCH PAGING CHECKS ",checks-failures,"/",checks)
	quit(int(failures>0))
