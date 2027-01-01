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

func shot(name: String) -> void:
	var dir := OS.get_environment("BREAKWATER_PROOF")
	if dir.is_empty(): return
	await RenderingServer.frame_post_draw
	expect(root.get_texture().get_image().save_png(dir.path_join(name+".png"))==OK,"Render "+name)

func queue_shot(name: String) -> void:
	var dir := OS.get_environment("BREAKWATER_PROOF")
	if dir.is_empty(): return
	RenderingServer.frame_post_draw.connect(func() -> void:
		expect(root.get_texture().get_image().save_png(dir.path_join(name+".png"))==OK,"Render "+name)
	, CONNECT_ONE_SHOT)

func go() -> void:
	if "--isolated-deep-survey-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT): quit(2);return
	var cfg:=ConfigFile.new()
	cfg.set_value("solo_rides_v1","5_3_2",999.0)
	expect(cfg.save(SLOT)==OK,"Seed isolated ranked profile")
	var seed:=FileAccess.get_file_as_bytes(SLOT)
	var g:=Game.instantiate()
	root.add_child(g)
	await physics_frame
	await retake(g,seed,true)
	await retake(g,seed,false)
	print("DEEP RETAKE CHECKS ",checks-failures,"/",checks)
	quit(int(failures>0))

func retake(g: Node, seed: PackedByteArray, good: bool) -> void:
	var missed: Dictionary = await trial(g,true,400.0)
	expect(missed.done=="SURVEY MISSED" and missed.leg==1 and missed.crew==2,"Actual late second dive misses only the remaining leg")
	var r: Node=g.run
	var hull: Node=r.hull
	var ids:=custody(r)
	for f in 90:
		if g._finish_wait<=0.0: break
		await physics_frame
	expect(g.deep_retake_available(),"Missed late dive with both crew offers a single retake")
	if good: await shot("deep-missed-offer")
	tap(KEY_N)
	expect(g.deep_retake_used and not g.deep_retake_armed and r.done=="" and g.dive_survey_leg==1 and custody(r)==ids,"Same hull, crew and first survey leg continue")
	var heading := false
	var pictured_reverse := false
	var begin := -1
	var rearm_x := 0.0
	var launch_x: float = g.DEEP_RETAKE_DIVE if good else 365.0
	var pulse := 44 if good else 48
	var min_v := 0.0
	var sampled: Array = []
	var counts := 0
	var helm_x := 270.0
	key(KEY_SPACE,true)
	key(KEY_S,true)
	for j in 3000:
		if not r.done.is_empty(): break
		var x: float=hull.position.x
		min_v=minf(min_v,hull.linear_velocity.x)
		if good and not pictured_reverse and not heading and x<405.0:
			pictured_reverse=true
			queue_shot("deep-reverse-to-buoy")
		if not heading and g.deep_retake_armed and x<=g.DEEP_RETAKE_BERTH:
			rearm_x=x
			heading=true
			key(KEY_S,false)
			key(KEY_W,true)
			if good: queue_shot("deep-astern-ready")
		if heading and begin<0:
			key(KEY_D,helm_x>0.0 and x>=helm_x)
			if x>=launch_x and hull.linear_velocity.x>0.0 and hull.stern_boost_ready:
				begin=r.tick
				var t := {"x":x,"v":hull.linear_velocity.x,"angle":hull.rotation,"time":r.tick}
				print("RETAKE START ",JSON.stringify(t))
				key(KEY_W,false)
				key(KEY_D,false)
				key(KEY_G,true)
				key(KEY_SHIFT,true)
		if begin>=0 and r.tick>=begin+pulse:
			key(KEY_SHIFT,false)
			key(KEY_G,false)
		if g.dive_survey.mark_count>counts:
			counts=g.dive_survey.mark_count
			sampled.append([r.tick,x,g.dive_survey.full_depth])
			if counts==2 and good: queue_shot("deep-submerged-retake")
		await physics_frame
	for k: Key in [KEY_W,KEY_S,KEY_D,KEY_SPACE,KEY_G,KEY_SHIFT]: key(k,false)
	print("DEEP RETAKE ",JSON.stringify({"done":r.done,"tick":r.tick,"alive":r.crew.aboard(),"marks":sampled,"rearm_x":rearm_x,"min_v":min_v,"begin":begin,"actual_burns":hull.stern_boost_count,"finish_x":hull.position.x,"same":custody(r)==ids,"bank":g.dive_survey.recovery_ticks,"why":g.dive_survey_miss_hint(),"record_same":FileAccess.get_file_as_bytes(SLOT)==seed}))
	for f in 90:
		if g._finish_wait<=0.0: break
		await physics_frame
	expect(hull.stern_boost_count==3 and begin>0 and min_v<-100.0 and rearm_x<=g.DEEP_RETAKE_BERTH and custody(r)==ids and r.crew.aboard()==2,
		"Real sternway to reset followed by a third native burn, original bodies, both crew")
	if good:
		expect(r.done=="SURVEY COMPLETE" and sampled.size()==2 and sampled.all(func(m): return m[2]>=0.5) and g.dive_survey.recovery_ticks>=15,
			"Both real underwater polygon windows and standard supported recovery required again")
	else:
		expect(r.done=="SURVEY MISSED" and sampled.is_empty() and not g.deep_retake_available(),"Early retake still fails and cannot loop indefinitely")
	await shot("deep-retake-result" if good else "deep-retake-failed")
	tap(KEY_ESCAPE)
	expect(g.menu and not g.deep_retake_used and FileAccess.get_file_as_bytes(SLOT)==seed,"Restores dock and ranked bytes")
