extends SceneTree
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var pressed: Dictionary={}
var checks:=0
var failures:=0

func _initialize() -> void: go.call_deferred()
func key(code: Key, on: bool) -> void:
	if pressed.get(code,false)==on: return
	pressed[code]=on
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=on
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func tap(code: Key) -> void: key(code,true);key(code,false)
func expect(ok: bool, why: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(why)

func custody(r: Node) -> Array:
	var ids: Array=[r.get_instance_id(),r.hull.get_rid(),r.crew.get_instance_id()]
	for rider in r.crew._riders:
		ids.append(rider.vest.get_rid())
		for part: RigidBody2D in rider.parts:
			ids.append(part.get_rid())
	return ids

func trial(game: Node, deep: bool, ignition: float) -> Dictionary:
	if game.menu: tap(KEY_F6 if deep else KEY_O)
	var r: Node=game.run
	var b: Node=r.hull
	var ids:=custody(r)
	expect(not game.menu and game.dive_survey_run and game.deep_survey_run==deep and game.dive_survey_leg==0
		and not game._ranked_origin() and game.route==5 and game.boat==2 and b.stern_boost_count==0,
		"Fresh raw mode, exact ordinary hull, no record eligibility")
	expect(not b.sandbox_recharge and not b.helm.sandbox_torque,"No recharge shortcut or torque override")
	key(KEY_CTRL,true);key(KEY_W,true);key(KEY_D,true)
	for frame in 120:
		if r.tick>=42 or r.done!="": break
		await physics_frame
	expect(r.tick==42 and r.done=="","42 accepted raw approach ticks")
	var launch: Vector2=b.position
	key(KEY_D,false);key(KEY_W,false);key(KEY_CTRL,false)
	key(KEY_SPACE,true);key(KEY_G,true);key(KEY_SHIFT,true)
	var second_t:=-1
	var second_x:=-1.0
	var intermediate: Array=[]
	var marks: Array=[]
	var previous_count:=0
	var previous_leg:=0
	var identity:=true
	for i in 380:
		if r.done!="": break
		identity=identity and ids==custody(game.run)
		var leg: int=game.dive_survey_leg
		var info: RefCounted=game.dive_survey
		if leg>previous_leg:
			intermediate=[r.tick,b.position.x,info.mark_count,game.dive_survey_progress(),b.stern_boost_count]
			previous_count=0
			previous_leg=leg
		if info.mark_count>previous_count:
			marks.append([leg,info.mark_count,r.tick,b.position.x,info.full_depth])
			previous_count=info.mark_count
		if r.tick>=42+(15 if deep else 24) and (second_t<0 or r.tick>=second_t+48):
			key(KEY_SHIFT,false);key(KEY_G,false)
		if deep and ignition>0 and leg==1 and b.stern_boost_ready and b.position.x>=ignition and second_t<0:
			second_t=r.tick
			second_x=b.position.x
			key(KEY_G,true);key(KEY_SHIFT,true)
		await physics_frame
	for k: Key in [KEY_W,KEY_D,KEY_CTRL,KEY_SPACE,KEY_G,KEY_SHIFT]: key(k,false)
	var info: RefCounted=game.dive_survey
	var row := {"deep":deep,"ignition":ignition,"launch_x":launch.x,"second_t":second_t,"second_x":second_x,
		"intermediate":intermediate,"marks":marks,"done":r.done,"leg":game.dive_survey_leg,"completion":info.completed,
		"recovery_ticks":info.recovery_ticks,"recovery_px":info.recovery_distance,"clearance":info.full_depth,
		"finish_x":b.position.x,"ticks":r.tick,"crew":r.crew.aboard(),"burns":b.stern_boost_count,"identity":identity,
		"eligible":game._eligible_for_best()}
	print("DEEP SURVEY RAW ",JSON.stringify(row))
	return row

func go() -> void:
	if "--isolated-deep-survey-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		push_error("Deep Survey needs an explicit fresh profile")
		quit(2);return
	var cfg:=ConfigFile.new()
	cfg.set_value("solo_rides_v1","5_3_2",999.0)
	cfg.set_value("solo_splits_v1","5_3_2",[501,1003,1505])
	cfg.set_value("course_clearances_v1","5",2)
	if cfg.save(SLOT)!=OK: quit(2);return
	var seed:=FileAccess.get_file_as_bytes(SLOT)
	var g:=Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await physics_frame
	# Different real dock selection to verify that both surveys restore it.
	tap(KEY_3);tap(KEY_TAB)
	var prior: Vector2i=Vector2i(g.route,g.boat)
	var positive: Dictionary=await trial(g,true,350.0)
	expect(positive.done=="SURVEY COMPLETE" and positive.burns==2 and positive.crew==2 and positive.identity and not positive.eligible,
		"Two sequential unreplaced real dives and upright finish")
	expect(positive.intermediate.size()==5 and positive.intermediate[2]==0 and positive.intermediate[3]==0.5
		and positive.intermediate[4]==1 and positive.second_t>=positive.intermediate[0],
		"First recovery only opens the second route after full repayment")
	expect(positive.marks.size()==4 and positive.marks.all(func(m): return m[4]>=0.5)
		and positive.recovery_ticks>=15 and positive.recovery_px>=20 and positive.clearance<-.5,
		"Four true polygon crossings and a second stable surface recovery")
	tap(KEY_R)
	expect(g.deep_survey_run and g.dive_survey_leg==0 and g.dive_survey.mark_count==0 and g.run.hull.stern_boost_count==0,
		"Retry starts with neither dive or mark credited")
	tap(KEY_ESCAPE)
	expect(g.menu and not g.deep_survey_run and Vector2i(g.route,g.boat)==prior,"Escape restores dock selection")
	var late: Dictionary=await trial(g,true,400.0)
	expect(late.done=="SURVEY MISSED" and late.leg==1 and late.burns==2 and late.identity and not late.eligible,
		"A real second burn delayed past the submersion window receives no completion")
	tap(KEY_ESCAPE)
	var old: Dictionary=await trial(g,false,0.0)
	expect(old.done=="SURVEY COMPLETE" and old.burns==1 and old.crew==2 and old.leg==0 and old.identity and not old.eligible,
		"Original O still completes precisely one dive")
	for frame in 90:
		if g._finish_wait<=0.0: break
		await physics_frame
	expect(g.next_survey_available(),"Underkeel completion offers the next survey")
	tap(KEY_I)
	tap(KEY_N)
	expect(not g.deep_survey_run and g.run.done=="SURVEY COMPLETE","Inspection cannot launch the next survey")
	tap(KEY_I)
	tap(KEY_N)
	expect(g.deep_survey_run and g.run.tick==0 and g.run.crew.aboard()==2,
		"Next survey launches a fresh boat and crew")
	if g.deep_survey_run:
		var linked: Dictionary=await trial(g,true,350.0)
		expect(linked.done=="SURVEY COMPLETE" and linked.marks.size()==4 and linked.crew==2 and not linked.eligible,
			"Deep Survey launched from Underkeel completes both dives and stays unranked")
		for frame in 90:
			if g._finish_wait<=0.0: break
			await physics_frame
		expect(not g.next_survey_available(),"Deep Survey completion does not offer itself")
	tap(KEY_ESCAPE)
	expect(g.menu and Vector2i(g.route,g.boat)==prior,"Chaining both surveys restores the original dock")
	expect(FileAccess.get_file_as_bytes(SLOT)==seed,"Survey success, miss and retry preserved all campaign record bytes")
	tap(KEY_ENTER)
	expect(g._ranked_origin() and not g.dive_survey_run and not g.deep_survey_run
		and Vector2i(g.route,g.boat)==prior and g.run.crew.aboard()==2 and not g.run.hull.sandbox_dive,
		"Normal subsequent rescue launch unchanged and ranked")
	print("DEEP SURVEY CHECKS ",checks," failures ",failures)
	g.queue_free(); await process_frame
	quit(int(failures>0))
