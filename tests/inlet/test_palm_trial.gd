extends SceneTree
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var game: Node
var held := {}
var checks := 0
var failures := 0
func _initialize() -> void: main.call_deferred()
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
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
func drive(arm: String) -> Dictionary:
	var initial_boosts: int=game.run.hull.stern_boost_count
	var fired := false
	var t_fire := -1
	var x_fire := -1.0
	var hint := ""
	var observed_dry := false
	var recovered := false
	var landed_tick := -1
	var peak := 0.0
	for i in 2000:
		var b: RigidBody2D=game.run.hull
		var x: float=b.position.x
		var h: String=game.palm_bell_hint()
		var pulse := not fired and ((arm=="timed" and h.begins_with("RISING")) or (arm=="early" and x>=880.0))
		if pulse:
			fired=true
			t_fire=game.run.tick
			x_fire=x
			hint=h
		if fired and b.stern_boost_count>initial_boosts:
			peak=maxf(peak,float(game.run.sea.height(x))-b.position.y)
			if float(b.air_time)>=0.15: observed_dry=true
			if observed_dry and not recovered and b.stern_supported and absf(b.rotation)<0.40:
				recovered=true
				landed_tick=game.run.tick
		key(KEY_W,true)
		key(KEY_SPACE,true)
		key(KEY_SHIFT,pulse)
		await physics_frame
		if not game.run.done.is_empty(): break
	for k: Key in [KEY_W,KEY_SPACE,KEY_SHIFT]: key(k,false)
	await physics_frame
	var row: Dictionary={"arm":arm,"done":game.run.done,"crew":game.run.crew.aboard(),"ticks":game.run.tick,"jet":game.run.hull.stern_boost_count,"result":game.palm_trial_result(),"ignition":t_fire,"launch_x":x_fire,"hint":hint,"dry":observed_dry,"rewet":landed_tick,"peak_clearance":peak,"landing":game._palm_jump_landed,"crew_loss":game.run.first_loss_tick,"eligible":game._eligible_for_best(),"stars":game.run.stars}
	print("PALM TRIAL ",JSON.stringify(row))
	return row
func main() -> void:
	if "--isolated-palm-trial" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		push_error("Need empty isolated profile")
		quit(2)
		return
	var cfg:=ConfigFile.new()
	cfg.set_value("course_clearances_v1","5",1)
	check(cfg.save(SLOT)==OK,"seed isolated record")
	var seed:=FileAccess.get_file_as_bytes(SLOT)
	game=Game.instantiate()
	root.add_child(game)
	await physics_frame
	tap(KEY_6)
	tap(KEY_TAB)
	var old_dock:=Vector2i(game.route,game.boat)
	tap(KEY_K)
	tap(KEY_F7)
	check(game.show_stunt_board and game.stunt_pages()==3,"Three-page board")
	tap(KEY_PAGEDOWN)
	tap(KEY_PAGEDOWN)
	check(game.stunt_cursor==16,"Third page selects valid job")
	tap(KEY_RIGHT)
	check(game.stunt_cursor==17,"Second third-page card is now available")
	tap(KEY_LEFT)
	tap(KEY_DOWN)
	tap(KEY_3)
	check(game.menu and game.stunt_cursor==16,"Partial page ignores unavailable slots")
	tap(KEY_ENTER)
	check(not game.menu and game.palm_trial_run and game.route==0 and game.boat==0 and game.run.tick==0 and not game._ranked_origin(),"Launch unranked native stock course")
	check(not game.sandbox_run and not game.run.hull.helm.sandbox_torque,"Existing Lab option does not affect job")
	var safe: Dictionary=await drive("no-jet")
	check(safe.done=="HOME" and safe.crew==2 and safe.jet==0 and safe.result=="JET NOT USED","Safe crossing alone cannot clear stunt")
	tap(KEY_R)
	check(game.run.tick==0 and game.run.crew.aboard()==2 and game.palm_trial_run and not game._palm_jump_landed,"Retry resets exact crew and stunt")
	var timed: Dictionary=await drive("timed")
	check(timed.done=="HOME" and timed.crew==2 and timed.jet==1 and timed.result=="BELL TRIAL CLEARED","Native good jump clears job")
	check(timed.hint.begins_with("RISING") and timed.dry and timed.rewet>timed.ignition+8 and timed.peak_clearance>35.0,"Visible cue and real dry trajectory with supported landing")
	check(timed.ticks<safe.ticks,"Clear jump faster than matched no-jet route")
	tap(KEY_R)
	var early: Dictionary=await drive("early")
	check(early.jet==1 and early.result!="BELL TRIAL CLEARED" and not early.hint.begins_with("RISING"),"Early burn fails actual job")
	for row: Dictionary in [safe,timed,early]:
		check(not row.eligible and row.stars==0,"Every job outcome unranked")
	await process_frame
	check(FileAccess.get_file_as_bytes(SLOT)==seed,"Ranked bytes unchanged")
	tap(KEY_ESCAPE)
	check(game.menu and game.show_stunt_board and not game.palm_trial_run and Vector2i(game.route,game.boat)==old_dock,"Back restores donor dock and board")
	tap(KEY_PAGEDOWN)
	check(game.stunt_page()==0,"Partial page wraps")
	tap(KEY_ESCAPE)
	tap(KEY_0)
	tap(KEY_1)
	tap(KEY_TAB)
	tap(KEY_TAB)
	tap(KEY_ENTER)
	check(game._ranked_origin() and not game.palm_trial_run and game.palm_bell_active(),"Ordinary ranked Palm remains enabled")
	var ranked: Dictionary=await drive("no-jet")
	check(ranked.done=="HOME" and ranked.crew==2 and ranked.eligible and ranked.stars>0 and ranked.ticks==safe.ticks,"Ordinary ranked Palm physics matches unranked no-jet arm and still earns medals")
	check(game.best()>0.0 and absf(game.best()-float(ranked.ticks)/60.0)<0.00001 and FileAccess.get_file_as_bytes(SLOT)!=seed,"Ranked run alone writes genuine Palm PB")
	game.queue_free()
	await process_frame
	print("PALM TRIAL CHECKS ",checks-failures,"/",checks)
	quit(int(failures>0))

