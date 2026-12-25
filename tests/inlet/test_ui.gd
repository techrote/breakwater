extends SceneTree

var failed := false

func _initialize() -> void:
	call_deferred("_exercise")

func expect(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func _exercise() -> void:
	var game = load("res://breakwater.tscn").instantiate()
	root.add_child(game)
	# Click regions and text stay inside the 640x360 logical viewport when
	# the whole viewport is downscaled or letterboxed.
	root.size = Vector2i(480,270)
	await process_frame
	await process_frame
	var hud = game.hud
	for i in 6:
		expect(hud.click(Vector2(18+102*i,253))==KEY_1+i,"Course button missing")
	game._key(KEY_LEFT)
	expect(game.route==17,"Course selector does not wrap left")
	game._key(KEY_RIGHT)
	expect(game.route==0,"Course selector does not wrap right")
	game._key(KEY_E)
	expect(game.route==6 and game.sector()==1,"Cannot enter sector two")
	game._key(KEY_E)
	game._key(KEY_6)
	expect(game.route==17 and game.sector()==2,"Cannot select last course")
	game._key(KEY_E)
	expect(game.route==0 and game.sector()==0,"Sector control does not wrap")
	game._key(KEY_I)
	expect(game.show_help,"Dock field guide did not open")
	game._key(KEY_ENTER)
	expect(game.show_help and game.menu,"Field guide allowed a run to launch")
	game._key(KEY_ESCAPE)
	expect(not game.show_help and game.menu,"Escape did not close just the field guide")
	game._key(KEY_4)
	expect(game.route==3,"Fowl Play cannot be selected")
	game._key(KEY_5)
	expect(game.route==4,"Dock 51 cannot be selected")
	game._key(KEY_1)
	var water_start: bool = game.water_effects
	game._key(KEY_F2)
	expect(game.water_effects!=water_start,"Water effects shortcut did not toggle")
	game._key(KEY_F2)
	expect(game.water_effects==water_start,"Water effects shortcut did not restore state")
	await process_frame
	await process_frame
	for label: String in hud.DOCK_DEMO_LABELS:
		expect(hud.DOCK_DEMO_X+6*label.length()+3<hud.DOCK_MUTE_X,"Takeover hint touches mute")
	# Normal mouse hit-testing shares the same logical coordinates as drawing.
	expect(hud.click(Vector2(hud.DOCK_MUTE_X+1,327))==KEY_M,"Mute button missing")
	for hull_x: float in [110.0,234.0,320.0,500.0]:
		var rect: Rect2i = hud._score_rect(hull_x)
		expect(Rect2i(0,30,640,140).encloses(rect),"Scorecard leaked into waterline area")
		expect(not rect.has_point(Vector2i(int(hull_x),80)),"Scorecard covers the hull-side frame")
		expect(rect.get_area()<362*158*0.65,"Scorecard not significantly smaller than stock")
	# Prevent persistence outside the configured scratch profile.
	expect(not FileAccess.file_exists(game.SLOT),"Expected a fresh profile")
	if failed:
		quit(1)
		return
	game._key(KEY_F)
	expect(game.demo_run and game.pilot=="full","Demo did not start")
	game._key(KEY_W)
	expect(game.demo_run and game.pilot=="","Takeover did not retain demo origin")
	expect(hud.departure_tip_visible("",false),"Fresh idle boat lost its departure tip")
	expect(not hud.departure_tip_visible(game.run.toast,false),"Takeover toast competes with the departure tip")
	expect(not hud.departure_tip_visible("",true),"Departure tip leaked into result card")
	game.run.done = "HOME"
	game.run.tick = 360
	game.run.stars = 3
	game._end()
	expect(game.best()==0.0 and game.cleared_count()==0 and not FileAccess.file_exists(game.SLOT),"Demo takeover set a solo record or clearance")
	game._key(KEY_ENTER)
	expect(not game.demo_run and game.pilot=="","Clean retry was not eligible")
	game.run.launched = true
	game._sample_active_time(Time.get_ticks_usec())
	game._pause(true)
	game._key(KEY_F)
	expect(not game.assist,"Cruise could change while paused")
	var held: int = game._active_us
	var before: int = game.run.tick
	await create_timer(0.1).timeout
	expect(game.run.tick==before and game._active_us==held,"Pause advanced race or active wall time")
	game._pause(false)
	expect(game._active_anchor>=0 and game._active_us==held,"Resume charged the paused interval")
	game._sample_active_time(game._active_anchor+5000)
	expect(game._active_us==held+5000,"Resume failed to account for active time")
	game.run.done = "HOME"
	game.run.tick = 366
	game.run.stars = 3
	game._end()
	expect(is_equal_approx(game.best(),6.1),"Solo record not stored by simulation time")
	expect(game.clearance(0)==3 and game.cleared_count()==1,"Solo clearance not counted")
	var persisted := ConfigFile.new()
	expect(persisted.load(game.SLOT)==OK and persisted.get_value(game.CLEARANCES,"0",0)==3,"Solo medal not saved")
	game._finish_wait = 0.0
	await process_frame
	await process_frame
	var box: Rect2i = hud._score_rect(game.run.hull.get_global_transform_with_canvas().origin.x)
	expect(hud.click(Vector2(box.position+Vector2i(11,80)))==KEY_ENTER,"Results drive target missed")
	expect(hud.click(Vector2(box.position+Vector2i(158,80)))==KEY_TAB,"Results dock target missed")
	expect(hud.click(Vector2(box.position+Vector2i(210,80)))==KEY_N,"Results next-course target missed")
	# Route 1 is pre-cleared in this local profile, so N should skip to route 2.
	game.records.set_value(game.CLEARANCES,"1",1)
	expect(hud._next_dock_label()=="N DOCK 03","Results did not announce the dock they open")
	game._key(KEY_N)
	expect(game.route==2 and game.menu,"Next course did not open the dock at first uncleared course")
	# Progression contracts over controlled finish states, not gameplay wins.
	for i in 18:
		game.records.set_value(game.CLEARANCES,str(i),1)
	game.records.set_value(game.CLEARANCES,"17",0)
	game.route = 17
	game._key(KEY_F)
	game.run.tick = 600
	game.run.done = "HOME"
	game.run.stars = 3
	game._end()
	# This fixture seeds a terminal result without playing its result delay.
	game._finish_wait = 0.0
	expect(game.clearance(17)==0 and game.cleared_count()==17,"Demo filled final clearance")
	expect(hud._next_dock_label()=="N THIS ROUTE","Final unranked result hid the outstanding course")
	game._key(KEY_N)
	expect(game.menu and game.route==17,"Next skipped the only uncleared course after a demo")
	game._key(KEY_ENTER)
	game.run.tick = 600
	game.run.done = "HOME"
	game.run.stars = 3
	game._end()
	# This fixture seeds a terminal result without playing its result delay.
	game._finish_wait = 0.0
	expect(game.cleared_count()==18,"Final ranked finish did not complete campaign")
	expect(hud._next_dock_label()=="N REVIEW","Completed campaign lost its Review label")
	game._key(KEY_N)
	expect(game.menu and game.route==0,"Completed campaign review did not wrap to Palm Cut")
	if "--ui-captures" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://breakwater-480x270-dock.png")
	root.remove_child(game)
	game.queue_free()
	await process_frame
	await process_frame
	print("BREAKWATER UI ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
