extends SceneTree

const Game := preload("res://breakwater.tscn")
const Haz := preload("res://scripts/inlet/hazards.gd")
const SLOT := "user://inlet-times.cfg"
var checks := 0
var failures := 0

func _initialize() -> void: go.call_deferred()

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	key(code,true)
	key(code,false)

func pad(code: JoyButton, pressed: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device=7
	e.button_index=code
	e.pressed=pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func pad_tap(code: JoyButton) -> void:
	pad(code,true)
	pad(code,false)

func go() -> void:
	if "--isolated-dispatch-expansion" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	var cfg := ConfigFile.new()
	cfg.set_value("solo_rides_v1","3_2_3",112.0)
	check(cfg.save(SLOT)==OK,"Seed isolated record")
	var seed := FileAccess.get_file_as_bytes(SLOT)
	var g := Game.instantiate()
	root.add_child(g)
	await physics_frame
	tap(KEY_4)
	tap(KEY_TAB)
	var chosen := Vector2i(g.route,g.boat)
	tap(KEY_F7)
	check(g.show_stunt_board and g.stunt_page()==0 and g.stunt_cursor==0,"First dispatch page retains normal start")
	tap(KEY_PAGEDOWN)
	check(g.stunt_cursor==8 and g.stunt_page()==1,"PageDown opens job page without starting anything")
	pad_tap(JOY_BUTTON_DPAD_UP)
	check(g.stunt_cursor==14,"Previous row wraps inside page two")
	pad_tap(JOY_BUTTON_DPAD_RIGHT)
	check(g.stunt_cursor==15,"Other column stays on page two")
	pad_tap(JOY_BUTTON_RIGHT_SHOULDER)
	check(g.stunt_cursor==17 and g.stunt_page()==2,"Shoulder clamps to final populated card")
	pad_tap(JOY_BUTTON_LEFT_SHOULDER)
	check(g.stunt_cursor==15 and g.stunt_page()==1,"Left shoulder restores last second-page selection")
	pad_tap(JOY_BUTTON_LEFT_SHOULDER)
	check(g.stunt_cursor==0 and g.stunt_page()==0,"Left shoulder restores last first-page selection")
	pad_tap(JOY_BUTTON_RIGHT_SHOULDER)
	check(g.stunt_cursor==15 and g.stunt_page()==1,"Right shoulder restores second-page selection")
	for slot in range(8):
		tap(KEY_1+slot)
		var flags: Array = [g.cargo_run and not g.lee_tow,g.cargo_run and g.lee_tow,
			g.dive_survey_run and not g.deep_survey_run,g.dive_survey_run and g.deep_survey_run,
			g.cinder_sample_run and g.route==Haz.CINDER_FERRY,g.cinder_sample_run and g.route==Haz.FUME_BANK,
			g.intercept_run and not g.heroic_run and not g.fume_wing_run,g.heavy_crew_run and g.heavy_lee_rehearsal]
		check(not g.menu and g.run.tick==0 and flags[slot] and flags.count(true)==1 and not g._ranked_origin(),
			"Page two slot %d has exact native job and unranked origin"%slot)
		if slot==0:
			var c = g.cargo_job
			var id: RID = c.crate.get_rid()
			key(KEY_SPACE,true)
			key(KEY_CTRL,true)
			key(KEY_W,true)
			for i in range(700):
				await physics_frame
				if c.ready_to_pick:
					tap(KEY_E)
					await physics_frame
					await physics_frame
					break
			key(KEY_W,false)
			key(KEY_CTRL,false)
			key(KEY_SPACE,false)
			check(c.picked and c.crate.get_rid()==id and is_instance_valid(c.link) and c.link.get_node_or_null(c.link.node_b)==c.crate,
				"Board cargo launch drives and attaches the actual native crate")
			print("DISPATCH CARGO ",JSON.stringify({"tick":g.run.tick,"picked":c.picked,"speed":g.run.hull.linear_velocity.x}))
		if slot==7:
			check(g.run.crew.aboard()==4 and g.run.split==2 and g.run.hull.position.x>1800.0,"Lee Drill starts natively at its loaded midpoint, not a normal run")
			tap(KEY_R)
			check(g.heavy_lee_rehearsal and g.run.tick==0 and g.run.crew.aboard()==4,"Drill retry retains midpoint")
		tap(KEY_ESCAPE)
		check(g.menu and g.show_stunt_board and g.stunt_cursor==slot+8 and Vector2i(g.route,g.boat)==chosen,
			"Job %d abort restores page and original dock"%slot)
	pad_tap(JOY_BUTTON_RIGHT_SHOULDER)
	check(g.stunt_cursor==17,"Remembered third-page selection")
	pad_tap(JOY_BUTTON_RIGHT_SHOULDER)
	check(g.stunt_cursor==0,"Return to remembered first-page selection")
	tap(KEY_1)
	check(g.heroic_run and not g.cargo_run and not g.heavy_crew_run,"Original first-page numeric job unchanged")
	tap(KEY_ESCAPE)
	tap(KEY_ESCAPE)
	check(g.menu and not g.show_stunt_board and Vector2i(g.route,g.boat)==chosen and FileAccess.get_file_as_bytes(SLOT)==seed,
		"Leave board without touching ranked data or original selection")
	g.queue_free()
	await process_frame
	print("DISPATCH EXPANSION CHECKS ",checks-failures,"/",checks)
	quit(int(failures>0))
