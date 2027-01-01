extends SceneTree
## Actual native job outcomes from the board; no result assignments.
const Game:=preload("res://breakwater.tscn")
const SLOT:="user://inlet-times.cfg"
var checks:=0
var failures:=0
var g:Node
func _initialize()->void: go.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	print("DISPATCH_LOG ","PASS " if ok else "FAIL ",label)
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
func pad(k:JoyButton)->void:
	for pressed in [true,false]:
		var ev:=InputEventJoypadButton.new()
		ev.device=7
		ev.button_index=k
		ev.pressed=pressed
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
func wait(n:int)->void:
	for i in n: await physics_frame
func drive(deliver:bool)->void:
	var c:Node=g.cargo_job
	var rid:RID=c.crate.get_rid()
	var loaded:=false
	var dropped:=false
	key(KEY_SPACE,true)
	key(KEY_CTRL,true)
	key(KEY_W,true)
	for i in 1200:
		await physics_frame
		if g.run.done!="": break
		if deliver and not loaded and c.ready_to_pick:
			tap(KEY_E)
			await wait(2)
			loaded=c.picked and is_instance_valid(c.link)
		if loaded and not dropped and c.crate.position.x>=416.0:
			key(KEY_W,false)
			if c.crate.linear_velocity.x>33.0: key(KEY_S,true)
			else: key(KEY_S,false)
			if c.unload_ready:
				tap(KEY_E)
				dropped=true
				key(KEY_S,false)
	for k:Key in [KEY_W,KEY_S,KEY_CTRL,KEY_SPACE]: key(k,false)
	if deliver:
		check(g.run.done=="CARGO DELIVERED" and loaded and dropped and c.crate.get_rid()==rid and c.settle_ticks==c.SETTLE and is_instance_valid(c.berth_latch),"real stock crate physically latches in berth before terminal log")
	else:
		check(g.run.done=="CRATE NOT RECOVERED" and not c.picked and c.crate.get_rid()==rid,"matched no-pick native traversal honestly fails custody objective")
	print("DISPATCH_LOG_RUN ",JSON.stringify({"deliver":deliver,"native":g.run.done,"ticks":g.run.tick,"held":g.run.crew.aboard(),"receipt":g.stunt_debrief(8)}))
	await wait(80)
func go()->void:
	if "--isolated-dispatch-log" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2);return
	var engine:String=PhysicsServer2D.get_class()
	print("DISPATCH_LOG_BACKEND ",engine)
	if not "Rapier" in engine:
		quit(3);return
	var cfg:=ConfigFile.new()
	cfg.set_value("solo_rides_v1","3_2_3",112.0)
	check(cfg.save(SLOT)==OK,"isolated ranked seed")
	var seed:=FileAccess.get_file_as_bytes(SLOT)
	g=Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await wait(2)
	var origin:=Vector2i(g.route,g.boat)
	tap(KEY_F7)
	await wait(2)
	check(g.menu and g.show_stunt_board and not g.show_stunt_log and g.stunt_debrief_count()==0,"new dispatch opens ordinary briefs with empty session log")
	tap(KEY_F8)
	await wait(2)
	check(g.show_stunt_log and g.hud.click(Vector2(240,321))==KEY_F8 and g.hud.click(Vector2(45,110))==KEY_1,"actual log toggle and full-card targets share board geometry")
	pad(JOY_BUTTON_X)
	check(not g.show_stunt_log,"board controller X toggles briefs")
	tap(KEY_F8)
	tap(KEY_PAGEDOWN)
	tap(KEY_1)
	check(g.active_dispatch_job()==8 and g.cargo_run and not g.lee_tow and g.stunt_debrief(8).is_empty() and not g._ranked_origin(),"ordinary board launch no premature debrief")
	await drive(true)
	var good:Dictionary=g.stunt_debrief(8)
	check(good.label=="CARGO DELIVERED" and good.native==g.run.done and good.ticks==g.run.tick and good.held==g.run.crew.aboard() and good.total==g.run.crew.total() and g.stunt_debrief_count()==1,"terminal native receipt exact, no fabricated crew or generic rank")
	var copy:Dictionary=g.stunt_debrief(8)
	copy.label="UNRELATED"
	check(g.stunt_debrief(8)==good,"read-only receipt copy cannot alter session log")
	tap(KEY_N)
	check(g.cargo_run and g.lee_tow and g.active_dispatch_job()==9 and g.stunt_debrief(9).is_empty() and g.stunt_debrief(8)==good,"actual cross-job follow-up attributes future receipt to Lee Tow not original card")
	tap(KEY_ESCAPE)
	await wait(3)
	check(g.menu and g.show_stunt_board and g.show_stunt_log and g.stunt_cursor==8 and Vector2i(g.route,g.boat)==origin and g.stunt_debrief_count()==1,"aborted follow-up leaves original dock, selected card and only terminal receipt")
	check(g.hud.click(Vector2(45,110))==KEY_1 and g.hud.click(Vector2(240,321))==KEY_F8,"logged board retains ordinary mouse targets")
	check(g.hud.stunt_log_lines(8)==["LAST: CARGO DELIVERED","HELD 2/2 / 04.25S"] and g.hud.stunt_log_lines(9)[0]=="NO FINISHED RESULT THIS SESSION","actual board card lines show terminal result and honest empty follow-up")
	tap(KEY_PAGEUP)
	tap(KEY_PAGEDOWN)
	check(g.stunt_cursor==8 and g.stunt_debrief(8)==good and g.show_stunt_log,"page navigation preserves session result")
	tap(KEY_1)
	check(g.active_dispatch_job()==8 and g.stunt_debrief(8)==good,"new attempt retains previous completed result until actual finish")
	await drive(false)
	var bad:Dictionary=g.stunt_debrief(8)
	check(bad.label=="CRATE NOT RECOVERED" and bad.native==g.run.done and bad.ticks==g.run.tick and g.stunt_debrief_count()==1 and bad!=good,"real failure replaces last result, not a success badge")
	tap(KEY_TAB)
	await wait(3)
	check(g.menu and g.show_stunt_board and g.stunt_debrief(8)==bad and Vector2i(g.route,g.boat)==origin,"ordinary result Back retains latest actual debrief and dock")
	check(g.hud.stunt_log_lines(8)==["LAST: CRATE NOT RECOVERED","HELD 2/2 / 05.78S"],"actual card no longer displays earlier success")
	check(FileAccess.get_file_as_bytes(SLOT)==seed,"ranked file bytes unchanged through board log, physical success, failure and follow-up")
	g.queue_free()
	await process_frame
	await physics_frame
	g=Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await wait(2)
	tap(KEY_F7)
	check(g.stunt_debrief_count()==0 and not g.show_stunt_log and FileAccess.get_file_as_bytes(SLOT)==seed,"new game session starts empty with ranked seed untouched")
	g.queue_free()
	await process_frame
	print("DISPATCH_LOG_RESULT ",checks-failures,"/",checks)
	quit(1 if failures else 0)

