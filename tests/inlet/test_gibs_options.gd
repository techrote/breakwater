extends SceneTree

const Game := preload("res://breakwater.tscn")
const OPTIONS := "user://breakwater-options.cfg"
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func tap(key: Key) -> void:
	for pressed in [true,false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = pressed
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func boot() -> Node:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	return game

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--isolated-gibs-preferences") or FileAccess.file_exists(OPTIONS):
		push_error("Gibs settings test needs a fresh isolated profile")
		quit(2)
		return
	var expected := not args.has("--production-defaults") and not args.has("--no-outboard-gibs") and not args.has("--expect-production-marker")
	if args.has("--legacy-options"):
		var legacy := ConfigFile.new()
		legacy.set_value("display","water",false)
		legacy.set_value("audio","muted",true)
		check(legacy.save(OPTIONS) == OK,"Seeded old profile without gibs key")
	var game: Node = await boot()
	if args.has("--legacy-options"):
		check(not game.water_effects and game.muted,"Existing display and audio preferences survived the upgrade")
	check(game.menu and game.show_outboard_gibs == expected and game.outboard_gibs.enabled == expected,"Fresh profile follows dev/release defaults or command-line override")
	tap(KEY_M)
	var opts := ConfigFile.new()
	check(opts.load(OPTIONS) == OK and not opts.has_section_key("display","outboard_gibs"),"Unrelated options do not persist build defaults or CLI overrides")
	tap(KEY_SEMICOLON)
	check(game.show_outboard_gibs != expected and game.outboard_gibs.enabled != expected,"Keyboard toggle acts immediately at the dock")
	check(opts.load(OPTIONS) == OK and opts.get_value("display","outboard_gibs") == not expected,"Explicit choice is saved")
	tap(KEY_ENTER)
	await physics_frame
	check(not game.menu and game.outboard_gibs.enabled != expected,"Choice survives departure and node rebuild")
	tap(KEY_P)
	check(game.frozen,"Game can pause before the toggle")
	if not game.show_outboard_gibs: tap(KEY_SEMICOLON)
	game.outboard_gibs.burst({"rider": 0, "point": Vector2(10,20), "relative_speed": 80.0,
		"motor_velocity": Vector2(60,0), "rider_velocity": Vector2(-20,0), "tick": 3})
	check(game.outboard_gibs.flecks.size() == 12, "Enabled fixture makes its bounded effect")
	var held_tick: int = game.run.tick
	tap(KEY_SEMICOLON)
	check(game.frozen and game.run.tick == held_tick and not game.show_outboard_gibs
		and not game.outboard_gibs.enabled and game.outboard_gibs.flecks.is_empty(),"Pause toggle clears existing effects without advancing simulation")
	game.queue_free()
	await process_frame
	game = await boot()
	if not args.has("--outboard-gibs") and not args.has("--no-outboard-gibs"):
		check(not game.show_outboard_gibs and not game.outboard_gibs.enabled,"Saved Off survives a new scene load")
	game.queue_free()
	await process_frame
	print("GIBS OPTIONS: ", checks - failures, "/", checks)
	quit(failures)
