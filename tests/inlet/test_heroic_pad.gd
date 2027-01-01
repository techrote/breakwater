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

func play(swap: bool) -> void:
	var g:=Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await physics_frame
	tap(JOY_BUTTON_X)
	check(g.menu and not g.heroic_run and g.boat==1,"Dock left face remains hull selection outside guide")
	var chosen := Vector2i(g.route,g.boat)
	if g.pad_swap_shoulders!=swap: tap(JOY_BUTTON_RIGHT_STICK)
	if g.toggle_brace: tap(JOY_BUTTON_LEFT_STICK)
	tap(JOY_BUTTON_Y)
	check(g.show_help,"Top face opens the Field Guide")
	tap(JOY_BUTTON_BACK)
	check(g.menu and g.show_help and not g.intercept_run,"View remains blocked while the guide is open")
	await capture("heroic-guide")
	tap(JOY_BUTTON_X)
	var r:Node=g.run
	check(not g.show_help and not g.menu and g.heroic_run and g.intercept_run and g.intercept_job==null and g.boat==2 and r.tick==0,
		"Guide left face opens stock Heroic, not Fowl or ranked")
	if not g.heroic_run:
		g.queue_free()
		await process_frame
		return
	var jet := JOY_BUTTON_LEFT_SHOULDER if swap else JOY_BUTTON_RIGHT_SHOULDER
	var brace := JOY_BUTTON_RIGHT_SHOULDER if swap else JOY_BUTTON_LEFT_SHOULDER
	var jet_label := "LB" if swap else "RB"
	var brace_label := "RB" if swap else "LB"
	check(g.hud.heroic_approach_line(r.hull.position.x,true).contains(brace_label+" BRACE"),"Launch hint names the configured brace shoulder")
	var fired := false
	var saw_jet_hint := false
	var took_approach_frame := false
	var contact := -1
	var bank := -1
	var target := RID()
	var correct_contact := false
	analog(JOY_AXIS_TRIGGER_RIGHT,1.0)
	button(brace,true)
	for i in range(3000):
		if not r.done.is_empty(): break
		var x:float=r.hull.position.x
		if not target.is_valid():
			for row:Dictionary in r.hazards.targets():
				if int(row.id)==1: target=row.body.get_rid()
		analog(JOY_AXIS_LEFT_X,-1.0 if x>=1160.0 and x<1330.0 else 0.0)
		if visual and not took_approach_frame and x>=1190.0:
			took_approach_frame=true
			await capture("heroic-approach")
		if x>=1250.0 and not fired:
			var hint:String=g.hud.heroic_approach_line(x,r.hull.stern_boost_ready)
			saw_jet_hint=hint.contains(jet_label) and not hint.contains("SHIFT")
			button(jet,true)
			fired=true
		else: button(jet,false)
		await physics_frame
		var rec:Dictionary=r.hazards.last_bow_swat
		if contact<0 and not rec.is_empty() and int(rec.get("tick",-1))==int(r.tick):
			contact=r.tick
			correct_contact=target.is_valid() and rec.rid==target and r.hull.wet<.055 and not r.hull.stern_supported
		if bank<0 and int(g.heroic_ledger.snapshot().base)>0: bank=r.tick
	analog(JOY_AXIS_TRIGGER_RIGHT,0.0)
	analog(JOY_AXIS_LEFT_X,0.0)
	button(brace,false)
	button(jet,false)
	var score:Dictionary=g.heroic_ledger.snapshot()
	check(saw_jet_hint and fired and r.hull.stern_boost_count==1,"Real boost ignition used the named shoulder")
	check(correct_contact and contact>g._heroic_ignition and bank>contact and bank<r.tick,"Actual airborne bow hit and supported recovery bank")
	check(r.done=="HOME" and r.crew.aboard()==2 and score.total==200 and score.multiplier==2,"Both home doubles the landed stunt")
	check(not g._ranked_origin() and FileAccess.get_file_as_bytes(SLOT)==record,"Heroic never writes ranked progress")
	print("HEROIC PAD ",JSON.stringify({"swapped":swap,"ignition":g._heroic_ignition,"contact":contact,"bank":bank,"finish":r.tick,"crew":r.crew.aboard(),"score":score.total}))
	if visual:
		for i in 72: await physics_frame
		await capture("heroic-home")
	tap(JOY_BUTTON_A)
	await physics_frame
	check(g.heroic_run and g.run.tick==0 and int(g.heroic_ledger.snapshot().total)==0,"Bottom face retries the same exhibition with no stale score")
	tap(JOY_BUTTON_START)
	tap(JOY_BUTTON_B)
	check(g.menu and not g.heroic_run and Vector2i(g.route,g.boat)==chosen,"Pad Back restores the starting berth and hull")
	g.queue_free()
	await process_frame
	await physics_frame

func run_all() -> void:
	visual=not OS.get_environment("BREAKWATER_PROOF").is_empty()
	if "--isolated-heroic-pad" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	var seed := ConfigFile.new()
	seed.set_value("solo_rides_v1","3_2_3",112.0)
	check(seed.save(SLOT)==OK,"Seed isolated ranked record")
	record=FileAccess.get_file_as_bytes(SLOT)
	if not visual: await play(false)
	await play(true)
	print("HEROIC PAD CHECKS ",checks-failures,"/",checks)
	quit(int(failures>0))
