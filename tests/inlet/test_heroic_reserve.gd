extends SceneTree
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var held := {}
var checks := 0
var failures := 0
var record: PackedByteArray
var visual := false

func _initialize() -> void: run_all.call_deferred()

func button(code: JoyButton, down: bool) -> void:
	if held.get(code,false)==down: return
	held[code]=down
	var e:=InputEventJoypadButton.new()
	e.device=7
	e.button_index=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code: JoyButton) -> void:
	button(code,true)
	button(code,false)

func analog(code: JoyAxis,value: float) -> void:
	var e:=InputEventJoypadMotion.new()
	e.device=7
	e.axis=code
	e.axis_value=value
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func capture(label: String) -> void:
	if not visual: return
	await process_frame
	await RenderingServer.frame_post_draw
	var path := OS.get_environment("BREAKWATER_PROOF").path_join(label+".png")
	check(root.get_texture().get_image().save_png(path)==OK,"Rendered "+label)

func key(code: Key) -> void:
	for down: bool in [true,false]:
		var e := InputEventKey.new()
		e.keycode=code
		e.physical_keycode=code
		e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func run_line(g: Node, early: bool) -> void:
	key(KEY_F5)
	var r: Node = g.run
	check(g.heroic_run and not g.menu and r.tick==0 and r.crew.aboard()==2,"Launch the original F5 unranked exhibition from the dock")
	analog(JOY_AXIS_TRIGGER_RIGHT,1.0)
	button(JOY_BUTTON_LEFT_SHOULDER,true)
	var xjet: float = 2500.0 if early else g.HEROIC_RESERVE_JET
	var fired := false
	var lead := -1
	var contact := -1
	var bank := -1
	var native_id := RID()
	var same_contact := false
	var first_seen := false
	for n in range(2500):
		if not r.done.is_empty(): break
		var x: float = r.hull.position.x
		analog(JOY_AXIS_LEFT_X,-1.0 if x>=xjet-90.0 and x<xjet+80.0 else 0.0)
		if x>=xjet and not fired:
			button(JOY_BUTTON_RIGHT_SHOULDER,true)
			fired=true
		else: button(JOY_BUTTON_RIGHT_SHOULDER,false)
		if lead<0 and x>=2360.0:
			lead=r.tick
			check(g.heroic_reserve_ready() and r.hull.stern_boost_count==0,"Reserve is live without any first-gull burn")
			if not early: await capture("reserve-approach")
		for t: Dictionary in r.hazards.targets():
			if int(t.id)==3: native_id=t.body.get_rid()
		await physics_frame
		var swat: Dictionary = r.hazards.last_bow_swat
		if not swat.is_empty() and swat.tick==r.tick:
			first_seen = first_seen or int(swat.id)==1
			if int(swat.id)==3 and contact<0:
				contact=r.tick
				same_contact = native_id.is_valid() and swat.rid==native_id and r.hull.wet<.055 and not r.hull.stern_supported
				if not early: await capture("reserve-contact")
		if bank<0 and int(g.heroic_ledger.snapshot().base)>0:
			bank = r.tick
			check(not g.heroic_reserve_ready(),"Once banked, no second score can be offered")
			if not early: await capture("reserve-landing")
	analog(JOY_AXIS_TRIGGER_RIGHT,0.0)
	analog(JOY_AXIS_LEFT_X,0.0)
	button(JOY_BUTTON_LEFT_SHOULDER,false)
	button(JOY_BUTTON_RIGHT_SHOULDER,false)
	var score: Dictionary = g.heroic_ledger.snapshot()
	check(r.done=="HOME" and r.crew.aboard()==2 and r.hull.stern_boost_count==1 and not first_seen,"Both return from the reserve-only choice using exactly one native burn")
	if early:
		check(contact<0 and score.total==0,"Early rocket dives past the real reserve target and cannot score")
	else:
		check(same_contact and contact>g._heroic_ignition and bank>contact and score.total==200 and score.swats==1,"Real reserve contact followed by supported landing and original 2x terminal award")
	check(not g._ranked_origin() and FileAccess.get_file_as_bytes(SLOT)==record,"Ranked bytes unchanged")
	print("HEROIC RESERVE ",JSON.stringify({"early":early,"lead":lead,"ignition":g._heroic_ignition,"contact":contact,"bank":bank,"finish":r.tick,"crew":r.crew.aboard(),"score":score.total}))
	for i in 72: await physics_frame
	await capture("reserve-missed" if early else "reserve-home")
	key(KEY_ESCAPE)
	check(g.menu and not g.heroic_run and not g.heroic_reserve_ready(),"Return clears reserve eligibility back at the original dock")

func run_all() -> void:
	visual=not OS.get_environment("BREAKWATER_PROOF").is_empty()
	if "--isolated-heroic-reserve" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	var seed := ConfigFile.new()
	seed.set_value("solo_rides_v1","3_2_3",112.0)
	check(seed.save(SLOT)==OK,"Seed isolated ranked record")
	record=FileAccess.get_file_as_bytes(SLOT)
	var g := Game.instantiate()
	root.add_child(g)
	await physics_frame
	await run_line(g,false)
	await run_line(g,true)
	check(g.route==0 and g.boat==0,"Original dock course and hull restored")
	print("HEROIC RESERVE CHECKS ",checks-failures,"/",checks)
	quit(int(failures>0))
