extends SceneTree
const Game:=preload("res://breakwater.tscn")
const SLOT:="user://inlet-times.cfg"
var checks:=0
var failures:=0
var g:Node
func _initialize()->void: go.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	print("PAUSE_BRIEF ","PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func key(k:Key,down:bool)->void:
	var ev:=InputEventKey.new()
	ev.keycode=k
	ev.physical_keycode=k
	ev.pressed=down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
func tap(k:Key)->void:
	key(k,true)
	key(k,false)
func wait(n:int)->void:
	for i in n: await physics_frame
func go()->void:
	if "--isolated-dispatch-pause" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2);return
	var engine:String=PhysicsServer2D.get_class()
	print("BACKEND ",engine)
	if not "Rapier" in engine:
		quit(3);return
	var cfg:=ConfigFile.new()
	cfg.set_value("solo_rides_v1","3_2_3",112.0)
	check(cfg.save(SLOT)==OK,"isolated ranked seed")
	var seed:=FileAccess.get_file_as_bytes(SLOT)
	g=Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await wait(3)
	check(g.hud.dispatch_pause_lines().is_empty(),"dock has no live reminder")
	tap(KEY_F7)
	tap(KEY_PAGEDOWN)
	tap(KEY_3)
	await wait(3)
	check(not g.menu and g.active_dispatch_job()==10 and g.dive_survey_run and not g.deep_survey_run and not g._ranked_origin(),"ordinary board dispatch Underkeel")
	check(g.hud.dispatch_pause_lines().is_empty(),"running overlay not polluted")
	var start:Vector2=g.run.hull.position
	key(KEY_W,true);key(KEY_CTRL,true);key(KEY_D,true);key(KEY_SPACE,true)
	await wait(60)
	for k:Key in [KEY_W,KEY_CTRL,KEY_D,KEY_SPACE]: key(k,false)
	check(g.run.launched and g.run.tick>0 and g.run.hull.position.distance_to(start)>10,"ordinary native hull movement before pause")
	tap(KEY_P)
	await wait(3)
	var frozen_tick:int=g.run.tick
	var frozen_pos:Vector2=g.run.hull.position
	var lines:PackedStringArray=g.hud.dispatch_pause_lines()
	check(g.frozen and lines==PackedStringArray(["JOB / UNDERKEEL","DIVE THROUGH BOTH SURVEY MARKS.","SURFACE UNDER CONTROL."]),"actual current brief during pause")
	check(g.hud.click(Vector2(230,238))==KEY_P and g.hud.click(Vector2(370,260))==KEY_R,"expanded pause panel actual action targets")
	await wait(60)
	check(g.run.tick==frozen_tick and g.run.hull.position.distance_to(frozen_pos)<0.01,"pause reminder no native time or hull motion")
	tap(KEY_P)
	await wait(10)
	check(not g.frozen and g.hud.dispatch_pause_lines().is_empty() and g.run.tick>frozen_tick,"ordinary resume clears reminder and advances actual run")
	tap(KEY_ESCAPE)
	await wait(3)
	check(g.menu and g.show_stunt_board and g.hud.dispatch_pause_lines().is_empty(),"dock return clears")
	tap(KEY_4)
	await wait(3)
	tap(KEY_P)
	await wait(3)
	check(g.active_dispatch_job()==11 and g.deep_survey_run and g.hud.dispatch_pause_lines()[0]=="JOB / DEEP SURVEY","different actual dispatched job uses its own intent")
	tap(KEY_ESCAPE)
	await wait(3)
	tap(KEY_F7)
	tap(KEY_ENTER)
	await wait(3)
	tap(KEY_P)
	await wait(3)
	check(g.frozen and not g.stunt_dispatched() and g.hud.dispatch_pause_lines().is_empty(),"ordinary non-dispatch pause remains generic")
	check(g.hud.click(Vector2(230,208))==KEY_P and g.hud.click(Vector2(370,230))==KEY_R,"original generic pause action targets retained")
	check(FileAccess.get_file_as_bytes(SLOT)==seed,"ranked record bytes unchanged")
	print("PAUSE_BRIEF_RECEIPT ",JSON.stringify({"checks":checks,"fails":failures,"frozen_tick":frozen_tick,"frozen_pos":str(frozen_pos),"brief":Array(lines)}))
	g.queue_free()
	await process_frame
	quit(1 if failures else 0)
