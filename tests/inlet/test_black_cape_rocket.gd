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

func arm(boat: int, hold: int) -> Dictionary:
	var g:=Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await physics_frame
	for i in 4: tap(JOY_BUTTON_DPAD_LEFT)
	for i in boat: tap(JOY_BUTTON_X)
	tap(JOY_BUTTON_A)
	var r:Node=g.run
	check(not g.menu and g._ranked_origin() and g.route==14 and g.boat==boat and r.tick==0 and r.crew.aboard()==2,"Black Cape ranked start")
	press(JOY_BUTTON_LEFT_SHOULDER,true)
	var counts: Array[int] = []
	var seen:=0
	var held_ticks:=0
	var berths: Array[int]=[]
	axis(1.0)
	for i in 5000:
		if r.done!="": break
		var boost: bool = hold==1 or (hold==2 and int(r.tick)%90<15)
		press(JOY_BUTTON_RIGHT_SHOULDER,boost)
		if boost:held_ticks+=1
		await physics_frame
		if r.hull.stern_boost_count>seen:
			seen=r.hull.stern_boost_count
			counts.append(r.tick)
		if r.crew.aboard()!=2 and berths.is_empty():berths.append(r.tick)
	axis(0)
	press(JOY_BUTTON_LEFT_SHOULDER,false)
	press(JOY_BUTTON_RIGHT_SHOULDER,false)
	var row:Dictionary={"boat":boat,"policy":hold,"boost_trigger_ticks":counts,"held_ticks":held_ticks,"tick":r.tick,"crew":r.crew.aboard(),"outcome":r.done,"loss":r.loss_cause,"loss_ticks":berths,"eligible":g._eligible_for_best(),"throws":g.salvage.throw_count,"x":r.hull.position.x}
	check(r.done=="HOME" and r.crew.aboard()==2 and g.salvage.throw_count==0,"Both crew reach HOME without throws")
	check(row.eligible and berths.is_empty(),"Clean rescue remains ranked-eligible")
	check((seen==0 and held_ticks==0) if hold==0 else (seen==1 if hold==1 else seen>1),"Only a fresh RB edge can refire")
	print("CAPE ",JSON.stringify(row))
	g.queue_free()
	await process_frame
	await physics_frame
	return row

func run_all() -> void:
	if "--isolated-black-cape-rocket" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	for boat:int in [0,2]:
		var coast := await arm(boat,0)
		var held := await arm(boat,1)
		var pulsed := await arm(boat,2)
		check(pulsed.tick<held.tick and held.tick<coast.tick,"Fresh presses beat a single burn on the documented line")
	print("CAPE CHECKS ",checks," failures ",failures)
	quit(int(failures>0))
