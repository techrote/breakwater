extends SceneTree
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var g
var failures := 0
var checks := 0
func _initialize() -> void: go.call_deferred()
func check(ok: bool, detail: String) -> void:
	checks+=1
	if not ok:
		failures += 1
		push_error(detail)
func tap(k: Key) -> void:
	for pressed in [true,false]:
		var e := InputEventKey.new()
		e.keycode=k
		e.physical_keycode=k
		e.pressed=pressed
		Input.parse_input_event(e)
		Input.flush_buffered_events()
func axis(idx: JoyAxis,value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device=7
	e.axis=idx
	e.axis_value=value
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func pad(button: JoyButton,on: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device=7
	e.button_index=button
	e.pressed=on
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func brace(on: bool) -> void:
	pad(JOY_BUTTON_LEFT_SHOULDER,on)

func power(value: float) -> void:
	axis(JOY_AXIS_TRIGGER_RIGHT,maxf(0,value))
	axis(JOY_AXIS_TRIGGER_LEFT,maxf(0,-value))

func drive_return(careful: bool) -> Dictionary:
	var r = g.run
	var job = g.sling
	var vest: RigidBody2D = job.rider.vest
	var identity: int = vest.get_instance_id()
	var stern_tick := -1
	var min_gap := 1000.0
	var stern_stays := true
	brace(careful)
	for i in 4500:
		if not r.done.is_empty(): break
		var stern_gap: float = (vest.global_position-job._cleat_at(true)).length()
		if careful and not job.secured and stern_tick<0:
			power(-0.22)
			min_gap=minf(min_gap,stern_gap)
			if i==40:
				tap(KEY_N)
				check(g.sling==job and g.stern_sling_run,"N cannot reset an active drill")
		else:
			power(.38 if careful else .86)
		if job.secured and stern_tick<0:
			stern_tick=r.tick
			check(job.stern_cleat and r.hull.linear_velocity.x<0,"secured during native reverse approach at stern")
			print("STERN SECURED ",r.tick," vx ",r.hull.linear_velocity.x," gap ",stern_gap)
		if stern_tick>=0:
			if stern_stays and not job.secured: print("PARTED ",r.tick," root ",job.rider.root_broken," gap ",stern_gap)
			stern_stays=stern_stays and job.stern_cleat and job.secured
		await physics_frame
	power(0)
	brace(false)
	var data: Dictionary={"secured_tick":stern_tick,"min_gap":min_gap,"result":job.outcome,"same":vest.get_instance_id()==identity and identity==job.body_id,"stern_stays":stern_stays,"held":r.crew.aboard(),"tick":r.tick,"done":r.done}
	print("STERN RESCUE ",JSON.stringify(data))
	return data

func go() -> void:
	if "--isolated-crew-sling-stern" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	var cfg:=ConfigFile.new()
	cfg.set_value("solo_rides_v1","5_2_3",123.0)
	check(cfg.save(SLOT)==OK,"isolated profile")
	var saved:=FileAccess.get_file_as_bytes(SLOT)
	g=Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await physics_frame
	for i in 18:
		if g.route==5: break
		tap(KEY_RIGHT)
	tap(KEY_V)
	check(g.sling_run and not g.sling.stern_cleat,"ordinary bow drill remains default")
	tap(KEY_N)
	check(g.sling_run and g.stern_sling_run and g.sling.stern_cleat and not g._ranked_origin(),"N starts separate staged stern drill")
	check(g.sling._delta().length()>g.sling.PICKUP_RADIUS,"initial rider out of actual catch range")
	pad(JOY_BUTTON_DPAD_RIGHT,true)
	pad(JOY_BUTTON_DPAD_RIGHT,false)
	check(not g.stern_sling_run,"pad switches before launch")
	pad(JOY_BUTTON_DPAD_RIGHT,true)
	pad(JOY_BUTTON_DPAD_RIGHT,false)
	check(g.stern_sling_run,"pad reopens stern job")
	var result = await drive_return(true)
	check(result.secured_tick>0 and result.same and result.stern_stays and result.held==1 and result.result=="RIDER BROUGHT HOME","same physical vest towed home at stable stern cleat")
	tap(KEY_R)
	check(g.sling.stern_cleat and g.run.tick==0,"retry restores stern drill")
	var miss = await drive_return(false)
	check(miss.secured_tick<0 and miss.result=="RECOVERY MISSED","forward-only negative misses original rider")
	tap(KEY_N)
	check(not g.stern_sling_run and not g.sling.stern_cleat,"result N switches to original bow job")
	tap(KEY_ESCAPE)
	check(g.menu and not g.sling_run and not g.stern_sling_run,"dock resets variant")
	check(FileAccess.get_file_as_bytes(SLOT)==saved,"records unchanged")
	root.remove_child(g)
	g.free()
	await process_frame
	print("CREW SLING STERN CHECKS ",checks-failures,"/",checks)
	quit(failures)
