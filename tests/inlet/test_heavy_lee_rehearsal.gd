extends SceneTree

const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var checks := 0
var failures := 0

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

func pad(button: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device=7
	event.button_index=button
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

func drive(g: Node, careful: bool) -> void:
	var run: Node=g.run
	var cues := {}
	check(g.heavy_lee_rehearsal and g.heavy_crew_run and run.crew.aboard()==4 and run.tick==0 and run.split==2,"Actual rehearsal starts loaded at halfway")
	check(run.hull.position.x>1800.0 and run.hull.position.x<2480.0 and not g._ranked_origin(),"Rehearsal is upstream of lee and unranked")
	axis(JOY_AXIS_TRIGGER_RIGHT,1.0)
	if careful: pad(JOY_BUTTON_LEFT_SHOULDER,true)
	for i in range(3600):
		if not run.done.is_empty(): break
		if careful:
			axis(JOY_AXIS_TRIGGER_RIGHT,0.55 if run.hull.position.x<2210.0 else 1.0)
			axis(JOY_AXIS_LEFT_X,clampf((-.10-run.hull.rotation)*2.0-run.hull.angular_velocity*.40,-1.0,1.0))
		var cue: String=g.heavy_lee_hint()
		if not cue.is_empty(): cues[cue]=true
		await physics_frame
	axis(JOY_AXIS_TRIGGER_RIGHT,0.0)
	axis(JOY_AXIS_LEFT_X,0.0)
	if careful: pad(JOY_BUTTON_LEFT_SHOULDER,false)
	if careful:
		check(run.done=="HOME" and run.crew.aboard()==4 and run.first_loss_tick<0,"Careful rehearsal comes home with four physical riders")
	else:
		check(run.crew.aboard()<4 and run.first_loss_tick>=0,"Unbraced rehearsal can fail physically")
	check(cues.has("LEE DRILL / EASE POWER + BRACE") and cues.size()>=4 and run.hull.stern_boost_count==0,"Saw actual passage and no hidden jet")
	print("LEE DRILL ",JSON.stringify({"careful":careful,"outcome":run.done,"held":run.crew.aboard(),"first_loss":run.first_loss_tick,"tick":run.tick,"cues":cues}))
	for i in 76: await physics_frame

func go() -> void:
	if not "--isolated-lee-rehearsal" in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2);return
	var config:=ConfigFile.new()
	config.set_value("course_clearances_v1","2",1)
	check(config.save(SLOT)==OK,"Seed disposable record")
	var original:=FileAccess.get_file_as_bytes(SLOT)
	var g:=Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await physics_frame
	var dock_route: int=g.route
	var dock_boat: int=g.boat
	key(KEY_T)
	# Seed only the prior result to exercise the result affordance, not a sailing claim.
	g.run.done="TOWED"
	g._end()
	check(not g.heavy_rehearsal_available(),"Cannot switch before result settles")
	for i in 76: await physics_frame
	key(KEY_I)
	check(not g.heavy_rehearsal_available(),"Inspect mode hides switch")
	key(KEY_I)
	check(g.heavy_rehearsal_available(),"Settled Heavy result offers rehearsal")
	key(KEY_N)
	await drive(g,true)
	key(KEY_ENTER)
	await drive(g,false)
	pad(JOY_BUTTON_DPAD_RIGHT,true)
	pad(JOY_BUTTON_DPAD_RIGHT,false)
	check(g.heavy_crew_run and not g.heavy_lee_rehearsal and g.run.crew.aboard()==4 and g.run.split==0,"D-pad next switches back to full start")
	key(KEY_ESCAPE)
	check(g.menu and g.route==dock_route and g.boat==dock_boat and not g.heavy_lee_rehearsal,"Dock selection restored")
	check(FileAccess.get_file_as_bytes(SLOT)==original,"Record bytes unchanged")
	key(KEY_Y)
	check(not g.heavy_rehearsal_available() and not g.heavy_lee_rehearsal and g.run.crew.aboard()==2,"Two-rider run does not inherit rehearsal")
	print("LEE REHEARSAL CHECKS ",checks-failures,"/",checks)
	quit(int(failures>0))
