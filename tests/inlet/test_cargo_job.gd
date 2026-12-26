extends SceneTree
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var checks := 0
var failures := 0
var visual := false
var controller := OS.get_environment("BREAKWATER_CARGO_GAMEPAD") == "1"
var g: Node
var queued_frames := 0
func _initialize() -> void: main.call_deferred()
func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)

func button(b: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device=7
	event.button_index=b
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func pad_tap(b: JoyButton) -> void:
	button(b,true)
	button(b,false)

func key(k: Key, down: bool) -> void:
	if controller:
		var buttons := {KEY_E:JOY_BUTTON_X,KEY_CTRL:JOY_BUTTON_LEFT_STICK,KEY_SPACE:JOY_BUTTON_LEFT_SHOULDER,
			KEY_F3:JOY_BUTTON_DPAD_DOWN,KEY_ENTER:JOY_BUTTON_A}
		if buttons.has(k):
			button(buttons[k],down)
			return
		if k in [KEY_W,KEY_S]:
			var motion := InputEventJoypadMotion.new()
			motion.device=7
			motion.axis=JOY_AXIS_TRIGGER_RIGHT if k==KEY_W else JOY_AXIS_TRIGGER_LEFT
			motion.axis_value=1.0 if down else 0.0
			Input.parse_input_event(motion)
			Input.flush_buffered_events()
			return
	var e := InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(k: Key) -> void:
	key(k,true)
	key(k,false)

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

func receiver_negative(c) -> void:
	# A different native body inside the sensor cannot impersonate cargo.
	var other := RigidBody2D.new()
	other.position = c.berth_receiver.position
	other.freeze = true
	other.collision_layer = c.LAYER
	other.collision_mask = 0
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 4.0
	shape.shape = circle
	other.add_child(shape)
	c.add_child(other)
	for i in 3: await physics_frame
	check(c.berth_receiver.overlaps_body(other), "Rapier receiver saw wrong native body")
	check(not c._receiver_has_cargo(other) and not c._receiver_has_cargo(c.crate),
		"Wrong overlapping body does not substitute for the original crate")
	other.queue_free()

func drive(arm: String, settling: int) -> void:
	var c = g.cargo_job
	var id: RID = c.crate.get_rid()
	var mass: float = c.crate.mass
	check(g.cargo_run and not g._ranked_origin() and not g.sandbox_run and g._reference_splits.is_empty(),"Trial exclusive and unranked")
	check(c.crate is RigidBody2D and c.crate.collision_layer==512 and (g.run.hull.collision_mask&512)!=0,"Native cargo layers")
	if arm=="empty": await receiver_negative(c)
	for i in settling:
		await physics_frame
	if controller:
		button(JOY_BUTTON_X,true)
		check(g._want_cargo,"A new cargo button edge queues one action")
		g._want_cargo=false
		button(JOY_BUTTON_X,true)
		check(not g._want_cargo,"A repeated held press does not queue again")
		button(JOY_BUTTON_X,false)
	tap(KEY_E)
	await physics_frame
	await physics_frame
	check(not c.picked and not is_instance_valid(c.link),"Out of reach E cannot attach")
	key(KEY_SPACE,true)
	key(KEY_CTRL,true)
	key(KEY_W,true)
	var loaded := false
	var dropped := false
	var captured_settle := false
	for i in 1200:
		await physics_frame
		if g.run.done!="": break
		if arm=="safe" and not captured_settle and c.settle_ticks>=6:
			check(c.status_text() == "BERTH HOLD %02d/%02d" % [c.settle_ticks,c.SETTLE],
				"Live berth cue follows native custody dwell, not release or approach")
			queue_capture("03-loose-settle")
			captured_settle = true
		if i%100==99: dump(arm+"-progress")
		if not loaded and c.ready_to_pick and arm!="empty":
			dump(arm+"-reach")
			tap(KEY_E)
			await physics_frame
			await physics_frame
			loaded = true
			if controller:
				check(g.precision_throttle and g.pad_prompt and g._throw_input==0,"Pad precision active; cargo did not queue a throw")
			check(c.picked and is_instance_valid(c.link) and c.link.get_node_or_null(c.link.node_b)==c.crate and c.link.get_node_or_null(c.link.node_a)==g.run.hull,"Actual native joint connects both original bodies")
			check(c.crate.get_rid()==id and c.crate.mass==mass,"Pickup retained native identity and mass")
			if arm=="safe":
				await capture("02-secured")
		if loaded and not dropped:
			if arm=="rush":
				key(KEY_CTRL,false)
				if c.crate.position.x>=465.0:
					dump("rush-drop")
					tap(KEY_E)
					dropped = true
			if arm=="early" and c.crate.position.x>319:
				dump("early-drop")
				tap(KEY_E)
				dropped = true
			elif arm in ["safe","blind"] and c.crate.position.x>=416.0:
				key(KEY_W,false)
				# Braking has real distance. Remain braced and wait for the
				# same body to be slow inside the berth, not merely hull x.
				if c.crate.linear_velocity.x>33.0: key(KEY_S,true)
				else: key(KEY_S,false)
				if c.unload_ready:
					check(c.berth_receiver.overlaps_body(c.crate), "Ordinary approach put the original crate inside the native receiver")
					if arm=="blind": c.berth_receiver.set_collision_mask_value(10,false)
					dump("safe-drop")
					tap(KEY_E)
					dropped = true
					key(KEY_S,false)
		if arm=="blind" and dropped and i>7 and c.loose and not c.berth_receiver.overlaps_body(c.crate):
			# Use the same ordinary approach/release control policy. Disable
			# only receiver sensing, not the physical trajectory.
			for j in c.SETTLE+3: await physics_frame
			break
	if arm!="empty" and arm!="held":
		check(loaded and dropped and c.loose and not is_instance_valid(c.link),"Used separate native secure and release edges")
		check(c.crate.get_rid()==id and c.crate.mass==mass,"Release retained native identity and mass")
	if arm=="safe":
		check(c.status_text()=="CARGO SECURED", "Success cue appears only after native custody")
		check(g.run.done=="CARGO DELIVERED" and c.settle_ticks==c.SETTLE and c._in_berth(g.run.sea) and c._receiver_has_cargo(c.crate) and is_instance_valid(c.berth_latch) and c.berth_latch.get_node_or_null(c.berth_latch.node_b)==c.crate,"Same freed body physically settled between berth posts")
	elif arm=="blind":
		check(c._in_berth(g.run.sea) and c.crate.linear_velocity.length()<=c.UNLOAD_SPEED
			and absf(c.crate.rotation)<0.65 and c.crate.position.x>=c.secured_x+84.0,
			"Matched release still meets the geometry, speed, angle and distance criteria")
		check(g.run.done=="" and c.settle_ticks==0 and not is_instance_valid(c.berth_latch),
			"Without native receiver sensing the same release cannot earn credit")
		check(c.status_text()=="CRATE LOOSE / WATCH THE POSTS","Receiver-disabled release does not show any custody progress")
	elif arm=="early":
		check(g.run.done=="CARGO LOST" and c.settle_ticks==0,"Premature drop cannot score")
	elif arm=="rush":
		check(g.run.done=="CARGO LOST" and c.settle_ticks==0,"Fast in-berth release spills past the boom")
	elif arm=="held":
		check(g.run.done=="BERTH MISSED" and c.picked and not c.loose and is_instance_valid(c.link),"Still-attached cargo cannot score even crossing receiver")
	else:
		check(g.run.done=="CRATE NOT RECOVERED" and not c.picked and not c.loose,"Boat crossing alone cannot deliver cargo")
	if arm!="blind":
		var expected: Dictionary = {
			"safe": "CRATE HELD IN THE BERTH",
			"early": "RELEASE SLOW AND LEVEL BETWEEN POSTS",
			"rush": "RELEASE SLOW AND LEVEL BETWEEN POSTS",
			"held": "RELEASE THE CRATE BEFORE THE FAR POST",
			"empty": "MATCH CRATE SPEED TO SECURE THE TOW",
		}
		check(g.hud.cargo_result_hint(g.run.done)==expected[arm],"Debrief teaches the correct step for "+arm)
	dump(arm+"-result")
	for k in [KEY_W,KEY_S,KEY_CTRL,KEY_SPACE]: key(k,false)
	if arm=="safe":
		var berth_at: Vector2 = c.crate.position
		for i in 65:
			await physics_frame
		check(c.crate.get_rid()==id and c.crate.position.distance_to(berth_at)<3.0,"Berth actually holds the same crate through results")
		await capture("04-delivered")
		if visual: check(captured_settle and queued_frames==0, "Captured the free settling phase without stopping physics")

func main() -> void:
	visual = not OS.get_environment("BREAKWATER_PROOF").is_empty()
	if "--isolated-cargo-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		push_error("Use an explicit, empty isolated cargo profile")
		quit(2)
		return
	var cfg := ConfigFile.new()
	cfg.set_value("solo_rides_v1","5_2_3",121.0)
	cfg.set_value("solo_splits_v1","5_2_3",[111,222,333])
	cfg.set_value("course_clearances_v1","5",1)
	check(cfg.save(SLOT)==OK,"Seeded test-only normal records")
	var seeded := FileAccess.get_file_as_bytes(SLOT)
	g=Game.instantiate()
	root.add_child(g)
	await physics_frame
	# Different dock selections and active Lab toggles must not leak into Cargo.
	tap(KEY_4)
	tap(KEY_TAB)
	var before := Vector2i(g.route,g.boat)
	for k in [KEY_K,KEY_J,KEY_L,KEY_U]: tap(k)
	await capture("01-dock")
	if controller:
		pad_tap(JOY_BUTTON_Y)
		pad_tap(JOY_BUTTON_DPAD_DOWN)
		check(g.menu and g.show_help and not g.cargo_run,"Guide blocks D-pad departure")
		pad_tap(JOY_BUTTON_B)
		check(g.menu and not g.show_help,"B closes guide before departure")
	tap(KEY_F3)
	if controller:
		check(g.pad_prompt and g.hud.cargo_controls().contains("LEFT SECURE"),"Unknown pads see the positional pickup prompt")
		check(g.face_caption_for("Xbox",JOY_BUTTON_X)=="X","Xbox cargo caption is X")
		pad_tap(JOY_BUTTON_START)
		pad_tap(JOY_BUTTON_X)
		check(g.frozen and not g._want_cargo and g._throw_input==0,"Pause blocks cargo and throw")
		pad_tap(JOY_BUTTON_START)
	for arm in (["safe"] if visual or controller else ["safe","blind","early","rush","held","empty","safe"]):
		var id: RID=g.cargo_job.crate.get_rid()
		await drive(arm,60 if checks>40 else 0)
		check(FileAccess.get_file_as_bytes(SLOT)==seeded,"Normal PB, splits and medals are byte-identical")
		if arm != "safe":
			tap(KEY_N)
			check(g.cargo_run and not g.menu and not g.lee_tow,"A non-delivery cannot advance into Lee Tow")
		tap(KEY_ENTER if arm=="safe" else KEY_R)
		await physics_frame
		check(g.cargo_run and not g.cargo_job.picked and g.cargo_job.crate.get_rid()!=id and g.run.tick==0,"Retry clears native cargo generation and input")
	tap(KEY_ESCAPE)
	check(g.menu and not g.cargo_run and g.cargo_job==null and Vector2i(g.route,g.boat)==before,"Dock restores former course and craft")
	# Follow a real settled result into the harder route, not a synthetic result.
	tap(KEY_F3)
	if controller: pad_tap(JOY_BUTTON_DPAD_RIGHT)
	else: tap(KEY_N)
	check(not g.lee_tow and g.run.tick==0,"Follow-up shortcut is inert underway")
	await drive("safe",0)
	for i in 90:
		if g._finish_wait<=0.0: break
		await physics_frame
	var delivered_id: RID = g.cargo_job.crate.get_rid()
	check(g.run.done=="CARGO DELIVERED" and g._finish_wait<=0.0,"Real Cargo Recovery result is settled")
	await capture("05-follow-up-offer")
	if controller: pad_tap(JOY_BUTTON_DPAD_RIGHT)
	else: tap(KEY_N)
	check(g.lee_tow and g.cargo_run and g.cargo_job.lee_tow and g.run.tick==0,"Next job starts fresh Lee Tow from the settled result")
	check(g.cargo_job.crate.get_rid()!=delivered_id and not g.cargo_job.picked and g.run.crew.aboard()==2 and not g._ranked_origin(),"Fresh native crate and crew, still unranked")
	if controller: pad_tap(JOY_BUTTON_START)
	else: tap(KEY_P)
	await capture("06-lee-tow-start")
	if controller: pad_tap(JOY_BUTTON_B)
	else: tap(KEY_ESCAPE)
	check(g.menu and not g.cargo_run and g.cargo_job==null and Vector2i(g.route,g.boat)==before,"Exiting Lee Tow returns to the original dock")
	check(FileAccess.get_file_as_bytes(SLOT)==seeded,"Both jobs leave all seeded campaign records untouched")
	for k in [KEY_O,KEY_Y,KEY_T]:
		tap(k)
		check(not g.menu and not g.cargo_run and g.cargo_job==null and (g.dive_survey_run if k==KEY_O else g.outer_bar_run),"Existing side mode still launches")
		tap(KEY_ESCAPE)
	g.queue_free()
	await process_frame
	print("CARGO CHECKS ",checks-failures,"/",checks," input=","pad" if controller else "keyboard")
	quit(int(failures>0))
