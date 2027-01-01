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

func axis(value: float, id := JOY_AXIS_TRIGGER_RIGHT) -> void:
	var e:=InputEventJoypadMotion.new()
	e.device=7
	e.axis=id
	e.axis_value=value
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func hotkey(code:Key, active:bool)->void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=active
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func key(code:Key)->void:
	hotkey(code,true)
	hotkey(code,false)

func arm(boat:int, careful:bool, method:int)->void:
	var g:=Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await physics_frame
	for i in 3:tap(JOY_BUTTON_DPAD_LEFT)
	for i in boat:tap(JOY_BUTTON_X)
	tap(JOY_BUTTON_A)
	var r:Node=g.run
	check(not g.menu and g.route==15 and g.boat==boat and g._ranked_origin(),"Fume Bank ranked start")
	press(JOY_BUTTON_LEFT_SHOULDER,true)
	if method==3: axis(1.0)
	var toggle:=KEY_Z if careful else KEY_F
	key(toggle)
	check(g.careful_cruise if careful else g.assist,"Cruise engaged")
	for i in 120:await physics_frame
	if method==0:axis(1.0)
	if method==1:axis(1.0,JOY_AXIS_TRIGGER_LEFT)
	if method==2:axis(0.45,JOY_AXIS_LEFT_X)
	if method==3:axis(0.9)
	if method==4:
		tap(JOY_BUTTON_START)
		check(g.frozen,"Paused")
		axis(1.0)
		axis(0.0)
		tap(JOY_BUTTON_START)
		check(not g.frozen,"Resumed")
	var active:bool=g.assist or g.careful_cruise
	check(active==(method>=2),"Fresh trigger edges only")
	axis(0.0)
	axis(0.0,JOY_AXIS_TRIGGER_LEFT)
	axis(0.0,JOY_AXIS_LEFT_X)
	check((g.assist or g.careful_cruise)==active,"Release preserves state")
	if not active:key(toggle)
	check(g.careful_cruise if careful else g.assist,"Cruise can be retained or re-engaged")
	check(r.done=="" and r.crew.aboard()==2 and g._ranked_origin(),"Still underway, two aboard, ranked origin")
	print("EDGE_CHECK ",JSON.stringify({"boat":boat,"careful":careful,"method":method,"cruise_after":active,"tick":r.tick,"crew":r.crew.aboard()}))
	press(JOY_BUTTON_LEFT_SHOULDER,false)
	g.queue_free()
	await process_frame
	await physics_frame

func run_all()->void:
	if "--isolated-bell-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	for method:int in [0,1,2,3,4]:
		await arm(0,false,method)
		await arm(2,true,method)
	print("CRUISE_EDGE_CHECKS ",checks," failures ",failures)
	quit(int(failures>0))
