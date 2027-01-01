extends SceneTree
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var g: Node
var held := {}
var failures := 0
var capture_root := OS.get_environment("BREAKWATER_PROOF")
func _initialize() -> void: go.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		push_error(label)
func tap(k: Key) -> void:
	for pressed: bool in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k; e.physical_keycode=k; e.pressed=pressed
		Input.parse_input_event(e);Input.flush_buffered_events()
func pad(btn: JoyButton, on: bool) -> void:
	if held.get(btn,false)==on: return
	held[btn]=on
	var e:=InputEventJoypadButton.new()
	e.device=7;e.button_index=btn;e.pressed=on
	Input.parse_input_event(e);Input.flush_buffered_events()
func power(p: float) -> void:
	var e:=InputEventJoypadMotion.new()
	e.device=7;e.axis=JOY_AXIS_TRIGGER_RIGHT;e.axis_value=p
	Input.parse_input_event(e);Input.flush_buffered_events()
func shot(name: String) -> void:
	if capture_root.is_empty(): return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(capture_root.path_join(name+".png"))==OK,name+" frame")
func burn_visual(launch_x: float) -> bool:
	return launch_x==1470.0
func drive(launch_x: float, recover: bool = false) -> Dictionary:
	var r: Node=g.run
	var hull: RigidBody2D=r.hull
	var id:=hull.get_rid()
	var beacon: Node=g.cape_beacon
	var seen_air:=false
	var seen_bank:=false
	var seen_guide:=false
	var first_wet:=1.0
	var first_supported:=true
	var first_touch:=false
	var recovery_seen:=false
	var recovery_approach:=false
	var rushed_contact:=false
	var recovery_guide:=false
	var spare_guide:=false
	var spare_seen:=false
	pad(JOY_BUTTON_LEFT_SHOULDER,true)
	power(1.0)
	for i in 2300:
		if not r.done.is_empty():break
		var x:float=hull.position.x
		if launch_x==-3.0:
			power(0.16 if x>=2400.0 and beacon.recovery_tick<0 and x<2835.0 else 1.0)
		elif recover:
			power(0.20 if x>=2000.0 and beacon.recovery_tick<0 and x<2410.0 else 1.0)
		pad(JOY_BUTTON_RIGHT_SHOULDER,launch_x>0.0 and x>=launch_x and hull.get("stern_boost_count")==0)
		seen_guide=seen_guide or g.cape_reserve_cue()=="REACH THE AIR BEACON"
		if launch_x==1300.0 and not seen_air and x>=1379.0 and x<1386.0: await shot("cape-air-approach")
		if not seen_air and beacon.pickup_tick>=0:
			seen_air=true
			first_wet=hull.get("wet")
			first_supported=hull.get("stern_supported")
			first_touch=beacon.sensor.overlaps_body(hull)
			if launch_x==1300.0: await shot("cape-beacon-contact")
		if not seen_bank and beacon.bank_tick>=0:
			seen_bank=true
			if launch_x==1300.0: await shot("cape-supported-landing")
		recovery_guide=recovery_guide or g.cape_reserve_cue()=="AMBER FLOAT / EASE + BRACE"
		rushed_contact=rushed_contact or beacon.recovery_contact
		spare_guide=spare_guide or g.cape_reserve_cue()=="SPARE FLOAT AHEAD / EASE + BRACE"
		if launch_x==-3.0 and beacon.spare_recovered and not spare_seen:
			spare_seen=true
			await shot("cape-spare-contact")
		if burn_visual(launch_x) and not recovery_approach and x>=2260.0 and beacon.recovery_tick<0:
			recovery_approach=true
			await shot("cape-surface-approach")
		if recover and not recovery_seen and beacon.recovery_tick>=0:
			recovery_seen=true
			if burn_visual(launch_x): await shot("cape-surface-recovery")
		await physics_frame
	power(0.0)
	pad(JOY_BUTTON_LEFT_SHOULDER,false)
	pad(JOY_BUTTON_RIGHT_SHOULDER,false)
	if launch_x==-3.0:
		await shot("cape-spare-return")
	var row: Dictionary={"command":launch_x,"ignition":g.cape_reserve_ignition_x,"pickup":beacon.pickup_tick,"bank":beacon.bank_tick,
		"overlap":first_touch,"dry_pickup":first_wet<.12 and not first_supported,"outcome":r.done,"result":g.cape_reserve_result(),
		"recover":recover,"spare":beacon.spare_recovered,"spare_guide":spare_guide,"rushed_contact":rushed_contact,"recovery_tick":beacon.recovery_tick,"recovery_speed":beacon.recovery_speed,"recovery_guide":recovery_guide,"beacon":g.cape_beacon_summary(),"crew":r.crew.aboard(),"ticks":r.tick,"same_hull":id==hull.get_rid(),"ranked":g._ranked_origin(),"seen_guide":seen_guide}
	print("CAPE BEACON ",JSON.stringify(row))
	return row
