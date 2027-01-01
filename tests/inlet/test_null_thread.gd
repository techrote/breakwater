extends SceneTree
const Game := preload("res://breakwater.tscn")
const H := preload("res://scripts/inlet/hazards.gd")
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

func run_arm(boat: int, line: String) -> Dictionary:
	var game:=Game.instantiate()
	root.add_child(game)
	game.sound.set_muted(true)
	var hud: Node = game.hud
	await physics_frame
	tap(JOY_BUTTON_DPAD_LEFT)
	tap(JOY_BUTTON_DPAD_LEFT)
	for i in boat: tap(JOY_BUTTON_X)
	check(game.null_thread_status()=="","No live challenge badge at dock")
	tap(JOY_BUTTON_A)
	var r:Node=game.run
	var b:Node=r.hull
	var h:Node=r.hazards
	check(game._ranked_origin() and not game.menu and game.boat==boat and game.route==H.NULL_CHANNEL and r.tick==0 and r.crew.aboard()==2,"Stock dock start")
	var contact_splits:=[]
	var observed_contacts:=0
	var peak_air:=0.0
	var actual_brace:=0
	var last_x:=0.0
	var commanded_gas := -1.0
	var reduced := 0
	var beam_ticks := [0,0]
	var last_crew := 2
	check(game.null_thread_status()=="THREAD BEAMS / LOCKS 0/1","No false lock before a carrier arrives")
	check(hud._stunt_debrief()=="","No credit before docking")
	var lost_x := -1.0
	for i in 6000:
		if r.done!="": break
		var x: float=b.position.x
		var brace := true
		var gas := 1.0
		match line:
			"release-near-beams": brace = not ((x>530 and x<820) or (x>3090 and x<3500))
			"early-ease": gas=0.60 if x>430 and x<750 else 1.0
			"unbraced": brace = false
			"both-ease": gas=0.65 if (x>430 and x<750) or (x>3070 and x<3390) else 1.0
		press(JOY_BUTTON_LEFT_SHOULDER,brace)
		if gas!=commanded_gas:
			commanded_gas=gas
			axis(gas)
		reduced+=int(gas<1.0)
		await physics_frame
		for ix in 2:
			var info: Dictionary=h._bodies.get(ix*3,{})
			if not info.is_empty() and info.beam: beam_ticks[ix]+=1
		if r.crew.aboard()<last_crew:
			last_crew=r.crew.aboard()
			if lost_x<0: lost_x=b.position.x
		if h.contacts!=observed_contacts:
			observed_contacts=h.contacts
			contact_splits.append([r.tick,b.position.x,observed_contacts,r.crew.aboard()])
		peak_air=maxf(peak_air,b.get("air_time"))
		if r.braced: actual_brace+=1
		last_x=b.position.x
	axis(0.0)
	press(JOY_BUTTON_LEFT_SHOULDER,false)
	var row: Dictionary={"boat":boat,"line":line,"reduced":reduced,"beam_ticks":beam_ticks,"lost_x":lost_x,"braced_ticks":actual_brace,"result":r.done,
		"crew":r.crew.aboard(),"eligible":game._eligible_for_best(),"first_loss":r.first_loss_tick,
		"loss":r.loss_cause,"slam":r.worst,"peak_air":peak_air,"contacts":h.contacts,"fired":h.fired.size(),
		"captures":h.captures,"contact_splits":contact_splits,"split_ticks":r.split_ticks,"tick":r.tick,
		"x":last_x,"throws":game.salvage.throw_count,"boosts":b.stern_boost_count}
	check(row.result!="" and row.tick>0,"Terminal via ordinary driving")
	check(row.throws==0 and row.boosts==0 and (actual_brace>0 or line=="unbraced"),"Only the declared controls")
	check(row.eligible==(row.result=="HOME" and row.crew==2),"Correct record filter")
	row.bonus=game.null_thread_cleared()
	row.hud=hud._stunt_debrief()
	row.status=game.null_thread_status()
	print("NULL CHANNEL RAW ",JSON.stringify(row))
	if row.bonus and not OS.get_environment("BW_THREAD_SHOT").is_empty():
		game._finish_wait=0.0
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(OS.get_environment("BW_THREAD_SHOT"))==OK,"Rendered result captured")
	game.queue_free()
	await process_frame
	await physics_frame
	return row

func run_all() -> void:
	if "--isolated-null-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	var by_line := {}
	for line: String in ["full","release-near-beams","unbraced"]:
		by_line[line]=await run_arm(2,line)
	var reference: Dictionary=by_line["full"]
	check(reference.tick==1268 and reference.captures==2 and reference.eligible,"Prior full-brace physical reference reproduced")
	check(reference.beam_ticks[0]>0 and reference.beam_ticks[1]>0,"Both real locks sampled")
	check(not reference.bonus and reference.hud=="" and reference.status=="BONUS MISSED / RESCUE ON","Two locks lose only the optional bonus")
	var threaded: Dictionary=by_line["release-near-beams"]
	check(threaded.eligible and threaded.captures==1 and threaded.bonus,"One actual lock and both crew qualify")
	check(threaded.hud=="BEAMS THREADED / BOTH HOME" and threaded.status=="THREAD BEAMS / LOCKS 1/1","Live counter and final recognition agree")
	var lost: Dictionary=by_line["unbraced"]
	check(lost.crew<2 and not lost.bonus and lost.hud=="","A crew loss never receives a clean-rescue mark")
	print("NULL CHANNEL CHECKS ",checks," failures ",failures)
	quit(int(failures>0))
