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
	for i in 5: tap(JOY_BUTTON_DPAD_LEFT)
	for i in boat: tap(JOY_BUTTON_X)
	tap(JOY_BUTTON_A)
	var r:Node=g.run
	var h:Node=r.hazards
	check(not g.menu and g._ranked_origin() and g.route==13 and g.boat==boat and r.tick==0 and r.crew.aboard()==2,"Ion Basin ranked start")
	press(JOY_BUTTON_LEFT_SHOULDER,true)
	var first_cues:Dictionary={}
	var locks:Dictionary={}
	var until:=0
	var reduced:=0
	var gas:=-1.0
	var last_x:=0.0
	for i in 5000:
		if r.done!="": break
		if h.event_kind==2 and h.event_phase==1:
			for id in h._bodies:
				var o:Dictionary=h._bodies[id]
				if not is_instance_valid(o.body) or o.body.kind!=2 or o.body.phase!=1 or first_cues.has(id):continue
				first_cues[id]=r.tick
				until=maxi(until,r.tick+hold)
		var next_gas:=0.35 if r.tick<until else 1.0
		if next_gas!=gas:
			axis(next_gas)
			gas=next_gas
		if gas<1:reduced+=1
		await physics_frame
		for id in h._bodies:
			var o:Dictionary=h._bodies[id]
			if o.beam:locks[id]=int(locks.get(id,0))+1
		last_x=r.hull.position.x
	axis(0)
	press(JOY_BUTTON_LEFT_SHOULDER,false)
	var row:Dictionary={"boat":boat,"hold":hold,"warnings":first_cues,"reduced":reduced,"beam_ticks":locks,"captures":h.captures,"tick":r.tick,"crew":r.crew.aboard(),"outcome":r.done,"loss":r.loss_cause,"eligible":g._eligible_for_best(),"fired":h.fired.size(),"x":last_x}
	check(r.done!="" and r.hull.stern_boost_count==0 and g.salvage.throw_count==0,"Ordinary controls only, terminal")
	check(row.eligible==(row.outcome=="HOME" and row.crew==2),"Record filter follows crew")
	check(first_cues.size()==4 and reduced==4*hold,"Actual carrier windup supplied the cue")
	print("ION ",JSON.stringify(row))
	g.queue_free()
	await process_frame
	await physics_frame
	return row

func run_all() -> void:
	if "--isolated-ion-basin-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	for boat:int in [0,2]:
		for hold:int in [0,25,55]:
			await arm(boat,hold)
	print("ION CHECKS ",checks," failures ",failures)
	quit(int(failures>0))

