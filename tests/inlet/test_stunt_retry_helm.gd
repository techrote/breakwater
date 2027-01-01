extends SceneTree
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var game: Node
var held := {}
var checks := 0
var failures := 0
func _initialize() -> void: main.call_deferred()
func check(ok: bool, label: String) -> void:
	checks+=1
	print("RETRY ", "PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func key(code: Key, down: bool) -> void:
	if bool(held.get(code,false))==down: return
	held[code]=down
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func tap(code: Key) -> void:
	key(code,true)
	key(code,false)
func frames(n: int) -> void:
	for i in n: await physics_frame
func axis(v: float) -> void:
	var e:=InputEventJoypadMotion.new()
	e.device=0
	e.axis=JOY_AXIS_TRIGGER_RIGHT
	e.axis_value=v
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func main() -> void:
	if "--isolated-retry-test" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	print("RETRY_BACKEND ",PhysicsServer2D.get_class())
	if PhysicsServer2D.get_class()!="RapierPhysicsServer2D":
		quit(2)
		return
	var cfg:=ConfigFile.new()
	cfg.set_value("course_clearances_v1","5",1)
	check(cfg.save(SLOT)==OK,"seed isolated ranked record")
	var seed:=FileAccess.get_file_as_bytes(SLOT)
	game=Game.instantiate()
	root.add_child(game)
	await physics_frame
	tap(KEY_6)
	tap(KEY_TAB)
	var old_dock:=Vector2i(game.route,game.boat)
	tap(KEY_F7)
	tap(KEY_PAGEDOWN)
	tap(KEY_PAGEDOWN)
	tap(KEY_ENTER)
	check(not game.menu and game.palm_trial_run and game.stunt_dispatched() and not game._ranked_origin(),"actual page-three stock Bell Trial entered")
	key(KEY_W,true)
	key(KEY_SPACE,true)
	await frames(60)
	check(game.run.launched and game.run.tick>40,"actual initial hull is under way")
	var old_id: int=game.run.hull.get_instance_id()
	key(KEY_SHIFT,true)
	tap(KEY_R)
	await frames(12)
	print("RETRY_HELD tick=",game.run.tick," boosts=",game.run.hull.stern_boost_count," launched=",game.run.launched)
	check(game.run.hull.get_instance_id()!=old_id and game.run.tick==0 and not game.run.launched and game.run.hull.stern_boost_count==0 and game.run.crew.aboard()==2,"fresh native retry stays at dock despite old throttle and jet")
	if "--baseline" in OS.get_cmdline_user_args():
		for k: Key in [KEY_W,KEY_SPACE,KEY_SHIFT]: key(k,false)
		quit(0 if failures==0 else 1)
		return
	check(game.stunt_retry_helm_wait,"release instruction has live waiting state")
	key(KEY_W,false)
	await frames(3)
	check(game.stunt_retry_helm_wait and game.run.tick==0,"partial release cannot depart")
	key(KEY_SPACE,false)
	key(KEY_SHIFT,false)
	await frames(3)
	check(not game.stunt_retry_helm_wait and not game.run.launched and game.run.tick==0,"neutral releases gate, without launching")
	var fired:=false
	var ignition_tick:=-1
	var saw_dry:=false
	var landed_tick:=-1
	for i in 1500:
		var b: RigidBody2D=game.run.hull
		var pulse: bool=not fired and game.palm_bell_hint().begins_with("RISING")
		if pulse:
			fired=true
			ignition_tick=game.run.tick
		if fired and b.stern_boost_count>0:
			if b.air_time>=.15: saw_dry=true
			if saw_dry and landed_tick<0 and b.stern_supported and absf(b.rotation)<.4: landed_tick=game.run.tick
		key(KEY_W,true)
		key(KEY_SPACE,true)
		key(KEY_SHIFT,pulse)
		await physics_frame
		if not game.run.done.is_empty(): break
	for k: Key in [KEY_W,KEY_SPACE,KEY_SHIFT]: key(k,false)
	await physics_frame
	print("RETRY_RETURN tick=",game.run.tick," jet=",game.run.hull.stern_boost_count," ignition=",ignition_tick," land=",landed_tick," crew=",game.run.crew.aboard()," outcome=",game.palm_trial_result())
	check(game.run.done=="HOME" and game.run.crew.aboard()==2 and game.palm_trial_result()=="BELL TRIAL CLEARED" and game.run.hull.stern_boost_count==1 and saw_dry and landed_tick>ignition_tick,"fresh deliberate native coast, dry jet flight, supported landing and both crew home")
	check(not game._eligible_for_best() and game.run.stars==0 and FileAccess.get_file_as_bytes(SLOT)==seed,"unranked retry writes no ranking")
	tap(KEY_R)
	axis(.9)
	await frames(35)
	check(game.run.launched and game.run.tick>20,"actual synthetic pad throttle drives native boat")
	tap(KEY_R)
	await frames(9)
	check(game.stunt_retry_helm_wait and not game.run.launched and game.run.tick==0,"synthetic retained throttle held harmlessly after retry")
	axis(0)
	await frames(3)
	check(not game.stunt_retry_helm_wait and game.run.tick==0,"synthetic pad neutral re-arms")
	axis(.9)
	await frames(8)
	check(game.run.launched and game.run.tick>0,"new pad throttle departs normally")
	axis(0)
	tap(KEY_ESCAPE)
	check(game.menu and game.show_stunt_board and Vector2i(game.route,game.boat)==old_dock and not game.stunt_retry_helm_wait,"Back restores previous dock and clears gate")
	tap(KEY_ESCAPE)
	tap(KEY_ENTER)
	key(KEY_W,true)
	await frames(8)
	tap(KEY_R)
	await frames(8)
	check(game._ranked_origin() and game.run.launched and not game.stunt_retry_helm_wait,"ordinary ranked held-throttle retry baseline unaffected")
	key(KEY_W,false)
	game.queue_free()
	await process_frame
	print("RETRY_CHECKS ",checks-failures,"/",checks)
	quit(1 if failures else 0)
