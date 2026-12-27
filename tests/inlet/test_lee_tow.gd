extends SceneTree
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var checks := 0
var failures := 0
var visual := false
var g: Node
var queued_frames := 0
var cargo_id: RID
func _initialize() -> void: main.call_deferred()
func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)

func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(k: Key) -> void:
	key(k,true)
	key(k,false)

func pad_right() -> void:
	for down: bool in [true,false]:
		var e := InputEventJoypadButton.new()
		e.button_index=JOY_BUTTON_DPAD_RIGHT
		e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func pad_right_guide() -> void:
	for down: bool in [true,false]:
		var e := InputEventJoypadButton.new()
		e.button_index=JOY_BUTTON_Y
		e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func dump(arm: String) -> void:
	var c = g.cargo_job
	print("CARGO ",arm," tick=",g.run.tick," hull=",g.run.hull.position," hvel=",g.run.hull.linear_velocity," cargo=",c.crate.position," cvel=",c.crate.linear_velocity," angle=",c.crate.rotation," picked=",c.picked," loose=",c.loose," dwell=",c.settle_ticks," result=",g.run.done)

func capture(label: String) -> void:
	if not visual: return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.save_png(OS.get_environment("BREAKWATER_PROOF").path_join(label+".png"))==OK,"Saved real renderer "+label)

func queue_capture(label: String) -> void:
	if not visual: return
	queued_frames += 1
	RenderingServer.frame_post_draw.connect(func() -> void:
		var image := root.get_texture().get_image()
		check(image.save_png(OS.get_environment("BREAKWATER_PROOF").path_join(label+".png"))==OK,
			"Saved real renderer "+label)
		queued_frames -= 1
	, CONNECT_ONE_SHOT)


func arm(kind: String, offset: int = 0) -> void:
	var c = g.cargo_job
	var id: RID = c.crate.get_rid()
	var crew_before: int = g.run.crew.aboard()
	var pickup_x := 0.0
	var biggest_swell := 0.0
	var cut_w := false
	var dropped := false
	var rough := false
	var warned := false
	var lea := false
	var broke := false
	var reseated := false
	var first_haul := 0.0
	check(g.lee_tow and c.lee_tow and g.cargo_run and not g._ranked_origin() and crew_before==2,"Lee Tow is a separate two-crew unranked dock path")
	check(g.run.sea.energy(500)>g.run.sea.energy(780)*8 and c.berth_left>700,"Exposed group gives way to a genuinely lower-energy receiver")
	for j in offset: await physics_frame
	key(KEY_SPACE,true)
	key(KEY_CTRL,true)
	key(KEY_W,true)
	for i in 1280:
		await physics_frame
		if g.run.done!="": break
		if c.adrift and not broke:
			broke = true
			first_haul = c.secured_x
			check(g.run.done=="" and not c.loose and not is_instance_valid(c.link) and c.crate.get_rid()==id,"First real break leaves the same recoverable crate, not an unloaded scoring crate")
			queue_capture(kind+"-04-parted")
		if c.adrift and kind=="recover":
			key(KEY_CTRL,true)
			var hull: Node = g.run.hull
			var error: float = c.crate.position.x-c._tow_point().x
			var desired: float = clampf(c.crate.linear_velocity.x+error*1.9,-34.0,48.0)
			key(KEY_W,hull.linear_velocity.x<desired-3.0)
			key(KEY_S,hull.linear_velocity.x>desired+3.0)
			if c.ready_to_pick:
				check(c.status_text()=="LINE PARTED / E USE SPARE","Spare prompt requires the real pickup envelope")
				tap(KEY_E)
				await physics_frame
				await physics_frame
				reseated = c.spare_used and is_instance_valid(c.link) and c.link.get_node_or_null(c.link.node_b)==c.crate and c.secured_x==first_haul
				check(reseated,"Reattached the same body without resetting haul distance")
				key(KEY_S,false)
				key(KEY_W,true)
				queue_capture(kind+"-05-relinked")
			continue
		if c.adrift and kind=="rush": continue
		if not c.picked and c.ready_to_pick:
			pickup_x = c.crate.position.x
			tap(KEY_E)
			await physics_frame
			await physics_frame
			check(c.crate.get_rid()==id and is_instance_valid(c.link) and c.link.get_node_or_null(c.link.node_b)==c.crate,"Real pickup keeps original native crate and tow")
		if c.picked and not dropped and not c.loose:
			var cx: float = c.crate.position.x
			if cx>=310.0 and cx<365.0 and not warned:
				warned = true
				check(c.status_text()=="AMBER AHEAD / CTRL EASE OFF","Real tow receives advice before the wave group")
				check(c.status_text("X","L3")=="AMBER AHEAD / L3 EASE OFF","Pad cue names the correct control")
				queue_capture(kind+"-00-before-amber")
			if cx>=370.0 and not rough:
				rough = true
				if kind in ["rush","recover"]: key(KEY_CTRL,false)
				queue_capture(kind+"-01-rough-entry")
			if rough:
				var surface: float = g.run.sea.height(cx)
				biggest_swell = maxf(biggest_swell,absf(surface-236.0))
			if cx>=686.0 and not lea:
				lea = true
				check(c.crate.get_rid()==id and is_instance_valid(c.link),"Same native crate clears the exposed group while still in tow")
				queue_capture(kind+"-02-lee")
			if kind=="early" and cx>=410.0:
				tap(KEY_E)
				dropped = true
			elif cx>=c.berth_left-35.0 and kind!="rush":
				if not cut_w:
					cut_w = true
					key(KEY_W,false)
				key(KEY_S,c.crate.linear_velocity.x>31.0)
				if c.unload_ready:
					check(cx-pickup_x>450.0 and c.berth_receiver.overlaps_body(c.crate),"More than 450 pixels of same-body tow into native receiver")
					tap(KEY_E)
					dropped = true
					key(KEY_S,false)
			elif kind=="rush" and cx>=c.berth_right-20.0:
				tap(KEY_E)
				dropped = true
	if kind in ["safe","recover"]:
		if kind=="recover": check(broke and reseated and c.tow_breaks==1,"Precisely one native break and one recovered tow")
		check(g.run.done=="CARGO DELIVERED" and c.settle_ticks==c.SETTLE and c._receiver_has_cargo(c.crate) and c.berth_latch.get_node_or_null(c.berth_latch.node_b)==c.crate,"Safe tow delivered the same freely settled native crate")
		check(g.run.crew.aboard()==crew_before and warned and rough and lea and biggest_swell>8.0,"Safe tow crossed the live swell with both crew")
	elif kind=="rush":
		check(g.run.done=="TOW LINE PARTED" and c.adrift and broke and c.peak_immersion_speed>c.LEE_TOW_LIMIT and not is_instance_valid(c.berth_latch) and not c.spare_used,"Ignoring the free same crate loses custody beyond the approach")
	else:
		check(g.run.done=="CARGO LOST" and dropped and c.settle_ticks==0,"Premature release cannot earn credit")
	var expected := "CRATE HELD IN THE BERTH" if kind in ["safe","recover"] else ("EASE OFF BEFORE THE AMBER FLAGS" if kind=="rush" else "RELEASE SLOW AND LEVEL BETWEEN POSTS")
	check(g.hud.cargo_result_hint(g.run.done)==expected,"Debrief matches actual cargo outcome: "+kind)
	check(c.crate.get_rid()==id,"Result still refers to original crate")
	print("LEE TOW ",kind," breaks=",c.tow_breaks," spare=",c.spare_used," offset=",offset," tick=",g.run.tick," result=",g.run.done," crew=",g.run.crew.aboard()," x=",c.crate.position.x," pickup=",pickup_x," swell=",biggest_swell," reentry=",c.peak_immersion_speed)
	dump(kind+"-end")
	for k in [KEY_W,KEY_S,KEY_CTRL,KEY_SPACE]: key(k,false)
	if visual:
		for frame in 90:
			if g._finish_wait<=0.0: break
			await physics_frame
		check(g._finish_wait<=0.0 and not g.run.done.is_empty(), "Real result card finished its reveal delay")
	if kind=="rush" and visual:
		pad_right_guide()
		pad_right_guide()
	await capture(kind+"-03-result")


