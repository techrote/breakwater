extends SceneTree
# Graphical-only smoke: call with gl_compatibility and a real display.
const Scene := preload("res://breakwater.tscn")

func _initialize() -> void:
	call_deferred("_run")

func _snap() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Water lighting needs a graphical renderer; rerun without --headless.")
		quit(2)
		return
	var game := Scene.instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	root.size = Vector2i(640, 360)
	var failed := false
	for route in mini(game.Sea.NAMES.size(), 5):
		game.route = route
		game._build(false)
		game.run.hull.position.x = 780.0
		game.run.sea.update(3.0, game.run.hull.position.x)
		game.timer = 3.0
		game._camera_ready = false
		game._camera(1.0)
		paused = true
		game.spray.set_water_effects(false)
		var legacy := await _snap()
		game.spray.set_water_effects(true)
		var shaded := await _snap()
		if shaded == null or legacy == null or shaded.is_empty() or legacy.is_empty():
			push_error("Graphical screenshot capture unavailable")
			quit(1)
			return
		var size := shaded.get_size()
		var sky := Rect2i(0, 38 * size.y / 360, size.x, 100 * size.y / 360)
		var ocean := Rect2i(12 * size.x / 640, 260 * size.y / 360, 616 * size.x / 640, 58 * size.y / 360)
		var texture := shaded.get_region(ocean).get_data()
		var sky_unchanged := shaded.get_region(sky).get_data() == legacy.get_region(sky).get_data()
		var lit := texture != legacy.get_region(ocean).get_data()
		game.spray._light_material.set_shader_parameter("water_clock", 3.62)
		var moved := await _snap()
		var animated := texture != moved.get_region(ocean).get_data()
		var restored: bool
		game.spray.set_water_effects(false)
		var restored_frame := await _snap()
		restored = restored_frame.get_data() == legacy.get_data()
		print("WATER_LIGHT route=", route, " size=", size, " sky_unchanged=", sky_unchanged,
			" lit=", lit, " animated=", animated, " legacy_restored=", restored)
		shaded.save_png("user://water-light-%d.png" % route)
		legacy.save_png("user://water-legacy-%d.png" % route)
		failed = failed or not (sky_unchanged and lit and animated and restored)
		paused = false
	quit(int(failed))
