extends SceneTree

const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var g: Node
var failed := 0
var done_checks := 0
var visual := false
func _initialize() -> void: run_trials.call_deferred()
func check(passed: bool, label: String) -> void:
	done_checks+=1
	if not passed:
		failed+=1
		push_error(label)
func tap(keycode: Key) -> void:
	for down: bool in [true,false]:
		var e := InputEventKey.new()
		e.keycode=keycode
		e.physical_keycode=keycode
		e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
func axis(which: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis=which
	e.axis_value=value
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func shoulder(pressed: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index=JOY_BUTTON_LEFT_SHOULDER
	e.pressed=pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func capture(label: String) -> void:
	if not visual: return
	await process_frame
	await RenderingServer.frame_post_draw
	var path := OS.get_environment("BREAKWATER_PROOF").path_join(label+".png")
	check(root.get_texture().get_image().save_png(path)==OK,"Rendered "+label)
func drive(careful: bool) -> void:
	shoulder(careful)
	axis(JOY_AXIS_TRIGGER_RIGHT,1.0)
	while g.run.done.is_empty() and g.run.split<2:
		var trim := 0.0
		if careful:
			trim=clampf((-.10-g.run.hull.rotation)*2.0-g.run.hull.angular_velocity*.40,-1.0,1.0)
		axis(JOY_AXIS_LEFT_X, signf(trim)*(.18+.82*absf(trim)) if absf(trim)>0.00001 else 0.0)
		await physics_frame
	axis(JOY_AXIS_TRIGGER_RIGHT,0.0)
	axis(JOY_AXIS_LEFT_X,0.0)
	shoulder(false)
func run_trials() -> void:
	visual=not OS.get_environment("BREAKWATER_PROOF").is_empty()
	if "--isolated-soft-deck-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	var cfg := ConfigFile.new()
	cfg.set_value("solo_rides_v1","2_2_3",199.0)
	cfg.set_value("course_clearances_v1","2",1)
	check(cfg.save(SLOT)==OK,"Seed scratch ranked slot")
	var seed:=FileAccess.get_file_as_bytes(SLOT)
	g=Game.instantiate()
	root.add_child(g)
	await physics_frame
	var dock:=Vector2i(g.route,g.boat)
	tap(KEY_Y)
	check(g.soft_deck_enabled() and not g._ranked_origin() and g.soft_deck_outcome()=="","Ordinary dock entry and live trial")
	await capture("soft-deck-start")
	await drive(true)
	var careful:float=g.run.worst
	check(g.run.done.is_empty() and g.run.split==2 and g.run.crew.aboard()==2 and g.soft_deck_outcome()=="SOFT SPLIT CLEARED","Live trimmed barge earns optional clearance")
	print("SOFT DECK CAREFUL ",[g.run.done,g.run.crew.aboard(),g.run.tick,careful,g.run.distance,g.soft_deck_outcome()])
	await capture("soft-deck-earned")
	var detail_clean: String = g.hud.outer_bar_detail(g.run) if g.hud.has_method("outer_bar_detail") else ""
	check(detail_clean.begins_with("AIR ") and detail_clean.ends_with("S ACTIVE"),"Clean line keeps flight and active-time detail")
	check(g.soft_deck_outcome()=="SOFT SPLIT CLEARED","The awarded split latches while the full run continues")
	tap(KEY_R)
	check(g.soft_deck_enabled() and g.run.worst==0.0 and g.soft_deck_outcome()=="","Retry clears optional result")
	await drive(false)
	check(g.run.split==2 and g.run.first_loss_tick>=0 and g.run.worst>careful and g.soft_deck_outcome()=="CREW SHORT AT HALFWAY","Live untrimmed line loses crew and earns no clearance")
	print("SOFT DECK UNSAFE ",[g.run.done,g.run.crew.aboard(),g.run.tick,g.run.worst,g.soft_deck_outcome()])
	await capture("soft-deck-missed")
	var tick: int = g.run.first_loss_tick
	var cause: String = g.run.loss_cause
	var detail: String = g.hud.outer_bar_detail(g.run) if g.hud.has_method("outer_bar_detail") else ""
	check(tick>=0 and not cause.is_empty() and detail.begins_with("FIRST LOSS ") and detail.ends_with(cause),"Outer Bar two-rider result reads the actual first loss")
	check(not g._eligible_for_best(),"Failed Outer Bar stays unranked")
	tap(KEY_ESCAPE)
	check(g.menu and Vector2i(g.route,g.boat)==dock and not g.soft_deck_enabled(),"Return to original dock")
	tap(KEY_T)
	check(g.heavy_crew_run and not g.soft_deck_enabled(),"Four-crew trial unaffected")
	check(FileAccess.get_file_as_bytes(SLOT)==seed,"Ranked file unchanged")
	print("SOFT DECK CHECKS ",done_checks-failed,"/",done_checks)
	quit(int(failed>0))
