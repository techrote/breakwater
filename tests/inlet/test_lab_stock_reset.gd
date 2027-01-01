extends SceneTree
const Game := preload("res://breakwater.tscn")
var checks := 0
var failures := 0

func _initialize() -> void:
	run_all.call_deferred()

func press(code: Key) -> void:
	for down: bool in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(what)

func run_all() -> void:
	if "--isolated-lab-stock-reset" not in OS.get_cmdline_user_args() or FileAccess.file_exists("user://inlet-times.cfg"):
		quit(2)
		return
	var g := Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await physics_frame
	press(KEY_RIGHT)
	press(KEY_TAB)
	press(KEY_H)
	var setup: Array = [g.route,g.boat,g.mode]
	for key: Key in [KEY_K,KEY_J,KEY_L,KEY_U]:
		press(key)
	check(g.menu and g.sandbox_torque and g.sandbox_recharge and g.sandbox_duration and g.sandbox_dive,"Four independent Lab toggles are enabled")
	press(KEY_ENTER)
	check(not g.menu and g.sandbox_run and not g._ranked_origin(),"Lab departure latches unranked at the real dock")
	press(KEY_0)
	check(g.sandbox_run and not g._ranked_origin() and g.sandbox_enabled(),"Reset is dock only and cannot make an active run ranked")
	press(KEY_ESCAPE)
	check(g.menu and g.sandbox_enabled(),"Returning to dock keeps laboratory choices before reset")
	press(KEY_0)
	check(g.menu and not g.sandbox_enabled(),"Stock reset turns all four overrides off")
	check([g.route,g.boat,g.mode] == setup,"Stock reset does not change route, hull or helm")
	press(KEY_0)
	check(g.menu and not g.sandbox_enabled(),"Stock reset is idempotent")
	press(KEY_ENTER)
	check(not g.menu and not g.sandbox_run and g._ranked_origin() and g.run.tick==0 and g.run.crew.aboard()==2,"Next normal launch starts fresh and ranked")
	var b: Node = g.run.hull
	check(not b.helm.sandbox_torque and not b.sandbox_recharge and not b.sandbox_duration and not b.sandbox_dive,"Stock hull receives no Lab physics override")
	g.queue_free()
	await process_frame
	await process_frame
	print("LAB STOCK RESET CHECKS ", checks," failures ",failures)
	quit(int(failures>0))
