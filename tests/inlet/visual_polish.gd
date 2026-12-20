extends SceneTree
## Optional graphical check: demonstrates the normal dock and a live practice
## start on three visually distinct real courses, without touching progress.
const Game := preload("res://breakwater.tscn")
var checks := 0

func _initialize() -> void:
	_check.call_deferred()

func _snap(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img==null or img.is_empty() or img.save_png("user://polish-"+label+".png")!=OK:
		push_error("Capture failed: "+label)
		checks += 1
	else:
		print("POLISH_CAPTURE ",label," logical=",img.get_size()," window=",root.size)

func _check() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("Graphical renderer required")
		quit(2)
		return
	var game := Game.instantiate()
	root.add_child(game)
	root.size = Vector2i(360,260) if "--compact" in OS.get_cmdline_user_args() else Vector2i(480,270)
	for route: int in [7,13,17]:
		while game.sector()<route/6: game._key(KEY_E)
		game._key(KEY_1+route%6)
		if game.route!=route:
			push_error("Unexpected selected route")
			quit(1)
			return
		await _snap(str(route)+"-brief")
		if game.practice_slot==0:
			game._key(KEY_BRACKETRIGHT)
			game._key(KEY_BRACKETRIGHT)
		game._key(KEY_B)
		game._key(KEY_Z)
		for i in 155: await physics_frame
		if not game.practice_run or game.run.tick<140 or game.run.hull.linear_velocity.x<20:
			push_error("Practice did not drive normally")
			checks += 1
		await _snap(str(route)+"-practice")
		game._key(KEY_ESCAPE)
	print("POLISH_CAPTURE FAILURES ",checks)
	quit(int(checks>0))
