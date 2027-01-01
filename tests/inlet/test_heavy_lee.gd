extends SceneTree

const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var checks := 0
var failures := 0
var visual := false

func _initialize() -> void: go.call_deferred()

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func key(code: Key) -> void:
	for down: bool in [true,false]:
		var event := InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=down
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func brace(down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device=7
	event.button_index=JOY_BUTTON_LEFT_SHOULDER
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func axis(control: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device=7
	event.axis=control
	event.axis_value=0.0 if is_zero_approx(value) else signf(value)*(.18+.82*absf(value))
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func frame(label: String) -> void:
	if not visual: return
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OS.get_environment("BREAKWATER_PROOF").path_join(label+".png"))==OK,"Rendered "+label)

func transfer(g: Node, careful: bool) -> void:
	key(KEY_T)
	var run: Node=g.run
	check(g.heavy_crew_run and run.sea.heavy_leeward and run.crew.aboard()==4 and run.tick==0,"Real dock T starts four seated in the separate lee route")
	check(not g._ranked_origin(),"Loaded transfer stays unranked")
	axis(JOY_AXIS_TRIGGER_RIGHT,1.0)
	if careful: brace(true)
	var cues := {}
	for i in range(5500):
		if not run.done.is_empty(): break
		if careful:
			axis(JOY_AXIS_LEFT_X,clampf((-.10-run.hull.rotation)*2.0-run.hull.angular_velocity*.40,-1.0,1.0))
		var cue: String=g.heavy_lee_hint()
		if not cue.is_empty() and not cues.has(cue):
			cues[cue]=run.tick
			if careful and cue.begins_with("AMBER"): await frame("heavy-amber")
			if careful and cue.begins_with("IN THE LEE"): await frame("heavy-lee")
			if careful and cue.begins_with("MINT"): await frame("heavy-mint")
		await physics_frame
	axis(JOY_AXIS_TRIGGER_RIGHT,0.0)
	axis(JOY_AXIS_LEFT_X,0.0)
	if careful: brace(false)
	check(cues.size()==3,"Approach, lee and re-entry cues seen during continuous native sailing")
	if careful:
		check(cues.has("AMBER / BRACED - ENTER LEE") and cues.has("IN THE LEE / KEEP HULL LEVEL") and cues.has("MINT / STAY BRACED"),"Careful control sees actual brace acknowledgement and phase advice")
		check(run.done=="HOME" and run.crew.aboard()==4 and run.first_loss_tick<0 and run.worst>1.0,"Braced route comes home with four through real hard water")
	else:
		check(cues.has("AMBER / HOLD LB TO BRACE") and cues.has("IN THE LEE / HOLD LB TO BRACE") and cues.has("MINT / HOLD LB TO BRACE"),"Unbraced control sees the actual gamepad binding in all phases")
		check(run.first_loss_tick>=0 and run.crew.aboard()<4,"Full throttle without brace/trim still loses riders")
	check(run.hull.stern_boost_count==0,"Neither line relies on a hidden boost")
	print("HEAVY LEE ",JSON.stringify({"careful":careful,"outcome":run.done,"held":run.crew.aboard(),"first_loss":run.first_loss_tick,"peak_slam":run.worst,"tick":run.tick,"cues":cues}))
	for i in 76: await physics_frame
	await frame("heavy-home" if careful else "heavy-unbraced")
	key(KEY_TAB)
	check(g.menu and not g.heavy_crew_run,"Result exits to the original dock")

func go() -> void:
	if not "--isolated-heavy-lee" in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2);return
	visual=not OS.get_environment("BREAKWATER_PROOF").is_empty()
	var config:=ConfigFile.new()
	config.set_value("course_clearances_v1","2",1)
	check(config.save(SLOT)==OK,"Seed an isolated record")
	var original:=FileAccess.get_file_as_bytes(SLOT)
	var g:=Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await physics_frame
	await transfer(g,true)
	await transfer(g,false)
	check(FileAccess.get_file_as_bytes(SLOT)==original,"Neither real result touches ranked record bytes")
	key(KEY_Y)
	check(g.outer_bar_run and not g.heavy_crew_run and not g.run.sea.heavy_leeward and g.heavy_lee_hint().is_empty(),"Two-rider trial has neither the new lee nor Heavy guidance")
	print("HEAVY LEE CHECKS ",checks-failures,"/",checks)
	quit(int(failures>0))
