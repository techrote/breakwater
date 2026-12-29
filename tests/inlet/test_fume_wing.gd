extends SceneTree
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
const Fume := preload("res://scripts/inlet/fume_wing.gd")
var down := {}
var checks := 0
var errors := 0
func _initialize() -> void: go.call_deferred()
func verify(ok: bool, msg: String) -> void:
	checks+=1
	if not ok:
		errors+=1
		push_error(msg)
func key(k: Key) -> void:
	for pressed in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k
		e.physical_keycode=k
		e.pressed=pressed
		Input.parse_input_event(e)
		Input.flush_buffered_events()
func pad(k: JoyButton, pressed: bool) -> void:
	if down.get(k,false)==pressed: return
	down[k]=pressed
	var e:=InputEventJoypadButton.new()
	e.device=7
	e.button_index=k
	e.pressed=pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func gas(value: float) -> void:
	var e:=InputEventJoypadMotion.new()
	e.device=7
	e.axis=JOY_AXIS_TRIGGER_RIGHT
	e.axis_value=value
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func reverse(value: float) -> void:
	var e:=InputEventJoypadMotion.new()
	e.device=7
	e.axis=JOY_AXIS_TRIGGER_LEFT
	e.axis_value=value
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func run_arm(line: String, pad_entry: bool) -> Dictionary:
	var g:=Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await physics_frame
	for i in 3: key(KEY_LEFT)
	verify(g.menu and g.route==15,"Fume Bank selected in the normal dock")
	key(KEY_TAB)
	verify(g.boat==1,"Dock selection retained separately")
	if pad_entry:
		pad(JOY_BUTTON_BACK,true)
		pad(JOY_BUTTON_BACK,false)
	else:
		key(KEY_F8)
	var r:Node=g.run
	var b:Node=r.hull
	verify(g.fume_wing_run and not g.menu and g.boat==0 and r.tick==0 and r.crew.aboard()==2 and not g._ranked_origin(),"Fume Wing launches at the actual dock on a fresh stock hull")
	var snap := {}
	var capture := ""
	var exit_pressed := false
	var exit_frame := false
	var checkpoints := {}
	var recovery = g.fume_wing.recovery
	var recovered_body := 0
	var pickup_tick := -1
	var tow_instruction := false
	var gate_hold_tick := -1
	var witness := {}
	var berth_pic := false
	var approach_instruction := false
	gas(1)
	for i in range(5000):
		if r.done!="": break
		var braced: bool = line=="safe" or (line in ["stunt","jet_exit"] and g.fume_wing.swat_tick>=0) or (line in ["late","tow","tow_rush"] and (b.position.x<1950.0 or g.fume_wing.swat_tick>=0))
		if line in ["tow","tow_rush"] and recovery.rider!=null:
			braced = recovery.rider.splashed
			if recovery.secured:
				if b.position.x>=r.sea.finish-210.0:
					var desired := 33.0 if line=="tow" else 66.0
					var power := clampf((desired-b.linear_velocity.x)*0.08,-0.48,0.85)
					gas(maxf(0.0,power))
					reverse(maxf(0.0,-power))
				else:
					gas(0.48)
					reverse(0.0)
			else:
				# Only normal pad axes; brake to the floating rider, then match speed.
				var desired := clampf((recovery._delta().x-6.0)*2.0,-65.0,65.0)
				var thrust := clampf((desired-b.linear_velocity.x)*0.022,-0.7,0.7)
				gas(maxf(0.0,thrust))
				reverse(maxf(0.0,-thrust))
		pad(JOY_BUTTON_LEFT_SHOULDER,braced)
		var firing: bool = line=="jet_exit" and b.position.x>=2600.0 and not exit_pressed and g.fume_wing.bank_tick>=0
		pad(JOY_BUTTON_RIGHT_SHOULDER,firing)
		exit_pressed = exit_pressed or firing
		await physics_frame
		if line in ["tow","tow_rush"] and recovery.rider!=null:
			var cue: String = g.fume_wing.status(r,"LB","RB")
			approach_instruction = approach_instruction or cue=="RIDER OVERBOARD / EASE OFF"
			tow_instruction = tow_instruction or cue=="IN SLING / EASE HOME"
			if recovered_body==0: recovered_body=recovery.rider.vest.get_instance_id()
			if pickup_tick<0 and recovery.secured:
				pickup_tick=recovery.secure_tick
				var proof := OS.get_environment("FUME_WING_FRAMES")
				if not proof.is_empty():
					await process_frame
					await RenderingServer.frame_post_draw
					verify(root.get_texture().get_image().save_png(proof.path_join("wing-sling-pickup.png"))==OK,"Rendered the actual pickup")
		if line in ["tow","tow_rush"] and recovery.secured:
			if gate_hold_tick<0 and b.position.x>=r.sea.finish and r.done.is_empty() and g.fume_wing.dock_tick<0:
				gate_hold_tick=r.tick
			var berth_dir := OS.get_environment("FUME_WING_FRAMES")
			if not berth_pic and not berth_dir.is_empty() and (g.fume_wing.dock_dwell>=5 or gate_hold_tick>0):
				berth_pic=true
				RenderingServer.frame_post_draw.connect(func() -> void:
					var image:=root.get_texture().get_image()
					verify(image.get_size()==Vector2i(640,360) and image.save_png(berth_dir.path_join("wing-berth-"+line+".png"))==OK,
						"Visible live dock custody or overshoot")
				,CONNECT_ONE_SHOT)
			if witness.is_empty() and g.fume_wing.dock_tick>=0:
				witness={"tick":r.tick,"vest":recovery.rider.vest.global_position.x-r.sea.finish,
					"vest_speed":absf(recovery.rider.vest.linear_velocity.x),"boat_speed":absf(b.linear_velocity.x),
					"dwell":g.fume_wing.dock_dwell,"same_vest":recovered_body==recovery.body_id}
		if snap.is_empty() and g.fume_wing.swat_tick>=0:
			snap={"x":b.position.x,"air":b.air_time,"wet":b.wet,"swat":g.fume_wing.swat_tick}
		if line=="stunt" and g.fume_wing.swat_tick==r.tick:
			var dir := OS.get_environment("FUME_WING_FRAMES")
			if not dir.is_empty():
				await process_frame
				await RenderingServer.frame_post_draw
				capture=dir.path_join("wing-contact.png")
				verify(root.get_texture().get_image().save_png(capture)==OK,"Native contact screenshot")
		if line=="jet_exit":
			var cue: String = g.fume_wing.status(r,"LB","RB")
			for pair: Array in [["choice","STUNT / STAY LOOSE"],["settle","BOW HIT"],["lead","JET AT MINT"],["window","MINT WINDOW"],["home","EXIT BANKED"]]:
				if cue.contains(pair[1]) and not checkpoints.has(pair[0]):
					checkpoints[pair[0]]=r.tick
					var output := OS.get_environment("FUME_WING_FRAMES")
					if not output.is_empty() and pair[0] in ["choice","window"]:
						await process_frame
						await RenderingServer.frame_post_draw
						verify(root.get_texture().get_image().save_png(output.path_join("wing-"+pair[0]+".png"))==OK,"Rendered "+pair[0]+" phase")
		if line=="jet_exit" and not exit_frame and g.fume_wing.exit_airborne and not OS.get_environment("FUME_WING_FRAMES").is_empty():
			exit_frame=true
			await process_frame
			await RenderingServer.frame_post_draw
			verify(root.get_texture().get_image().save_png(OS.get_environment("FUME_WING_FRAMES").path_join("wing-jet-hop.png"))==OK,"Visible second jump")
	gas(0)
	reverse(0.0)
	pad(JOY_BUTTON_LEFT_SHOULDER,false)
	var row := {"line":line,"outcome":g.fume_wing.result(r),"tick":r.tick,"swat":g.fume_wing.swat_tick,
		"exit_tick":g.fume_wing.exit_tick,"exit_airborne":g.fume_wing.exit_airborne,"exit_bank":g.fume_wing.exit_bank_tick,"jet_count":b.stern_boost_count,"bank":g.fume_wing.bank_tick,"crew":r.crew.aboard(),"contact":snap,"loss":r.loss_cause}
	print("FUME WING ",JSON.stringify(row))
	verify(r.done=="HOME" and r.crew.aboard()==(1 if line in ["late","tow","tow_rush"] else 2) and not g._eligible_for_best() and r.stars==0,"Actual rescue arrival, no campaign credit")
	if line=="safe": verify(row.outcome=="SAFE RESCUE" and row.swat<0,"Safe braced line without a swat")
	if line=="stunt": verify(row.outcome=="STUNT AND RESCUE" and row.bank>row.swat and row.swat>0 and row.exit_tick<0,"Native contact, stable supported landing, then both riders home")
	if line=="jet_exit":
		var phases := ["choice","settle","lead","window","home"]
		verify(checkpoints.size()==phases.size() and checkpoints.keys()==phases,"Approach, landing, advance jet warning, window and home cues occur before the relevant actions")
		print("FUME WING CUES ",JSON.stringify(checkpoints))
	if line=="jet_exit": verify(row.outcome=="STUNT AND RESCUE" and row.exit_bank>row.exit_tick and row.exit_tick>row.bank and row.jet_count==1 and row.exit_airborne,"Native second jump and supported landing with both crew")
	if line=="loose": verify(row.outcome=="SAFE RESCUE" and row.swat>0 and row.bank<0,"A hit without a controlled landing is not a stunt clear")
	if line=="late": verify(row.outcome=="RESCUE MISSED" and row.loss=="HARD LANDING","Late unbracing exposes the real hard-landing failure")
	if line=="tow":
		print("FUME TOW ",JSON.stringify({"loss_tick":r.first_loss_tick,"pickup":pickup_tick,"home":r.tick,
			"same_vest":recovered_body==recovery.body_id,"parted":recovery.parted,"seated":r.crew.aboard()}))
		verify(row.outcome=="SLING RESCUE" and recovery.secured and recovery.rider.splashed and not recovery.rider.root_broken and not recovery.parted,"Actual live tow counts as a distinct rescue, not a stunt or reseating")
		verify(r.loss_cause=="HARD LANDING" and pickup_tick>r.first_loss_tick and recovered_body!=0 and recovered_body==recovery.body_id,"Original intact vest returned, after the same real landing loss")
		verify(approach_instruction and tow_instruction,"Change live instructions from overboard recovery to easing home")
		verify(not witness.is_empty() and witness.same_vest and witness.tick<=r.tick and witness.dwell>=Fume.DOCK_TICKS
			and witness.vest>=-Fume.DOCK_LEAD and witness.vest<=Fume.DOCK_END
			and witness.vest_speed<=Fume.DOCK_SPEED and witness.boat_speed<=Fume.DOCK_SPEED,"The actual vest dwells in the physical berth under a braced and settled tow")
		print("FUME BERTH ",JSON.stringify({"line":line,"hold":gate_hold_tick,"home":r.tick,"docking":witness}))
	if line=="tow_rush":
		print("FUME BERTH ",JSON.stringify({"line":line,"hold":gate_hold_tick,"home":r.tick,"pickup":pickup_tick,
			"secured":recovery.secured,"miss":g.fume_wing.dock_missed,"docking":witness}))
		verify(pickup_tick>0 and recovery.secured and recovered_body==recovery.body_id and gate_hold_tick>0
			and witness.is_empty() and g.fume_wing.dock_missed and row.outcome=="RESCUE MISSED",
			"The original vest is still on the rope, but a fast berth overshoot cannot count as delivery")
	var d:=OS.get_environment("FUME_WING_FRAMES")
	if not d.is_empty():
		for i in 95:
			if g._finish_wait==0.0: break
			await physics_frame
		await RenderingServer.frame_post_draw
		verify(root.get_texture().get_image().save_png(d.path_join("wing-"+line+".png"))==OK,"Visible results at the dock")
	key(KEY_R)
	verify(g.fume_wing_run and g.run!=r and g.fume_wing.swat_tick<0 and g.fume_wing.exit_tick<0 and g.fume_wing.dock_tick<0 and g.fume_wing.dock_dwell==0 and not g.fume_wing.dock_missed and g.run.tick==0 and g.fume_wing.recovery.rider==null,"Retry starts the same job, fully reset")
	key(KEY_ESCAPE)
	verify(g.menu and g.route==15 and g.boat==1 and not g.fume_wing_run,"Back restores the original dock and selected boat")
	g.queue_free()
	await process_frame
	await physics_frame
	return row
func go() -> void:
	if "--isolated-fume-wing" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	for line: String in ["safe","stunt","loose","late","jet_exit","tow","tow_rush"]:
		if OS.get_environment("FUME_WING_CASE").is_empty() or line==OS.get_environment("FUME_WING_CASE"):
			await run_arm(line,line!="safe")
	verify(not FileAccess.file_exists(SLOT),"Neither line writes campaign records")
	print("FUME WING CHECKS ",checks," failures ",errors)
	quit(int(errors>0))
