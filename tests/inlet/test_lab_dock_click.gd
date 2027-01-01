extends SceneTree
const Game := preload("res://breakwater.tscn")
const STOCK := Vector2(516,349)
const SURVEY := Vector2(590,349)
const LAB := [KEY_K,KEY_J,KEY_L,KEY_U]
var checks := 0
var failures := 0

func _initialize() -> void: run_all.call_deferred()

func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(why)

func key(k: Key) -> void:
	for down: bool in [true,false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		root.push_input(e,true)

func click(at: Vector2) -> void:
	for down: bool in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.pressed = down
		root.push_input(e,true)

func frame() -> void:
	await process_frame
	await RenderingServer.frame_post_draw

func run_all() -> void:
	var out := OS.get_environment("BREAKWATER_DOCK_CLICK_PROOF")
	if out.is_empty() or FileAccess.file_exists("user://inlet-times.cfg") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	var g := Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await frame()
	key(KEY_RIGHT)
	key(KEY_TAB)
	key(KEY_H)
	var selection: Array = [g.route,g.boat,g.mode]
	for resolution: Vector2i in [Vector2i(1280,720),Vector2i(480,270),Vector2i(360,260)]:
		root.size = resolution
		for k: Key in LAB: key(k)
		await frame()
		await frame()
		check(root.size==resolution,"Real window resized to "+str(resolution))
		var row: Array[Rect2] = []
		for target: Rect2 in g.hud.targets.keys():
			if target.position.y==340.0: row.append(target)
		check(row.size()==6,"Six visible controls in the Lab row")
		var overlap := false
		for i in row.size():
			for j in range(i+1,row.size()):
				overlap = overlap or row[i].intersects(row[j])
		check(not overlap,"No overlapping dock Lab/Survey click targets")
		check(g.hud.click(STOCK)==KEY_0 and g.hud.click(SURVEY)==KEY_O,"Both visible centers hit their own action")
		var im := root.get_texture().get_image()
		check(im.save_png(out.path_join("dock-%d-%d.png"%[resolution.x,resolution.y]))==OK,"Captured native dock frame")
		click(SURVEY)
		check(not g.menu and g.dive_survey_run and not g._ranked_origin() and g.sandbox_enabled(),
			"Survey starts an unranked run without clearing Lab choices")
		if not g.menu: key(KEY_ESCAPE)
		if not g.sandbox_enabled():
			for k: Key in LAB: key(k)
		await frame()
		click(STOCK)
		check(g.menu and not g.sandbox_enabled() and [g.route,g.boat,g.mode]==selection,
			"Stock clears options at dock and keeps the selected route, hull and helm")
		if g.sandbox_enabled(): key(KEY_0)
		await frame()
	for k: Key in LAB: key(k)
	key(KEY_O)
	check(not g.menu and g.dive_survey_run and g.sandbox_enabled(),"Keyboard O still enters Survey")
	key(KEY_ESCAPE)
	key(KEY_0)
	check(g.menu and not g.sandbox_enabled(),"Keyboard 0 still resets Lab")
	key(KEY_ENTER)
	check(not g.menu and not g.sandbox_run and g._ranked_origin(),"Ordinary departure remains ranked")
	g.queue_free()
	await process_frame
	await process_frame
	print("LAB DOCK CLICK CHECKS ",checks," failures ",failures)
	quit(int(failures>0))
