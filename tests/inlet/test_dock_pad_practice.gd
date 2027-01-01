extends SceneTree
const Game := preload("res://breakwater.tscn")
var game: Variant
var fails := 0
var checks := 0
var proof := OS.get_environment("BW_DOCK_DRILL_PROOF")
func _initialize() -> void: exercise.call_deferred()
func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		push_error(msg)
func pad(b: JoyButton) -> void:
	for pressed in [true,false]:
		var e := InputEventJoypadButton.new()
		e.device=7
		e.button_index=b
		e.pressed=pressed
		Input.parse_input_event(e)
		Input.flush_buffered_events()
func snap(name: String) -> void:
	if DisplayServer.get_name()=="headless" or proof.is_empty(): return
	for i in range(3): await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	check(image!=null and image.get_size()==Vector2i(640,360) and image.save_png(proof.path_join(name+".png"))==OK,"capture "+name)
func exercise() -> void:
	root.size=Vector2i(640,360)
	game=Game.instantiate()
	root.add_child(game)
	await process_frame
	check(game.menu and game.practice_slot==0,"initial dock")
	pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(game.menu and game.practice_slot==1 and game.route==0,"right shoulder selects practice leg, not route")
	pad(JOY_BUTTON_LEFT_SHOULDER)
	pad(JOY_BUTTON_LEFT_SHOULDER)
	check(game.practice_slot==3,"left shoulder wraps leg 1 backwards")
	pad(JOY_BUTTON_Y)
	pad(JOY_BUTTON_RIGHT_SHOULDER)
	pad(JOY_BUTTON_DPAD_UP)
	check(game.menu and game.show_help and game.practice_slot==3,"guide owns input, no hidden departure")
	await snap("01-guide")
	pad(JOY_BUTTON_B)
	await snap("02-leg-four-dock")
	pad(JOY_BUTTON_DPAD_UP)
	await physics_frame
	check(not game.menu and game.practice_run and game.practice_slot==3 and not game._ranked_origin(),"D-pad Up boards selected unranked leg")
	check(game.run.crew.aboard()==2,"native playable crew")
	pad(JOY_BUTTON_LEFT_SHOULDER)
	check(not game.menu and game.practice_slot==3,"active shoulder does not change practice leg")
	await snap("03-under-way")
	pad(JOY_BUTTON_START)
	pad(JOY_BUTTON_B)
	check(game.menu and not game.practice_run and not game.frozen and not paused,"Back restores normal dock")
	pad(JOY_BUTTON_A)
	check(not game.menu and not game.practice_run and game._ranked_origin(),"normal A still departs ranked")
	check(not FileAccess.file_exists("user://inlet-times.cfg"),"practice path writes no records")
	print("DOCK_DRILL checks=",checks," failures=",fails)
	game.queue_free()
	await process_frame
	await process_frame
	quit(int(fails!=0))
