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
func drive(arm: String) -> void:
	var run: Node=g.run
	var hull: RigidBody2D=run.hull
	var cargo: Node=g.cape_beacon
	var body := hull.get_rid()
	var capture_miss := false
	var capture_float := false
	var contact := false
	power(1.0)
	pad(JOY_BUTTON_LEFT_SHOULDER,true)
	for i in 2300:
		if not run.done.is_empty(): break
		var x: float=hull.position.x
		pad(JOY_BUTTON_RIGHT_SHOULDER,x>=1300.0 and hull.stern_boost_count==0)
		if cargo.pickup_tick>=0 and not contact:
			contact=cargo.sensor.overlaps_body(hull) and hull.wet<.12 and not hull.stern_supported
			if arm=="fallback": await shot("cape-catch-before-miss")
		if arm!="clean" and cargo.pickup_tick>=0:
			pad(JOY_BUTTON_LEFT_SHOULDER,cargo.air_miss_tick>=0)
			if arm=="fallback":
				power(.20 if x>=2000.0 and cargo.recovery_tick<0 and x<2410.0 else 1.0)
			if cargo.air_miss_tick>=0 and not capture_miss and x>=2240:
				capture_miss=true
				if arm=="fallback": await shot("cape-fallback-live")
		if cargo.recovery_tick>=0 and not capture_float:
			capture_float=true
			if arm=="fallback": await shot("cape-native-float")
		await physics_frame
	power(0)
	pad(JOY_BUTTON_LEFT_SHOULDER,false)
	pad(JOY_BUTTON_RIGHT_SHOULDER,false)
	check(run.done=="HOME" and run.crew.aboard()==2 and contact and hull.get_rid()==body,"Same native boat physically caught the beacon dry and carries both home")
	if arm=="clean":
		check(cargo.air_miss_tick<0 and cargo.bank_tick>cargo.pickup_tick and cargo.recovery_tick<0 and g.cape_beacon_summary()=="AIR BEACON DELIVERED","Original supported landing banks exactly the air route")
	elif arm=="fallback":
		check(cargo.air_miss_tick>cargo.pickup_tick and cargo.bank_tick<0 and cargo.recovery_tick>cargo.air_miss_tick and g.cape_beacon_summary()=="RESCUE FLOAT DELIVERED","A missed landing reopens a real low-speed native float overlap and delivers it at home")
	else:
		check(cargo.air_miss_tick>cargo.pickup_tick and cargo.bank_tick<0 and cargo.recovery_tick<0 and g.cape_beacon_summary()=="LANDING AND FLOATS MISSED","After the same missed landing, full speed skips the floats without credit")
	print("CAPE ROLLBACK ",JSON.stringify({"arm":arm,"time":run.tick,"done":run.done,"crew":run.crew.aboard(),"loss":run.loss_cause,"pickup":cargo.pickup_tick,"bank":cargo.bank_tick,"miss":cargo.air_miss_tick,"float":cargo.recovery_tick,"float_speed":cargo.recovery_speed,"same_hull":hull.get_rid()==body,"result":g.cape_beacon_summary()}))
	for j in 72: await physics_frame
	if arm!="clean": await shot("cape-"+arm+"-home")

func go() -> void:
	if "--isolated-cape-reserve" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT): quit(2);return
	var cfg:=ConfigFile.new()
	cfg.set_value("solo_rides_v1","14_2_3",123.0)
	check(cfg.save(SLOT)==OK,"write isolated fixture")
	var saved:=FileAccess.get_file_as_bytes(SLOT)
	g=Game.instantiate()
	root.add_child(g)
	await physics_frame
	for i in 4: tap(KEY_LEFT)
	check(g.route==14 and g.menu,"real Black Cape dock")
	tap(KEY_Z)
	for arm: String in ["clean","fallback","rush"]:
		check(g.cape_reserve_run and g.cape_beacon.air_miss_tick<0,"Start and Retry reset the actual landing decision")
		await drive(arm)
		tap(KEY_R)
	tap(KEY_ESCAPE)
	check(g.menu and g.boat==0 and g.route==14 and FileAccess.get_file_as_bytes(SLOT)==saved,"Dock restoration and no ranked write")
	print("CAPE ROLLBACK CHECKS ",failures," failures")
	quit(int(failures>0))
