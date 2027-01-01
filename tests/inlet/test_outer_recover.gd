extends SceneTree
const Game := preload("res://breakwater.tscn")
const Sea := preload("res://scripts/inlet/swell.gd")
const SLOT := "user://inlet-times.cfg"
var game: Node
var failures := 0
var checks := 0

func _initialize() -> void: run_test.call_deferred()
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
func key(code: Key) -> void:
	for down: bool in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
func axis(which: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = which
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()
func shoulder(which: JoyButton, value: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = which
	event.pressed = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()
func capture(label: String) -> void:
	var output := OS.get_environment("BREAKWATER_PROOF")
	if output.is_empty(): return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(output.path_join(label+".png"))==OK,"Saved "+label)
func drive(arm: String) -> Dictionary:
	var r: Node = game.run
	var sling: Node = game.sling
	var jet_tick := -1
	var lift_tick := -1
	var land_tick := -1
	var splash_tick := -1
	var first_body := 0
	var tow_seen := false
	var shown := {}
	var phases: Array[String] = []
	var old_hull_x: float = r.hull.position.x
	axis(JOY_AXIS_TRIGGER_RIGHT,1.0)
	while r.done.is_empty() and r.tick<4000:
		var x: float = r.hull.position.x
		var jet_x: float = game.OUTER_LAUNCH_LEAD if arm=="clean" else 2610.0
		if arm=="recover" and game.outer_guidance_ready():
			if old_hull_x<game.OUTER_LAUNCH_LEAD-95.0 and x>=game.OUTER_LAUNCH_LEAD-95.0:
				shown["lead"]=r.tick
				await capture("outer-lead-live")
			if old_hull_x<game.OUTER_LANDING_EDGE.x+30.0 and x>=game.OUTER_LANDING_EDGE.x+30.0:
				shown["landing"]=r.tick
				await capture("outer-landing-live")
		old_hull_x=x
		if jet_tick<0 and x>=jet_x: jet_tick=r.tick
		shoulder(JOY_BUTTON_RIGHT_SHOULDER,jet_tick>=0 and r.tick<jet_tick+10)
		var loose := x>=jet_x and x<jet_x+5.0 and sling.rider==null
		var pitch := clampf((-.10-r.hull.rotation)*2.0-r.hull.angular_velocity*.40,-1.0,1.0) if not loose else 0.0
		axis(JOY_AXIS_LEFT_X,signf(pitch)*(.18+.82*absf(pitch)) if absf(pitch)>0.00001 else 0.0)
		shoulder(JOY_BUTTON_LEFT_SHOULDER,not loose and not (arm=="press-on" and sling.rider!=null))
		if jet_tick>=0 and lift_tick<0 and r.hull.air_time>.08: lift_tick=r.tick
		if lift_tick>=0 and land_tick<0 and r.hull.landing_force>.28: land_tick=r.tick
		if sling.rider!=null:
			if first_body==0: first_body=sling.rider.vest.get_instance_id()
			if splash_tick<0 and sling.rider.splashed: splash_tick=r.tick
			if arm=="recover":
				var guide: Dictionary = sling.outer_approach()
				if not guide.is_empty() and str(guide.phase) not in phases:
					phases.append(guide.phase)
					var same_anchor: bool = Vector2(guide.anchor).is_equal_approx(sling.cleat())
					var same_offset: bool = Vector2(guide.span).is_equal_approx(sling.rider.vest.global_position-sling.cleat())
					check(same_anchor and same_offset,"World guidance follows the same cleat and live vest")
				if guide.get("phase","")=="TOO FAST" and absf(Vector2(guide.span).x)>6.0 and not shown.has("ease"):
					shown["ease"]=r.tick
					await capture("outer-sling-ease")
				var thrust := 1.0
				if not sling.secured and not sling.rider.root_broken:
					var desired := clampf((sling._delta().x-5.0)*2.0,-62.0,62.0)
					thrust=clampf((desired-r.hull.linear_velocity.x)*.022,-.75,.75)
				axis(JOY_AXIS_TRIGGER_RIGHT,maxf(0.0,thrust))
				axis(JOY_AXIS_TRIGGER_LEFT,maxf(0.0,-thrust))
				if not tow_seen and sling.secured:
					tow_seen=true
					await capture("outer-return-sling-pickup")
		await physics_frame
	axis(JOY_AXIS_TRIGGER_RIGHT,0.0)
	axis(JOY_AXIS_TRIGGER_LEFT,0.0)
	axis(JOY_AXIS_LEFT_X,0.0)
	shoulder(JOY_BUTTON_LEFT_SHOULDER,false)
	shoulder(JOY_BUTTON_RIGHT_SHOULDER,false)
	var span: float = sling._delta().length() if sling.rider!=null else -1.0
	var row := {"arm":arm,"done":r.done,"crew":r.crew.aboard(),"tick":r.tick,"half":game.soft_deck_outcome(),
		"jet":jet_tick,"burns":r.hull.stern_boost_count,"lift":lift_tick,"land":land_tick,"loss":r.first_loss_tick,
		"cause":r.loss_cause,"splash":splash_tick,"secure":sling.secure_tick,"outcome":sling.outcome,
		"span":span,"guide_frames":shown,"guide_phases":phases,"same_vest":first_body!=0 and first_body==sling.body_id and first_body==sling.rider.vest.get_instance_id()}
	print("OUTER SLING ",JSON.stringify(row))
	if arm=="recover":
		for i in 95:
			if game._finish_wait==0.0: break
			await physics_frame
		await capture("outer-return-sling-home")
	return row

func run_test() -> void:
	if "--isolated-outer-return" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	var cfg := ConfigFile.new()
	cfg.set_value("course_clearances_v1","2",1)
	check(cfg.save(SLOT)==OK,"Seed isolated ranked slot")
	var seed := FileAccess.get_file_as_bytes(SLOT)
	game=Game.instantiate()
	root.add_child(game)
	await physics_frame
	var dock := Vector2i(game.route,game.boat)
	key(KEY_Y)
	check(game.soft_deck_enabled() and not game._ranked_origin(),"Ordinary dock Y launches unranked two-crew Outer Bar")
	check(not game.outer_guidance_ready(),"Lead and landing guide do not activate at launch before halfway")
	var subset := OS.get_environment("BREAKWATER_PROOF")
	if subset.is_empty():
		var intact: Dictionary = await drive("clean")
		check(intact.done=="HOME" and intact.crew==2 and intact.loss<0 and intact.burns==1 and intact.lift>intact.jet and intact.land>intact.lift,"A real wave jet, followed by a landing, brings both riders home")
		key(KEY_R)
		check(game.sling.rider==null and game.run.tick==0 and game.run.crew.aboard()==2,"Retry starts at dock departure with both original seats")
	var rescued: Dictionary = await drive("recover")
	check(rescued.done=="HOME" and rescued.crew==1 and rescued.outcome=="RIDER BROUGHT HOME" and game.outer_sling_home(),"One original rider seated and the other in a physical tow count as a sling rescue")
	check(rescued.burns==1 and rescued.lift>rescued.jet and rescued.land>rescued.lift and rescued.loss>=rescued.land and rescued.cause=="HARD LANDING","Launch, jet, airy encounter and real adverse landing")
	check(rescued.half=="SOFT SPLIT CLEARED" and rescued.splash>rescued.loss and rescued.secure>rescued.splash,"Both passed halfway; secure only after the original overboard rider splashes")
	check(rescued.same_vest and rescued.span>=0.0 and rescued.span<84.0 and not game.sling.rider.root_broken,"Same intact vest arrived within actual line reach")
	check(rescued.guide_frames.lead<rescued.jet and rescued.guide_frames.landing>rescued.jet,"Wave marks enter during the actual lead and after jet commitment")
	check("PICKUP" in rescued.guide_phases and "TOW" in rescued.guide_phases and rescued.guide_frames.has("ease"),"Observe fast approach, matching-speed pickup and tow from the physical guide")
	if subset.is_empty():
		key(KEY_R)
		var missed: Dictionary = await drive("press-on")
		check(missed.done=="HOME" and missed.crew<2 and missed.loss>=0 and not game.outer_sling_home() and missed.secure<0,"Pressing on without brace after the same jump does not earn a recovery")
	key(KEY_ESCAPE)
	check(game.menu and game.sling==null and not game.outer_guidance_ready() and Vector2i(game.route,game.boat)==dock,"Back restores the original dock and disposes of the equipment")
	check(FileAccess.get_file_as_bytes(SLOT)==seed,"Ranked profile bytes unchanged")
	game.queue_free()
	await process_frame
	print("OUTER SLING CHECKS ",checks-failures,"/",checks)
	quit(int(failures>0))
