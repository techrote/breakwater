extends SceneTree
## Full Fowl challenge from a paired pad, with standard and swapped shoulders.
const Game := preload("res://breakwater.tscn")
const Slot := "user://inlet-times.cfg"
var held := {}
var checks := 0
var failures := 0

func _initialize() -> void: run_all.call_deferred()

func button(code: JoyButton, down: bool) -> void:
	if held.get(code,false)==down: return
	held[code]=down
	var e:=InputEventJoypadButton.new()
	e.device=7
	e.button_index=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code: JoyButton) -> void:
	button(code,true)
	button(code,false)

func analog(code: JoyAxis,value: float) -> void:
	var e:=InputEventJoypadMotion.new()
	e.device=7
	e.axis=code
	e.axis_value=value
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func attempt(swap: bool,use_jet: bool) -> void:
	var g:=Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await physics_frame
	if g.toggle_brace: tap(JOY_BUTTON_LEFT_STICK)
	if g.pad_swap_shoulders!=swap: tap(JOY_BUTTON_RIGHT_STICK)
	var berth := Vector2i(g.route,g.boat)
	tap(JOY_BUTTON_Y)
	check(g.show_help,"Pad opens guide")
	tap(JOY_BUTTON_BACK)
	check(g.menu and g.show_help and not g.intercept_run,"View does not bypass the guide")
	tap(JOY_BUTTON_B)
	tap(JOY_BUTTON_BACK)
	check(g.intercept_run and not g.menu and g.pad_prompt,"View opens Fowl Interception from the dock")
	if not g.intercept_run:
		g.queue_free()
		await process_frame
		return
	check(g.route==3 and g.boat==2 and g.run.tick==0 and g.run.crew.aboard()==2 and not g._ranked_origin(),"Stock unranked Fowl launch with both crew")
	var throttle := JOY_AXIS_TRIGGER_RIGHT
	var jet := JOY_BUTTON_LEFT_SHOULDER if swap else JOY_BUTTON_RIGHT_SHOULDER
	var brace := JOY_BUTTON_RIGHT_SHOULDER if swap else JOY_BUTTON_LEFT_SHOULDER
	var jet_label := "LB" if swap else "RB"
	var brace_label := "RB" if swap else "LB"
	var controls:String=g.hud.fowl_controls()
	check(controls.contains(jet_label+" JET") and controls.contains(brace_label+" BRACE") and not controls.contains("SHIFT"),"Live HUD uses the configured pad controls")
	var r:Node=g.run
	var fired := false
	var pitch_hint := false
	var launch_hint := false
	var contact_hint := false
	analog(throttle,1.0)
	button(brace,true)
	for i in 1300:
		if not r.done.is_empty(): break
		var text:String = g.intercept_job.status_text("STICK LEFT",jet_label,"CENTER STICK","HOLD STICK LEFT")
		if text.begins_with("STICK LEFT"):
			pitch_hint=true
		if g.intercept_job.launch_hint and r.hull.stern_boost_ready and not fired:
			launch_hint=true
			check(text=="JET READY / "+jet_label,"Timing cue names configured shoulder")
		if text=="CONTACT / LAND BRACED":
			contact_hint=true
		var x:float=r.hull.position.x
		analog(JOY_AXIS_LEFT_X,-1.0 if x>=1160.0 and x<1330.0 else 0.0)
		if x>=1250.0 and not fired:
			fired=true
			button(jet,use_jet)
		else:
			button(jet,false)
		await physics_frame
	analog(throttle,0.0)
	analog(JOY_AXIS_LEFT_X,0.0)
	button(brace,false)
	button(jet,false)
	var job:Variant=g.intercept_job
	check(pitch_hint and launch_hint and fired,"Real approach displayed trim and jet cues")
	if use_jet:
		check(r.done=="INTERCEPT COMPLETE" and r.crew.aboard()==2 and contact_hint,"Live bow contact then two-crew recovery")
		check(job.ignition_tick>=0 and job.swat_tick>job.ignition_tick and r.hazards.swats==1 and r.hull.stern_boost_count==1,"Ordered native ignition and gull contact")
		check(job.recovery_ticks>=12 and job.recovery_distance>=12.0,"Stable supported forward recovery")
	else:
		check(r.done=="INTERCEPT MISSED" and job.swat_tick<0 and r.hull.stern_boost_count==0,"Same approach without jet cannot earn interception")
	check(not g._eligible_for_best() and FileAccess.get_file_as_bytes(Slot)==record,"Private unranked job preserves ranked records")
	print("FOWL PAD ",JSON.stringify({"swap":swap,"jet":use_jet,"done":r.done,"tick":r.tick,"crew":r.crew.aboard(),"ignition":job.ignition_tick,"contact":job.swat_tick,"recovery":job.recovery_ticks}))
	tap(JOY_BUTTON_A)
	await physics_frame
	check(not g.menu and g.intercept_run and g.run.tick==0 and g.intercept_job.swat_tick<0,"Pad retry starts a fresh Intercept")
	# A fresh miss below is not needed: use the existing in-run pause and Back.
	tap(JOY_BUTTON_START)
	tap(JOY_BUTTON_B)
	check(g.menu and not g.intercept_run and Vector2i(g.route,g.boat)==berth,"Pad Back restores the original berth")
	g.queue_free()
	await process_frame

var record := PackedByteArray()
func run_all() -> void:
	if "--isolated-fowl-pad" not in OS.get_cmdline_user_args() or FileAccess.file_exists(Slot):
		quit(2)
		return
	var cfg:=ConfigFile.new()
	cfg.set_value("solo_rides_v1","3_2_3",121.0)
	if cfg.save(Slot)!=OK: quit(2);return
	record=FileAccess.get_file_as_bytes(Slot)
	for arm in [[false,true],[true,true],[true,false]]:
		await attempt(arm[0],arm[1])
	print("FOWL PAD CHECKS ",checks-failures,"/",checks)
	quit(int(failures>0))

