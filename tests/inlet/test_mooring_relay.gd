extends SceneTree
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var checks := 0
var failures := 0

func _initialize() -> void: go.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func tap(key: Key) -> void:
	for down: bool in [true,false]:
		var e := InputEventKey.new()
		e.keycode=key
		e.physical_keycode=key
		e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func brace(down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device=7
	e.button_index=JOY_BUTTON_LEFT_SHOULDER
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func axis(axis_id: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device=7
	e.axis=axis_id
	e.axis_value=value
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func throttle(value: float) -> void:
	axis(JOY_AXIS_TRIGGER_RIGHT,maxf(0.0,value))
	axis(JOY_AXIS_TRIGGER_LEFT,maxf(0.0,-value))

func arm(g: Node, relay: bool, rush_home := false) -> void:
	var r: Node=g.run
	var rid: RID=r.hull.get_rid()
	var crew_id: int=r.crew.get_instance_id()
	var b: Vector2=g.still_mooring_bounds()
	var max_dwell := 0
	var observed_bank := false
	var saw_white := false
	var continuous := true
	brace(true)
	for i in range(4300):
		if not r.done.is_empty(): break
		var x: float=r.hull.position.x
		var v: float=r.hull.linear_velocity.x
		var gas := 1.0
		if (relay and x>g.MOOR_RELAY_BEGIN-370.0 and g.moor_relay_tick<0) or (not rush_home and x>b.x-370.0):
			gas=clampf(.15+(36.0-v)*.035,-.82,.62)
		throttle(gas)
		await physics_frame
		if g.still_mooring_cue().begins_with("OPTIONAL RELAY"): saw_white=true
		max_dwell=maxi(max_dwell,g.moor_relay_dwell)
		if g.moor_relay_tick>=0 and not observed_bank:
			observed_bank=true
			check(r.braced and r.hull.stern_supported and r.hull.wet>=0.22 and absf(r.hull.linear_velocity.x)<=g.MOOR_SPEED+2.0,"Relay bank occurred on actual wet supported slow braced hull")
			check(not g.still_mooring_relay_delivered(),"Banked relay cannot claim delivery before HOME")
		continuous=continuous and g.run==r and r.hull.get_rid()==rid and r.crew.get_instance_id()==crew_id
	throttle(0.0)
	brace(false)
	check(continuous and r.done=="HOME" and r.crew.aboard()==2,"Same physical hull and crew reach HOME")
	check(g.still_mooring_result()==("SLOW ZONE MISSED" if rush_home else "MOORING CLEARED"),"Final berth outcome remains independent")
	check(not g._eligible_for_best() and r.stars==0,"Optional bonus remains unranked")
	check(saw_white,"Player-facing optional white relay cue seen")
	if relay and rush_home:
		check(g.moor_relay_tick>0 and g.moor_bank_tick<0 and g.moor_wash_failed and not g.still_mooring_relay_delivered(),"Banked relay with failed final berth cannot claim delivery")
	elif relay:
		check(g.moor_relay_tick>0 and g.moor_bank_tick>g.moor_relay_tick and max_dwell>=g.MOOR_RELAY_HOLD and g.still_mooring_relay_delivered(),"Genuine relay bank then final berth then home")
	else:
		check(g.moor_relay_tick<0 and max_dwell<g.MOOR_RELAY_HOLD and not g.still_mooring_relay_delivered(),"Fast passage cannot claim relay and ordinary completion remains valid")
	print("MOOR RELAY ",JSON.stringify({"relay":relay,"rush_home":rush_home,"ticks":r.tick,"crew":r.crew.aboard(),"same_hull":continuous,"relay_tick":g.moor_relay_tick,"relay_speed":g.moor_relay_speed,"dwell":max_dwell,"final_berth":g.moor_bank_tick,"arrival":g.moor_arrival_speed,"result":g.still_mooring_result(),"delivered":g.still_mooring_relay_delivered()}))

func go() -> void:
	if "--isolated-mooring-relay" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	var cfg := ConfigFile.new()
	cfg.set_value("solo_rides_v1","5_2_3",123.0)
	check(cfg.save(SLOT)==OK,"Seed isolated ranked record")
	var seed := FileAccess.get_file_as_bytes(SLOT)
	var g: Node=Game.instantiate()
	root.add_child(g)
	await physics_frame
	tap(KEY_6)
	tap(KEY_X)
	check(g.still_mooring_run and g.run.tick==0,"Actual Still Reach dock entry")
	await arm(g,true)
	tap(KEY_ENTER)
	check(g.moor_relay_tick<0 and g.moor_relay_dwell==0 and not g.still_mooring_relay_delivered(),"Retry creates fresh relay")
	await arm(g,false)
	tap(KEY_ENTER)
	await arm(g,true,true)
	tap(KEY_TAB)
	check(g.menu and g.route==5 and g.boat==0 and not g.still_mooring_run,"Original dock restored")
	check(FileAccess.get_file_as_bytes(SLOT)==seed,"Ranked bytes unchanged")
	g.queue_free()
	await process_frame
	await process_frame
	print("MOOR RELAY CHECKS ",checks," failures=",failures)
	quit(int(failures>0))

