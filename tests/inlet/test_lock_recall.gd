extends SceneTree
const Game := preload("res://breakwater.tscn")
var count := 0
var failed := 0

func _initialize() -> void:
	play.call_deferred()

func button(code: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device=7
	e.button_index=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code: JoyButton) -> void:
	button(code,true)
	button(code,false)

func axis(code: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device=7
	e.axis=code
	e.axis_value=value
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func check(ok: bool, label: String) -> void:
	count+=1
	if not ok:
		failed+=1
		push_error(label)

func capture(label: String) -> void:
	var output := OS.get_environment("BREAKWATER_PROOF")
	if output.is_empty(): return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(output.path_join(label+".png"))==OK,"Saved "+label)

func play() -> void:
	if "--isolated-lock-recall" not in OS.get_cmdline_user_args() or FileAccess.file_exists("user://inlet-times.cfg"):
		quit(2)
		return
	var g := Game.instantiate()
	root.add_child(g)
	await physics_frame
	var berth := Vector2i(g.route,g.boat)
	tap(JOY_BUTTON_Y)
	tap(JOY_BUTTON_START)
	check(g.show_help and g.menu and not g.sluice_run,"Guide owns Start")
	tap(JOY_BUTTON_B)
	tap(JOY_BUTTON_START)
	check(g.sluice_run and not g.menu and g.run.crew.aboard()==2 and not g._ranked_origin(),"Pad Start opens unranked Black Sluice")
	if not g.sluice_run:
		quit(1)
		return
	var r: Node=g.run
	var gate: Node=g.sluice
	tap(JOY_BUTTON_X)
	check(gate.called_tick<0,"Early call does not queue")
	button(JOY_BUTTON_LEFT_SHOULDER,true)
	button(JOY_BUTTON_LEFT_STICK,true)
	var called := false
	var waited := false
	var opened := false
	var countdown := false
	var first_closed := false
	var closing_visible := false
	var recued := false
	var first_call := -1
	var second_call := -1
	for i in 3400:
		if r.done!="": break
		var x: float=r.hull.position.x
		if not called and x>760.0:
			check(gate.instruction("X","STICK RIGHT").begins_with("X CALL LOCK"),"Advertises the live controller action in range")
			tap(JOY_BUTTON_X)
			called=gate.called_tick>=0
		if called and first_call<0: first_call=gate.called_tick
		if called and gate.cycles==1 and gate.close_tick>=0 and not closing_visible:
			closing_visible=gate.instruction("X","STICK RIGHT").begins_with("LOCK CLOSING")
			await capture("01-safe-stand-off")
		if called and not first_closed and gate.called_tick<0:
			first_closed=gate.drop==0.0
			recued=gate.instruction("X","STICK RIGHT")=="WINDOW MISSED / X RECALL LOCK"
			check(first_closed and recued and not gate.started_pass and gate.door_hits==0,"First window missed cleanly; radio offers a second cycle")
			await capture("02-window-missed")
			tap(JOY_BUTTON_X)
			second_call=gate.called_tick
		if called and not countdown:
			countdown=gate.instruction("X","STICK RIGHT").begins_with("LOCK CALLED 5.0S")
		var waiting: bool=x>985.0 and x<1150.0 and (gate.cycles<2 or gate.drop>-142.0)
		waited=waited or waiting
		opened=opened or gate.drop<-125.0
		var u: float=(-0.10-r.hull.rotation)*3.0-r.hull.angular_velocity*.45
		axis(JOY_AXIS_TRIGGER_RIGHT,0.0 if waiting else 1.0)
		axis(JOY_AXIS_TRIGGER_LEFT,1.0 if waiting and r.hull.linear_velocity.x>12.0 else 0.0)
		axis(JOY_AXIS_LEFT_X,signf(u) if absf(u)>.09 else 0.0)
		await physics_frame
	button(JOY_BUTTON_LEFT_SHOULDER,false)
	button(JOY_BUTTON_LEFT_STICK,false)
	for a in [JOY_AXIS_TRIGGER_RIGHT,JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_LEFT_X]: axis(a,0)
	check(called and countdown and waited and opened and closing_visible and first_closed,"Real call, opening, wait and physical close")
	check(gate.cycles==2 and second_call>first_call and recued,"First window closes, one recalled cycle opens")
	await capture("03-home-after-recall")
	check(r.done=="HOME" and r.crew.aboard()==2 and gate.through=="SURFACE LOCK" and gate.door_hits==0 and gate.bed_hits==0,"Surface line brings both home without hitting the gate or bed")
	print("LOCK RECALL ",r.done," crew=",r.crew.aboard()," gate=",gate.through," hits=",gate.door_hits," t=",r.tick," first=",first_call," recall=",second_call," cycles=",gate.cycles," bed=",gate.bed_hits)
	for i in 85: await physics_frame
	check(paused and g._finish_wait==0.0,"Surface result has settled")
	check(not g.next_dock_available(),"Standalone trial has no campaign Next Dock")
	tap(JOY_BUTTON_DPAD_RIGHT)
	check(g.run==r and g.sluice_run and not g.menu,"Pad Right cannot leave the trial for another course")
	if g.run!=r:
		quit(1)
		return
	var next := InputEventKey.new()
	next.physical_keycode=KEY_N
	next.keycode=KEY_N
	next.pressed=true
	Input.parse_input_event(next)
	Input.flush_buffered_events()
	next = next.duplicate()
	next.pressed=false
	Input.parse_input_event(next)
	Input.flush_buffered_events()
	check(g.run==r and g.sluice_run and not g.menu,"Keyboard N cannot leave the trial for another course")
	if g.run!=r:
		quit(1)
		return
	var old: RID=r.hull.get_rid()
	tap(JOY_BUTTON_A)
	await physics_frame
	check(g.sluice_run and g.run.hull.get_rid()!=old and g.sluice.called_tick==-1 and g.sluice.cycles==0 and g.run.crew.aboard()==2,"Retry resets vessel, crew and gate")
	tap(JOY_BUTTON_START)
	tap(JOY_BUTTON_B)
	await physics_frame
	check(g.menu and not g.sluice_run and Vector2i(g.route,g.boat)==berth,"Pause and Back restore the berth")
	check(not FileAccess.file_exists("user://inlet-times.cfg"),"Unranked path does not write records")
	print("LOCK RECALL CHECKS ",count," failures ",failed)
	g.queue_free()
	await process_frame
	quit(int(failed>0))