func go() -> void:
	if "--isolated-cape-reserve" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT): quit(2);return
	var cfg:=ConfigFile.new()
	cfg.set_value("solo_rides_v1","14_2_3",123.0)
	check(cfg.save(SLOT)==OK,"write isolated fixture")
	var saved:=FileAccess.get_file_as_bytes(SLOT)
	g=Game.instantiate();root.add_child(g);g.sound.set_muted(true)
	await physics_frame
	for i in 4:tap(KEY_LEFT)
	check(g.route==14 and g.menu,"real Black Cape dock")
	tap(KEY_Z)
	var attempts := [-1.0,-3.0] if not capture_root.is_empty() else [1300.0,1280.0,-1.0,-2.0,1470.0,-3.0]
	for burn: float in attempts:
		check(g.cape_reserve_run and g.cape_beacon.pickup_tick<0 and g.cape_beacon.bank_tick<0 and g.cape_beacon.recovery_tick<0,"fresh job starts with an unclaimed beacon")
		var s:=await drive(burn,burn==-2.0 or burn==1470.0)
		check(s.outcome=="HOME" and s.crew==2 and s.same_hull and not s.ranked,"real same-hull two-rider return")
		if burn==1300.0 or burn==1280.0:
			check(s.pickup>=0 and s.bank>s.pickup and s.dry_pickup and s.overlap and s.seen_guide,"real dry overlap followed by a supported landing")
			check(s.beacon=="AIR BEACON DELIVERED" and s.result=="RESERVE CLEARED","stunt and existing Reserve checked independently")
		elif burn==-2.0 or burn==1470.0:
			if burn>0: check(s.ignition>=burn and s.ignition<=g.CAPE_RESERVE_CLOSE,"late jet actually fired within the one-burn corridor")
			check(s.pickup<0 and s.recovery_tick>=0 and s.recovery_guide and s.recovery_speed<=185.0 and s.beacon=="RESCUE FLOAT DELIVERED","surface line uses real low-speed contact, and returns two riders")
		elif burn==-3.0:
			check(s.rushed_contact and s.spare and s.spare_guide and s.recovery_speed<=155.0 and s.beacon=="SPARE FLOAT DELIVERED","rush first float then ease and catch the distinct spare on the same run")
		else:
			check(s.rushed_contact and s.recovery_tick<0,"a real fast overlap cannot bank the float")
			check(s.pickup<0 and s.bank<0 and s.result=="JET NOT USED","safe rescue cannot collect the airborne pickup or clear Reserve")
		tap(KEY_R)
	tap(KEY_ESCAPE)
	check(g.menu and g.boat==0 and g.route==14 and not is_instance_valid(g.cape_beacon),"leave restores dock")
	tap(KEY_ENTER)
	check(g._ranked_origin() and not is_instance_valid(g.cape_beacon) and FileAccess.get_file_as_bytes(SLOT)==saved,"ranked route and saved record isolated")
	print("CAPE BEACON CONTRACT ",failures," failures")
	g.queue_free()
	await process_frame
	quit(int(failures>0))
