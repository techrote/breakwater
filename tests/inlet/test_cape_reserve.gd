extends SceneTree
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var g: Node
var checks := 0
var failures := 0
var visual := false
var buttons := {}

func _initialize() -> void: go.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func tap(key: Key) -> void:
	for down: bool in [true,false]:
		var e := InputEventKey.new()
		e.keycode=key
		e.physical_keycode=key
		e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func pad(button: JoyButton, held: bool) -> void:
	if bool(buttons.get(button,false))==held: return
	buttons[button]=held
	var e := InputEventJoypadButton.new()
	e.device=7
	e.button_index=button
	e.pressed=held
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func throttle(val: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device=7
	e.axis=JOY_AXIS_TRIGGER_RIGHT
	e.axis_value=val
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func capture(label: String) -> void:
	if not visual: return
	await process_frame
	await RenderingServer.frame_post_draw
	var p := OS.get_environment("BREAKWATER_PROOF").path_join(label+".png")
	check(root.get_texture().get_image().save_png(p)==OK,"Rendered "+label)

func arm(kind: String) -> Dictionary:
	var r: Node=g.run
	var saw_window := false
	var shot_window := false
	pad(JOY_BUTTON_LEFT_SHOULDER,true)
	throttle(1.0)
	for i: int in range(2600):
		if not r.done.is_empty(): break
		var x: float = r.hull.position.x
		saw_window = saw_window or g.cape_reserve_cue().begins_with("ONE BURN NOW")
		if kind=="window" and visual and saw_window and not shot_window and x>=975.0:
			shot_window = true
			await capture("reserve-window")
		var boost: bool = (kind=="early") or (kind=="window" and x>=1300.0) or (kind=="extra" and x>=1300.0 and r.tick%90<15)
		pad(JOY_BUTTON_RIGHT_SHOULDER,boost)
		await physics_frame
	throttle(0.0)
	pad(JOY_BUTTON_LEFT_SHOULDER,false)
	pad(JOY_BUTTON_RIGHT_SHOULDER,false)
	var outcome: String=g.cape_reserve_result()
	var receipt := {"kind":kind,"home":r.done,"crew":r.crew.aboard(),"ticks":r.tick,"burns":r.hull.stern_boost_count,
		"ignition_x":g.cape_reserve_ignition_x,"result":outcome}
	check(r.done=="HOME" and r.crew.aboard()==2 and not g._ranked_origin() and not g._eligible_for_best() and r.stars==0,
		"Native stock crossing still brings both home without campaign medals")
	if kind=="window":
		check(saw_window and r.hull.stern_boost_count==1 and g.cape_reserve_ignition_x>=1300.0 and outcome=="RESERVE CLEARED",
			"Saving one ignition for the real marked stretch clears the stunt")
	elif kind=="early":
		check(r.hull.stern_boost_count==1 and outcome=="JET FIRED TOO EARLY","One launch boost does not qualify")
	elif kind=="extra":
		check(r.hull.stern_boost_count>1 and outcome=="EXTRA BURN","A faster multi-burn run does not qualify")
	else:
		check(r.hull.stern_boost_count==0 and outcome=="JET NOT USED","Coasting stays safe but does not qualify")
	print("CAPE RESERVE ", JSON.stringify(receipt))
	return receipt

func launch_from_dock() -> void:
	if "--pad-entry" not in OS.get_cmdline_user_args():
		tap(KEY_Z)
		return
	for value: float in [0.3,1.0,0.9,0.0]:
		var event := InputEventJoypadMotion.new()
		event.device = 7
		event.axis = JOY_AXIS_TRIGGER_LEFT
		event.axis_value = value
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		if value==1.0 or value==0.9:
			check(g._pad_motion.z==0.0,"Launch trigger never becomes live reverse")
	check(g.cape_reserve_run and g.pad_prompt,"Controller launched advertised unranked stunt")

func go() -> void:
	visual = not OS.get_environment("BREAKWATER_PROOF").is_empty()
	if "--isolated-cape-reserve" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	var cfg := ConfigFile.new()
	cfg.set_value("solo_rides_v1","14_2_3",123.0)
	check(cfg.save(SLOT)==OK,"Seed isolated ranked record")
	var seed := FileAccess.get_file_as_bytes(SLOT)
	g=Game.instantiate()
	root.add_child(g)
	await physics_frame
	tap(KEY_Z)
	check(g.menu and not g.cape_reserve_run,"No Cape Reserve from a different course")
	for i in 4: tap(KEY_LEFT)
	check(g.route==14 and g.boat==0,"Select existing Black Cape from dock")
	if visual: await capture("reserve-dock")
	launch_from_dock()
	check(g.cape_reserve_run and g.boat==2 and g.run.tick==0 and not g.sandbox_run and g.cape_reserve_ignition_x<0.0,
		"Stunt uses a fresh, stock Rescue Runner")
	await arm("window")
	if visual:
		for i in 72: await physics_frame
		await capture("reserve-cleared")
	tap(KEY_R)
	check(g.cape_reserve_run and g.run.hull.stern_boost_count==0 and g.cape_reserve_ignition_x<0.0,"Retry resets exactly this stunt")
	if not visual:
		await arm("early")
		tap(KEY_R)
		await arm("extra")
		tap(KEY_R)
		await arm("coast")
	tap(KEY_ESCAPE)
	check(g.menu and g.route==14 and g.boat==0 and not g.cape_reserve_run,"Back restores original dock and selected hull")
	tap(KEY_ENTER)
	check(g._ranked_origin() and g.boat==0 and not g.cape_reserve_run,"Normal Black Cape departure remains available")
	check(FileAccess.get_file_as_bytes(SLOT)==seed,"No change to ranked record")
	print("CAPE RESERVE CHECKS ",checks-failures,"/",checks)
	quit(int(failures>0))
