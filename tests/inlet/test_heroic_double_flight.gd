extends SceneTree
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var held := {}
var checks := 0
var failures := 0
var record: PackedByteArray
func _initialize() -> void: run_all.call_deferred()
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
func button(code: JoyButton, down: bool) -> void:
	if held.get(code,false)==down: return
	held[code]=down
	var e:=InputEventJoypadButton.new()
	e.device=7
	e.button_index=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func axis(code: JoyAxis,v:float) -> void:
	var e:=InputEventJoypadMotion.new()
	e.device=7
	e.axis=code
	e.axis_value=v
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func tap(code:Key) -> void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=code
		e.physical_keycode=code
		e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
func pad_right() -> void:
	button(JOY_BUTTON_DPAD_RIGHT,true)
	button(JOY_BUTTON_DPAD_RIGHT,false)
func trial(g:Node, dual:bool, second:float, counter_trim:bool, use_pad_select:bool) -> void:
	tap(KEY_F5)
	check(g.heroic_run and not g.heroic_dual_run and g.run.tick==0,"Default Heroic still single-flight")
	if dual:
		if use_pad_select: pad_right()
		else: tap(KEY_N)
		check(g.heroic_dual_run and not g.run.launched and not g.heroic_reserve_ready(),"Optional Double Flight begins at real dock and requires first bank")
	var r:Node=g.run
	var hull:Node=r.hull
	var hull_rid:RID=hull.get_rid()
	var crew_id:int=r.crew.get_instance_id()
	var fired:=0
	var contacts:Array=[]
	var banks:Array=[]
	var bodies:Dictionary={}
	var hit2:=false
	var corrected:=false
	var previous:=0
	var second_cue:=false
	var trim_cue:=false
	var native_continuity:=true
	axis(JOY_AXIS_TRIGGER_RIGHT,1.0)
	button(JOY_BUTTON_LEFT_SHOULDER,true)
	for n in 2000:
		if not r.done.is_empty(): break
		var x:float=hull.position.x
		if n==100:
			tap(KEY_N)
			check(g.heroic_dual_run==dual and g.run==r and r.launched,"Midflight N cannot replace the active hull or selected contract")
		if hit2 and counter_trim and hull.rotation < -0.15 and not corrected:
			axis(JOY_AXIS_LEFT_X,1.0)
			var now:Dictionary=g.heroic_ledger.snapshot()
			trim_cue=trim_cue or (bool(now.pending) and int(now.base)==100)
		else:
			if hit2: corrected=true
			axis(JOY_AXIS_LEFT_X,-1.0 if (x>=1160 and x<1330) or (not hit2 and x>=second-90 and x<second+80) else 0.0)
		var fire:bool=(x>=1250.0 and fired==0) or (x>=second and fired==1)
		button(JOY_BUTTON_RIGHT_SHOULDER,fire)
		if fire: fired+=1
		if dual and previous==100 and not hit2 and x>=2400 and x<=g.HEROIC_DUAL_JET+20:
			second_cue=second_cue or (g.heroic_reserve_ready() and g.hud.heroic_reserve_line(x,hull.stern_boost_ready)!="KEEP BOTH CREW / DRIVE HOME")
		for row:Dictionary in r.hazards.targets():
			bodies[int(row.id)]=row.body.get_rid()
		await physics_frame
		native_continuity=native_continuity and g.run==r and hull.get_rid()==hull_rid and r.crew.get_instance_id()==crew_id
		var rec:Dictionary=r.hazards.last_bow_swat
		if not rec.is_empty() and int(rec.tick)==r.tick:
			contacts.append([rec.id,r.tick,hull.wet,bodies.get(int(rec.id))==rec.rid,not hull.stern_supported,g._heroic_ignition])
			if int(rec.id)==3: hit2=true
		var score:Dictionary=g.heroic_ledger.snapshot()
		if int(score.base)>previous:
			banks.append([r.tick,int(score.base),hull.stern_supported,hull.wet,hull.linear_velocity.x,r.braced])
			previous=int(score.base)
	axis(JOY_AXIS_TRIGGER_RIGHT,0.0)
	axis(JOY_AXIS_LEFT_X,0.0)
	button(JOY_BUTTON_LEFT_SHOULDER,false)
	button(JOY_BUTTON_RIGHT_SHOULDER,false)
	var score:Dictionary=g.heroic_ledger.snapshot()
	print("DOUBLE FLIGHT ",JSON.stringify({"dual":dual,"second":second,"contacts":contacts,"banks":banks,"finish":r.tick,"result":r.done,"crew":r.crew.aboard(),"burns":hull.stern_boost_count,"score":score.total,"native_continuity":native_continuity}))
	check(native_continuity and r.done=="HOME" and r.crew.aboard()==2 and hull.stern_boost_count==2,"Two native burns, uninterrupted hull and crew, real home")
	check(contacts.size()==2 and contacts[0][0]==1 and contacts[1][0]==3 and bool(contacts[0][3]) and bool(contacts[1][3]),"Two distinct native target RIDs")
	check(banks.size()>=1 and banks[0][0]>contacts[0][1] and banks[0][2] and banks[0][3]>=0.12 and banks[0][5],"First actual supported braced bank")
	if dual and counter_trim:
		check(float(contacts[1][2])<0.055 and contacts[1][4] and contacts[1][1]>contacts[1][5] and contacts[1][5]>contacts[0][5],"Second distinct recent airborne burn and contact")
		check(banks.size()==2 and banks[1][0]>contacts[1][1] and banks[1][0]<r.tick and banks[1][2] and banks[1][3]>=0.12 and banks[1][5] and score.total==400,"Second physically recovered bank then all crew home, 400")
		check(second_cue and trim_cue,"Second beacon cue and pending leveling guidance witnessed in game state")
	elif dual:
		check(float(contacts[1][2])>=0.055 and banks.size()==1 and score.total==200,"Matched wet second contact rejected; partial first bank only")
	else:
		check(banks.size()==1 and score.total==200,"Default single exhibition never awards the optional second bank")
	check(not g._ranked_origin() and FileAccess.get_file_as_bytes(SLOT)==record,"No records touched")
	for i in 72: await physics_frame
	if dual and not counter_trim:
		pad_right()
		check(g.heroic_run and not g.heroic_dual_run and g.run.tick==0 and g.run.hull.get_rid()!=hull_rid,"Result D-pad Right returns to a fresh single exhibition")
		pad_right()
		check(g.heroic_dual_run and g.run.tick==0,"Pre-launch D-pad Right selects fresh Double Flight again")
	else:
		tap(KEY_ENTER)
		await physics_frame
		check(g.heroic_dual_run==dual and g.run.tick==0 and not g.run.launched and g.run.hull.get_rid()!=hull_rid and int(g.heroic_ledger.snapshot().base)==0,"Retry retains variant, fresh physical hull/ledger")
	tap(KEY_ESCAPE)
	check(g.menu and not g.heroic_run and not g.heroic_dual_run and FileAccess.get_file_as_bytes(SLOT)==record,"Dock restores mode and ranked bytes")
func run_all() -> void:
	if "--isolated-double-flight" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT): quit(2);return
	var seed:=ConfigFile.new()
	seed.set_value("solo_rides_v1","3_2_3",112.0)
	seed.set_value("course_clearances_v1","3",2)
	check(seed.save(SLOT)==OK,"Private seeded ranked records")
	record=FileAccess.get_file_as_bytes(SLOT)
	var g:=Game.instantiate()
	root.add_child(g)
	await physics_frame
	g.sound.set_muted(true)
	await trial(g,true,2610.0,true,false)
	await trial(g,true,2630.0,false,true)
	await trial(g,false,2610.0,true,false)
	check(g.route==0 and g.boat==0,"Original dock restored")
	g.queue_free()
	await process_frame
	print("DOUBLE FLIGHT CHECKS ",checks-failures,"/",checks)
	quit(int(failures>0))
