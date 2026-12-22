extends SceneTree
## Actual ranked Fowl Play with a stored personal best and normal keyboard input.
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var failures := 0
var checks := 0

func _initialize() -> void:
	go.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func key(k: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(k: Key) -> void:
	key(k,true)
	key(k,false)

func go() -> void:
	if not OS.get_cmdline_user_args().has("--isolated-split-profile") or FileAccess.file_exists(SLOT):
		push_error("Split HUD test needs a fresh isolated profile.")
		quit(2)
		return
	var seed := ConfigFile.new()
	seed.set_value("solo_rides_v1","3_2_3",30.0)
	seed.set_value("solo_splits_v1","3_2_3",[500,440,950])
	seed.set_value("course_clearances_v1","3",3)
	check(seed.save(SLOT)==OK,"Can seed a reference record")
	var old := FileAccess.get_file_as_bytes(SLOT)
	var g := Game.instantiate()
	root.add_child(g)
	await physics_frame
	tap(KEY_4)
	tap(KEY_TAB)
	tap(KEY_TAB)
	tap(KEY_ENTER)
	check(not g.menu and g._ranked_origin() and g._reference_splits==[500,440,950],"Actual ranked Fowl Play starts with the saved splits")
	key(KEY_SPACE,true)
	key(KEY_W,true)
	var seen: Array[String] = []
	var ticks: Array[int] = []
	for i in range(1400):
		await physics_frame
		if g.run.split>seen.size():
			seen.append(g.run.split_delta_text)
			ticks.append(g.run.split_ticks[-1])
		if seen.size()==3 or not g.run.done.is_empty(): break
	key(KEY_SPACE,false)
	key(KEY_W,false)
	check(seen.size()==3 and ticks.size()==3,"Three splits reached under actual Game controls")
	if seen.size()==3:
		check(seen[0].begins_with("SPLIT -") and seen[1].begins_with("SPLIT +") and seen[2].begins_with("SPLIT -"),"Both faster and slower timing signs appear")
		for i in 3:
			var ref: int = g._reference_splits[i]
			var expected := absf(float(ticks[i]-ref))/60.0
			var number: String = seen[i].trim_prefix("SPLIT ").trim_suffix("S")
			check(seen[i].ends_with("S") and number.is_valid_float() and absf(absf(number.to_float())-expected)<=0.00501,
				"Displayed checkpoint is within half a hundredth of its simulated delta")
	check(FileAccess.get_file_as_bytes(SLOT)==old and g.run.done.is_empty(),"Intermediate checkpoints did not change the saved best")
	print("SPLIT HUD CHECKS ",checks," failures ",failures," ",seen," ",ticks)
	quit(int(failures>0))
