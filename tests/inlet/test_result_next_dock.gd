extends SceneTree
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var button_state := {}
var failures := 0
var checks := 0

func _initialize() -> void: run_all.call_deferred()

func press(code: JoyButton, active: bool) -> void:
	if button_state.get(code,false)==active: return
	button_state[code]=active
	var e:=InputEventJoypadButton.new()
	e.device=7
	e.button_index=code
	e.pressed=active
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code: JoyButton) -> void:
	press(code,true)
	press(code,false)

func axis(value: float) -> void:
	var e:=InputEventJoypadMotion.new()
	e.device=7
	e.axis=JOY_AXIS_TRIGGER_RIGHT
	e.axis_value=value
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func key(n: Key) -> void:
	for active in [true,false]:
		var e := InputEventKey.new()
		e.physical_keycode=n
		e.keycode=n
		e.pressed=active
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func arm(boat: int, method: int) -> Dictionary:
	var g:=Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await physics_frame
	for i in 4: tap(JOY_BUTTON_DPAD_LEFT)
	for i in boat: tap(JOY_BUTTON_X)
	tap(JOY_BUTTON_A)
	var r:Node=g.run
	check(g.route==14 and g.boat==boat and not g.menu and g._ranked_origin(),"Ranked Black Cape start")
	press(JOY_BUTTON_LEFT_SHOULDER,true)
	axis(1.0)
	for i in 4000:
		if r.done!="": break
		await physics_frame
	axis(0)
	press(JOY_BUTTON_LEFT_SHOULDER,false)
	var finish:=int(r.tick)
	check(r.done=="HOME" and r.crew.aboard()==2 and g._eligible_for_best(),"Clean close before menu transitions")
	for i in 85: await physics_frame
	check(paused and g._finish_wait==0.0,"Results screen settles before navigation")
	tap(JOY_BUTTON_Y)
	check(g.result_inspect and paused and g.run==r and r.tick==finish,"Y opens completed run inspection")
	tap(JOY_BUTTON_DPAD_RIGHT)
	check(g.result_inspect and paused and g.run==r,"Next dock does not dismiss inspection")
	tap(JOY_BUTTON_Y)
	check(not g.result_inspect and paused and r.tick==finish,"Y closes inspection with clock unchanged")
	if method==0:
		key(KEY_N)
	elif method==1:
		tap(JOY_BUTTON_DPAD_RIGHT)
	else:
		tap(JOY_BUTTON_B)
		check(not paused and g.menu and g.route==14 and g.boat==boat,"B returns to same route dock")
		tap(JOY_BUTTON_DPAD_RIGHT)
	check(not paused and g.menu and g.route==15 and g.boat==boat,"Next dock not running and preserves hull")
	tap(JOY_BUTTON_A)
	check(not g.menu and not paused and g.route==15 and g._ranked_origin() and g.run.tick==0 and g.run.crew.aboard()==2,"Fresh ranked Fume Bank launch")
	var result={"method":method,"boat":boat,"finish":finish,"next_route":g.route}
	print("RESULTNAV ",JSON.stringify(result))
	paused=false
	g.queue_free()
	await process_frame
	await physics_frame
	return result

func run_all() -> void:
	if "--isolated-bell-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	for boat:int in [0,2]:
		for hold:int in [0,1,2]:
			await arm(boat,hold)
	print("RESULTNAV CHECKS ",checks," failures ",failures)
	quit(int(failures>0))

