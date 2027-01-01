extends SceneTree
const Game := preload("res://breakwater.tscn")
const H := preload("res://scripts/inlet/hazards.gd")
const SLOT := "user://inlet-times.cfg"
var button_state := {}
var game: Node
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


func key(code: Key) -> void:
	for down: bool in [true,false]:
		var e := InputEventKey.new()
		e.keycode=code
		e.physical_keycode=code
		e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func drive(line: String) -> Dictionary:
	var visited := {}
	var r: Node = game.run
	for i in 4000:
		if not r.done.is_empty(): break
		var hint: String=game.null_trial_hint()
		visited[hint]=true
		press(JOY_BUTTON_LEFT_SHOULDER, line=="full" or (line=="thread" and hint!="RELEASE BRACE"))
		if i==0: axis(1.0)
		await physics_frame
	axis(0.0)
	press(JOY_BUTTON_LEFT_SHOULDER,false)
	var row := {"line":line,"result":game.null_trial_result(),"tick":r.tick,"crew":r.crew.aboard(),"locks":r.hazards.captures,"fired":str(r.hazards.fired),"wrecks":str(r.hazards.wrecks),"hints":visited.keys(),"first_loss":r.first_loss_tick,"eligible":game._eligible_for_best(),"stars":r.stars,"ranked":game._ranked_origin(),"boosts":r.hull.stern_boost_count,"throws":game.salvage.throw_count}
	print("CARRIER THREAD ",JSON.stringify(row))
	check(not row.ranked and not row.eligible and row.stars==0,"Trial cannot award ranked progress")
	check(row.boosts==0 and row.throws==0,"Only native throttle and brace controls")
	return row

func run_all() -> void:
	if "--isolated-carrier-thread" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	var cfg:=ConfigFile.new()
	cfg.set_value("course_clearances_v1","5",1)
	check(cfg.save(SLOT)==OK,"Seed profile")
	var seed:=FileAccess.get_file_as_bytes(SLOT)
	game=Game.instantiate()
	root.add_child(game)
	game.sound.set_muted(true)
	await physics_frame
	key(KEY_6)
	key(KEY_TAB)
	var dock:=Vector2i(game.route,game.boat)
	key(KEY_F7)
	key(KEY_PAGEDOWN)
	key(KEY_PAGEDOWN)
	key(KEY_RIGHT)
	check(game.show_stunt_board and game.stunt_cursor==17,"Board navigates to Carrier Thread")
	key(KEY_ENTER)
	check(game.null_trial_run and game.route==H.NULL_CHANNEL and game.boat==2 and not game.menu and game.run.tick==0,"Launch stock rescue runner")
	check(not game.sandbox_run and not game._ranked_origin(),"Trial independent of ranked mode")
	var good: Dictionary=await drive("thread")
	check(good.result=="THREAD CLEARED" and good.crew==2 and good.locks<=1 and good.first_loss<0,"Both crew intact with limited actual tractor locks")
	check("RELEASE BRACE" in good.hints and "KEEP BRACE" in good.hints,"Both live cues encountered")
	check(good.wrecks=="[]" and game.run.hazards.fired.any(func(mark:Vector2i)->bool:return mark.x==0) and game.run.hazards.fired.any(func(mark:Vector2i)->bool:return mark.x==3),"Both original carriers remain live")
	key(KEY_R)
	check(game.null_trial_run and game.run.tick==0 and game.run.hazards.captures==0 and game.run.crew.aboard()==2,"Retry resets trial without carryover")
	var full: Dictionary=await drive("full")
	check(full.result=="LOCK BUDGET EXCEEDED" and full.crew==2 and full.locks>1,"Full brace returns crew but loses actual stunt")
	key(KEY_R)
	var lost: Dictionary=await drive("unbraced")
	check(lost.result!="THREAD CLEARED" and lost.crew<2,"Unbraced route cannot clear")
	check(FileAccess.get_file_as_bytes(SLOT)==seed,"All outcomes preserve exact ranked record bytes")
	key(KEY_ESCAPE)
	check(game.menu and game.show_stunt_board and not game.null_trial_run and Vector2i(game.route,game.boat)==dock,"Back restores original dock")
	game.queue_free()
	await process_frame
	print("CARRIER THREAD CHECKS ",checks-failures,"/",checks)
	quit(int(failures>0))
