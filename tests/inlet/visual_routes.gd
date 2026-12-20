extends SceneTree
## Optional graphical receipt: uses the normal game scene and its public
## keyboard actions. Doesn't teleport hulls or fabricate results.
var game
var route: int = 3
var saved: Dictionary = {}
var pending := false
var frames := 0

func _initialize() -> void:
	call_deferred("_begin")

func _begin() -> void:
	game = load("res://breakwater.tscn").instantiate()
	root.add_child(game)
	root.size = Vector2i(360,260) if "--tiny" in OS.get_cmdline_user_args() else Vector2i(480,270)
	game._key(KEY_M)
	game._key(KEY_Q)
	game._key(KEY_6)
	await process_frame
	await _capture("last-signal-dock")
	game._key(KEY_I)
	await process_frame
	await _capture("field-guide")
	game._key(KEY_I)
	game._key(KEY_E)
	game._key(KEY_4)
	await process_frame
	await _capture("fowl-dock")
	game._key(KEY_5)
	await process_frame
	await _capture("dock51-dock")
	game._key(KEY_4)
	game._key(KEY_TAB)
	game._key(KEY_F)
	set_meta("run",true)

func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png("user://%s.png"%name)
	print("VISUAL ",name," PNG ",img.get_size()," WINDOW ",root.size," ERROR ",err)
	saved[name] = err == OK

func _process(_dt: float) -> bool:
	if not has_meta("run") or pending: return false
	frames += 1
	if frames > 5200:
		push_error("Timed out before graphical receipts completed")
		return true
	var craft = game.run
	var hz = craft.hazards
	if craft.done.is_empty() and hz.active >= 0:
		var id: String = ["shark","gulls","beam"][hz.active]
		var key := ""
		if hz.clock >= hz.WARN+8: key = id+"-live"
		elif hz.clock >= 22 and hz.clock < hz.WARN: key = id+"-warning"
		if not key.is_empty() and not saved.has(key): _snap(key)
	elif craft.done != "" and game._finish_wait <= 0.0:
		_done()
	return false

func _snap(key: String) -> void:
	pending = true
	await _capture(key)
	pending = false

func _done() -> void:
	pending = true
	var key: String = ("fowl-" if route==3 else "dock51-")+str(game.run.done).to_lower()
	await _capture(key)
	if route==3:
		game._key(KEY_TAB)
		game._key(KEY_5)
		game._key(KEY_F)
		route = 4
		pending = false
	else:
		var required := ["last-signal-dock","field-guide","fowl-dock","dock51-dock","shark-warning","shark-live","gulls-warning","gulls-live","beam-warning","beam-live","fowl-capsized"]
		var ok := true
		for capture: String in required:
			if not saved.get(capture,false):
				push_error("Missing visual capture: "+capture)
				ok = false
		quit(int(not ok))
