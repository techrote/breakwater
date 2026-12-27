extends SceneTree
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var g
var failures := 0
var frames := OS.get_environment("BREAKWATER_PROOF")
func _initialize() -> void: go.call_deferred()
func check(ok: bool, detail: String) -> void:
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
func brace(on: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device=7
	e.button_index=JOY_BUTTON_LEFT_SHOULDER
	e.pressed=on
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func shot(name: String) -> void:
	if frames.is_empty(): return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(frames.path_join(name+".png"))==OK,name)
func drive(careful: bool) -> Dictionary:
	var r: Node=g.run
	var job: Node=g.sling
	var hull: RigidBody2D=r.hull
	var vest: RigidBody2D=job.rider.vest
	var same: bool=vest.get_instance_id()==job.body_id
	var controls:=0.0
	var last_dwell:=0
	var nearest:=1000.0
	var approached:=false
	var sling_shot:=false
	brace(true)
	for i in 5000:
		if not r.done.is_empty(): break
		var x:=hull.position.x
		var gap: float=job._delta().x
		if careful:
			controls = 0.38 if job.secure_tick<0 and x<300.0 else 0.25
			if job.secure_tick>=0: controls=0.84
			elif gap < -10.0: controls=-0.24
		else: controls=1.0
		axis(JOY_AXIS_TRIGGER_RIGHT,maxf(0,controls))
		axis(JOY_AXIS_TRIGGER_LEFT,maxf(0,-controls))
		same=same and vest.get_instance_id()==job.body_id
		nearest=minf(nearest,job._delta().length())
		last_dwell=maxi(last_dwell,job.dwell)
		if careful and not approached and job._delta().length()<58.0:
			approached=true
			await shot("approach")
		if careful and not sling_shot and job.secure_tick>=0 and r.tick-job.secure_tick>20:
			sling_shot=true
			await shot("slung-rider")
		await physics_frame
	axis(JOY_AXIS_TRIGGER_RIGHT,0.0)
	axis(JOY_AXIS_TRIGGER_LEFT,0.0)
	brace(false)
	var at_crossing: String=job.outcome
	for i in 71: await physics_frame
	await shot("home" if careful else "missed")
	check(job.outcome==at_crossing,"result survives the post-run coast")
	if careful: check(job._delta().length()<=job.LINE_LIMIT,"line still holds during post-run coast")
	var data: Dictionary={"outcome":r.done,"result":job.outcome,"tick":r.tick,"secured":job.secure_tick,"same":same,
		"held":r.crew.aboard(),"rushed":job.rushed_contact,"nearest":nearest,"dwell":last_dwell,"ranked":g._ranked_origin(),"parted":job.parted}
	print("SLING ",JSON.stringify(data))
	return data
func go() -> void:
	if "--isolated-crew-sling" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT): quit(2);return
	var cfg:=ConfigFile.new()
	cfg.set_value("solo_rides_v1","5_2_3",123.0)
	check(cfg.save(SLOT)==OK,"isolated profile")
	var saved:=FileAccess.get_file_as_bytes(SLOT)
	g=Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await physics_frame
	var deck: int=g.boat
	for i in 18:
		if g.route==5: break
		tap(KEY_RIGHT)
	check(g.menu and g.route==5,"Still Reach dock")
	tap(KEY_V)
	if not g.sling_run: quit(3);return
	check(g.run.crew.aboard()==1 and g.run.tick==0 and not g._ranked_origin(),"one staged loose rider at t0 only in drill")
	var clean:=await drive(true)
	check(clean.outcome=="HOME" and clean.result=="RIDER BROUGHT HOME" and clean.same and clean.held==1 and clean.secured>0 and not clean.ranked,"same floating rider in sling at home, not falsely seated")
	tap(KEY_R)
	check(g.sling.secure_tick<0 and g.run.crew.aboard()==1 and g.run.tick==0,"retry starts fresh")
	var missed:=await drive(false)
	check(missed.outcome=="HOME" and missed.result=="RECOVERY MISSED" and missed.secured<0 and missed.rushed,"fast approach misses an actual catch opportunity")
	tap(KEY_TAB)
	check(g.menu and not g.sling_run and g.boat==deck and g.run.crew.aboard()==2,"return restores stock berth")
	check(FileAccess.get_file_as_bytes(SLOT)==saved,"records unchanged")
	print("CREW SLING FAILURES ",failures)
	quit(failures)
