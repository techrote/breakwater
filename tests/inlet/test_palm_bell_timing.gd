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

func arm(delay: int) -> void:
	var g:=Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await physics_frame
	tap(JOY_BUTTON_A)
	var r:Node=g.run
	check(not g.menu and g._ranked_origin() and g.route==0 and r.tick==0 and r.crew.aboard()==2,"Fresh ranked start")
	press(JOY_BUTTON_LEFT_SHOULDER,true)
	axis(1.0)
	var cue:=-1
	var last:=-1
	var count:=0
	var pulse:=-1
	var hint:=""
	var supported:=false
	var x:=0.0
	for i in 3000:
		if r.done!="": break
		var h:String=g.palm_bell_hint()
		if h=="RISING / TAP RB":
			if cue<0: cue=r.tick
			last=r.tick
			count+=1
		if delay>=0 and cue>=0 and r.tick==cue+delay and pulse<0:
			pulse=r.tick
			hint=h
			supported=r.hull.stern_supported
			x=r.hull.position.x
			press(JOY_BUTTON_RIGHT_SHOULDER,true)
		else:
			press(JOY_BUTTON_RIGHT_SHOULDER,false)
		await physics_frame
	axis(0)
	press(JOY_BUTTON_LEFT_SHOULDER,false)
	press(JOY_BUTTON_RIGHT_SHOULDER,false)
	check(cue>=0 and count>0,"Normal controller cue")
	check(r.done=="HOME" and g.salvage.throw_count==0,"Ordinary full route")
	check(r.hull.stern_boost_count==int(delay>=0),"At most one intended jet")
	check(g._eligible_for_best()==(r.crew.aboard()==2),"Record filter")
	check(r.crew.aboard()==2 and g._eligible_for_best(),"Both passengers home, eligible")
	check(delay<0 or (delay<10)==(hint=="RISING / TAP RB"),"Late jets remain available after the bright hint")
	print("BELL ",JSON.stringify({"delay":delay,"cue":cue,"last":last,"count":count,"pulse":pulse,"hint":hint,"x":x,"supported":supported,"jets":r.hull.stern_boost_count,"tick":r.tick,"crew":r.crew.aboard(),"air":r.max_air,"loss":r.loss_cause,"eligible":g._eligible_for_best()}))
	g.queue_free()
	await process_frame
	await physics_frame

func run_all() -> void:
	if "--isolated-bell-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	for delay:int in [-1,0,5,10,15,25]:
		await arm(delay)
	print("BELL CHECKS ",checks," failures ",failures)
	quit(int(failures>0))
