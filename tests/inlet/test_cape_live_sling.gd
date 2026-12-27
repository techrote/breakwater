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

func axis(i: JoyAxis,v: float) -> void:
	var e:=InputEventJoypadMotion.new()
	e.device=7
	e.axis=i
	e.axis_value=v
	Input.parse_input_event(e);Input.flush_buffered_events()

func drive(recover: bool) -> Dictionary:
	var r: Node=g.run
	var h: Node=r.hull
	var sling: Node=g.sling
	var initial: Array[int]=[]
	for rider in r.crew._riders: initial.append(rider.vest.get_instance_id())
	check(r.crew.aboard()==2 and sling.rider==null and sling.helm().is_empty(),"two seated at dock, no recovery overlay")
	var saw_air:=false
	var saw_loss:=false
	var took_frame:=false
	var saw_pickup:=false
	var distance:=9999.0
	var loss_angle:=0.0
	for i in 2600:
		if not r.done.is_empty():break
		var x: float=h.position.x
		var throttle:=1.0
		var trim:=0.8 if x>=1470.0 and x<1780.0 else 0.0
		pad(JOY_BUTTON_RIGHT_SHOULDER,x>=1420.0 and h.stern_boost_count==0)
		saw_air=saw_air or h.air_time>=0.15
		if sling.rider!=null:
			if not saw_loss:
				saw_loss=true
				loss_angle=h.rotation
				await shot("actual-overboard" if recover else "miss-overboard")
			if recover:
				var guide: Dictionary=sling.helm()
				if guide.get("phase","")=="PICKUP" and not saw_pickup and sling.dwell>0:
					saw_pickup=true
					check(is_equal_approx(float(guide.meter),float(sling.dwell)/sling.HOLD_TICKS),"pickup meter uses actual dwell")
					await shot("pickup-window")
				pad(JOY_BUTTON_LEFT_SHOULDER,true)
				if sling.secure_tick<0:
					var target: float=clampf(sling._delta().x*1.6,-65.0,42.0)
					var error: float=target+sling._relative_velocity().x
					throttle=clampf(error*0.017,-0.52,0.40)
					trim=0.0
					distance=minf(distance,sling._delta().length())
					if i%120==0:print("RECOVER ",[i,x,h.rotation,sling._delta(),sling._relative_velocity(),h.wet,throttle,r.crew.aboard(),sling.rider.splashed,sling.rider.root_broken])
				else:
					throttle=0.67
					trim=0.0
					if not took_frame and r.tick>=sling.secure_tick+22:
						took_frame=true
						check(guide.get("phase","")=="TOW" and float(guide.meter)>=0.0 and float(guide.meter)<=1.0,"slung rider reports bounded live line load")
						check(g.hud.live_first_loss_notice()=="CREW IN SLING","tow prompt does not call recovered crew lost")
						await shot("same-vest-tow")
		axis(JOY_AXIS_LEFT_X,trim)
		axis(JOY_AXIS_TRIGGER_RIGHT,maxf(throttle,0.0))
		axis(JOY_AXIS_TRIGGER_LEFT,maxf(-throttle,0.0))
		await physics_frame
	if recover: check(saw_pickup and took_frame,"pickup and tow meters during real rescue")
	power(0.0)
	axis(JOY_AXIS_TRIGGER_LEFT,0.0)
	axis(JOY_AXIS_LEFT_X,0.0)
	pad(JOY_BUTTON_LEFT_SHOULDER,false)
	pad(JOY_BUTTON_RIGHT_SHOULDER,false)
	for i in 71:await physics_frame
	await shot("cape-towed-home" if recover else "cape-crew-short")
	var row: Dictionary={"result":g.cape_reserve_result(),"summary":g.cape_beacon_summary(),"ticks":r.tick,
		"loss_tick":r.first_loss_tick,"loss":r.loss_cause,"loss_angle":loss_angle,"air":saw_air,
		"secure":sling.secure_tick,"original_rider":sling.body_id in initial,"held":r.crew.aboard(),
		"overboard":sling.overboard_tick,"nearest":distance,"ranked":g._ranked_origin()}
	print("CAPE LIVE SLING ",JSON.stringify(row))
	return row

func go() -> void:
	if "--isolated-cape-reserve" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):quit(2);return
	var cfg:=ConfigFile.new()
	cfg.set_value("solo_rides_v1","14_2_3",123.0)
	check(cfg.save(SLOT)==OK,"isolated record fixture")
	var saved:=FileAccess.get_file_as_bytes(SLOT)
	g=Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await physics_frame
	for i in 4:tap(KEY_LEFT)
	check(g.menu and g.route==14,"Black Cape dock")
	tap(KEY_Z)
	var rescue:=await drive(true)
	check(rescue.loss=="HARD LANDING" and rescue.air and rescue.overboard>=0 and rescue.original_rider,"actual impact unseats one after jet")
	check(rescue.secure>rescue.overboard and rescue.result=="CREW TOWED HOME" and rescue.held==1,"same vest actually towed home")
	tap(KEY_R)
	var miss:=await drive(false)
	check(miss.air and miss.overboard>=0 and miss.secure<0 and miss.result=="CREW SHORT","overboard rider cannot be credited without a sling")
	tap(KEY_TAB)
	check(g.menu and not g.cape_reserve_run and FileAccess.get_file_as_bytes(SLOT)==saved,"dock and records unchanged")
	quit(failures)
