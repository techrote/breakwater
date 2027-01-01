extends SceneTree
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var held := {}
var checks := 0
var failures := 0
var record: PackedByteArray
var visual := false

func _initialize() -> void: run_all.call_deferred()

func button(code: JoyButton, down: bool) -> void:
	if held.get(code,false)==down: return
	held[code]=down
	var e:=InputEventJoypadButton.new()
	e.device=7
	e.button_index=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code: JoyButton) -> void:
	button(code,true)
	button(code,false)

func analog(code: JoyAxis,value: float) -> void:
	var e:=InputEventJoypadMotion.new()
	e.device=7
	e.axis=code
	e.axis_value=value
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func capture(label: String) -> void:
	if not visual: return
	await process_frame
	await RenderingServer.frame_post_draw
	var path := OS.get_environment("BREAKWATER_PROOF").path_join(label+".png")
	check(root.get_texture().get_image().save_png(path)==OK,"Rendered "+label)

func key(code: Key) -> void:
	for down: bool in [true,false]:
		var e := InputEventKey.new()
		e.keycode=code
		e.physical_keycode=code
		e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func play(g: Node, dry_run: bool) -> void:
	check(g.menu and g.show_stunt_board and g.stunt_cursor==0,"Heroic selected on the live dispatch")
	tap(JOY_BUTTON_A)
	var r: Node = g.run
	check(not g.show_stunt_board and not g.menu and g.heroic_run and r.tick==0 and g._pad_motion.is_zero_approx(),
		"Board A launches the original native Heroic with neutral controls")
	var fired := false
	var contact := -1
	var bank := -1
	var target := RID()
	var matched_body := false
	var capture_crest := false
	analog(JOY_AXIS_TRIGGER_RIGHT,1.0)
	button(JOY_BUTTON_LEFT_SHOULDER,true)
	for i in range(2500):
		if not r.done.is_empty(): break
		var x: float = r.hull.position.x
		if not target.is_valid():
			for row: Dictionary in r.hazards.targets():
				if int(row.id)==1: target=row.body.get_rid()
		analog(JOY_AXIS_LEFT_X,-1.0 if not dry_run and x>=1160.0 and x<1330.0 else 0.0)
		if not dry_run and visual and not capture_crest and x>=1190.0:
			capture_crest=true
			await capture("dispatch-air-commit")
		if not dry_run and x>=1250.0 and not fired:
			button(JOY_BUTTON_RIGHT_SHOULDER,true)
			fired=true
		else: button(JOY_BUTTON_RIGHT_SHOULDER,false)
		await physics_frame
		var swat: Dictionary = r.hazards.last_bow_swat
		if contact<0 and not swat.is_empty() and int(swat.get("tick",-1))==r.tick:
			contact=r.tick
			matched_body=target.is_valid() and swat.rid==target and not r.hull.stern_supported
		if bank<0 and int(g.heroic_ledger.snapshot().base)>0: bank=r.tick
	analog(JOY_AXIS_TRIGGER_RIGHT,0.0)
	analog(JOY_AXIS_LEFT_X,0.0)
	button(JOY_BUTTON_LEFT_SHOULDER,false)
	button(JOY_BUTTON_RIGHT_SHOULDER,false)
	var score: Dictionary = g.heroic_ledger.snapshot()
	if dry_run:
		check(r.done=="HOME" and not fired and score.total==0,"A genuine missed commitment reaches home without a stunt award")
	else:
		check(r.done=="HOME" and r.crew.aboard()==2 and r.hull.stern_boost_count==1 and matched_body and contact>g._heroic_ignition and bank>contact and score.total==200,
			"Actual powered leap, native gull contact, braced landing, and both riders home")
	check(not g._ranked_origin() and FileAccess.get_file_as_bytes(SLOT)==record,"Stunt and no-jet run do not write ranked data")
	print("STUNT DISPATCH ",JSON.stringify({"no_jet":dry_run,"ignition":g._heroic_ignition,"contact":contact,"bank":bank,"time":r.tick,"crew":r.crew.aboard(),"result":r.done,"score":score.total}))
	for i in 72: await physics_frame
	await capture("dispatch-no-jet" if dry_run else "dispatch-stunt-home")
	tap(JOY_BUTTON_B)
	check(g.menu and g.show_stunt_board and g.stunt_cursor==0 and not g.heroic_run,"Back returns to the selected dispatch beyond the normal result")

func run_all() -> void:
	visual=not OS.get_environment("BREAKWATER_PROOF").is_empty()
	if "--isolated-stunt-dispatch" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	var seed := ConfigFile.new()
	seed.set_value("solo_rides_v1","3_2_3",112.0)
	check(seed.save(SLOT)==OK,"Seed isolated ranked record")
	record=FileAccess.get_file_as_bytes(SLOT)
	var g := Game.instantiate()
	root.add_child(g)
	await physics_frame
	key(KEY_4)
	tap(JOY_BUTTON_X)
	var chosen := Vector2i(g.route,g.boat)
	check(chosen==Vector2i(3,1),"Keep a non-default course/hull as the return berth")
	tap(JOY_BUTTON_Y)
	check(g.show_help,"Top still opens the existing Field Guide")
	tap(JOY_BUTTON_START)
	check(g.show_stunt_board and not g.show_help and g.menu,"Guide Start opens the dispatch, not Sluice")
	analog(JOY_AXIS_TRIGGER_LEFT,1.0)
	tap(JOY_BUTTON_DPAD_DOWN)
	check(g.stunt_cursor==2,"D-pad down moves to next row")
	tap(JOY_BUTTON_DPAD_RIGHT)
	check(g.stunt_cursor==3,"D-pad right selects the other job")
	tap(JOY_BUTTON_DPAD_UP)
	tap(JOY_BUTTON_DPAD_LEFT)
	check(g.stunt_cursor==0 and g._pad_motion.is_zero_approx(),"Directional input reselects first option and trigger cannot leak into launch")
	await capture("dispatch-board")
	analog(JOY_AXIS_TRIGGER_LEFT,0.0)
	await play(g,false)
	check(Vector2i(g.route,g.boat)==chosen,"Original course and hull restored on returning to dispatch")
	await play(g,true)
	# Verify the other real job starts without rerunning their proved courses.
	for index: int in range(1,8):
		key(KEY_1+index)
		var flags: Array = [g.heroic_run,g.fume_wing_run,g.cape_reserve_run,g.sluice_run,g.outer_bar_run and not g.heavy_crew_run,g.heavy_crew_run,g.still_mooring_run,g.sling_run]
		check(not g.menu and g.run.tick==0 and flags[index] and flags.count(true)==1 and not g._ranked_origin(),"Dispatch row starts exactly the correct existing optional mode")
		key(KEY_ESCAPE)
		check(g.menu and g.show_stunt_board and g.stunt_cursor==index and Vector2i(g.route,g.boat)==chosen,"Abort returns to the board without changing the originating dock")
	tap(JOY_BUTTON_B)
	check(g.menu and not g.show_stunt_board and Vector2i(g.route,g.boat)==chosen,"Board Back leaves the original dock, without quitting")
	key(KEY_F7)
	check(g.menu and g.show_stunt_board,"Keyboard opens the same board directly")
	key(KEY_ESCAPE)
	check(g.menu and not g.show_stunt_board and FileAccess.get_file_as_bytes(SLOT)==record,"Direct board path leaves ranked save intact")
	print("STUNT DISPATCH CHECKS ",checks-failures,"/",checks)
	quit(int(failures>0))