func main() -> void:
	visual = not OS.get_environment("BREAKWATER_PROOF").is_empty()
	if "--isolated-cargo-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	var cfg := ConfigFile.new()
	cfg.set_value("solo_rides_v1","5_2_3",121.0)
	cfg.set_value("solo_splits_v1","5_2_3",[111,222,333])
	cfg.set_value("course_clearances_v1","5",1)
	check(cfg.save(SLOT)==OK,"Seeded only isolated test records")
	var seeded := FileAccess.get_file_as_bytes(SLOT)
	g=Game.instantiate()
	root.add_child(g)
	await physics_frame
	tap(KEY_4)
	tap(KEY_TAB)
	var before := Vector2i(g.route,g.boat)
	await capture("00-dock")
	tap(KEY_F12)
	for spec in ([["recover",0]] if visual else [["safe",0],["recover",0],["rush",0],["early",0]]):
		var old: RID = g.cargo_job.crate.get_rid()
		await arm(spec[0],spec[1])
		check(FileAccess.get_file_as_bytes(SLOT)==seeded,"No ranked file writes")
		while g._finish_wait>0.0: await physics_frame
		if spec[0]=="rush":
			check(g.sheltered_cargo_available(),"Real parted tow offers sheltered practice")
			tap(KEY_I)
			tap(KEY_N)
			pad_right()
			check(g.lee_tow and g.result_inspect,"Inspect owns the controls")
			tap(KEY_I)
			if visual: pad_right()
			else: tap(KEY_N)
			await physics_frame
			check(g.cargo_run and not g.lee_tow and g.run.done=="" and g.cargo_job.crate.get_rid()!=old and g.cargo_job.berth_left==398.0 and not g._ranked_origin(),"Calm practice uses a fresh unranked sheltered job")
			check(not g.sheltered_cargo_available(),"No fallback offered during live sheltered run")
			tap(KEY_ESCAPE)
			check(g.menu and Vector2i(g.route,g.boat)==before and FileAccess.get_file_as_bytes(SLOT)==seeded,"Fallback keeps original dock and ranked bytes")
			tap(KEY_F12)
			continue
		check(g.sheltered_cargo_available()==(spec[0]=="early"),"Fallback offered only for failures")
		tap(KEY_R)
		await physics_frame
		check(g.lee_tow and g.cargo_job.crate.get_rid()!=old and g.run.tick==0,"Retry retains variant with new cargo body")
	tap(KEY_ESCAPE)
	check(g.menu and not g.cargo_run and not g.lee_tow and Vector2i(g.route,g.boat)==before,"Esc returns original route and boat")
	tap(KEY_F3)
	check(g.cargo_run and not g.lee_tow and g.cargo_job.berth_left==398.0,"F3 still enters unchanged short job")
	tap(KEY_ESCAPE)
	tap(KEY_ENTER)
	check(g._ranked_origin() and g.cargo_job==null and FileAccess.get_file_as_bytes(SLOT)==seeded,"Ordinary Enter remains ranked")
	g.queue_free()
	await process_frame
	print("LEE CHECKS ",checks-failures,"/",checks)
	quit(int(failures>0))
