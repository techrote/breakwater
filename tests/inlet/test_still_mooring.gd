extends SceneTree
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var g: Node
var checks := 0
var failures := 0
var visual := false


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

func capture(label: String) -> void:
	if not visual: return
	await process_frame
	await RenderingServer.frame_post_draw
	var p := OS.get_environment("BREAKWATER_PROOF").path_join(label+".png")
	check(root.get_texture().get_image().save_png(p)==OK,"Rendered "+label)

func arm(careful: bool, rush_dock := false, recover := false) -> void:
	var r: Node=g.run
	var b: Vector2=g.still_mooring_bounds()
	var progress_shown := false
	var wash_shown := false
	var most_x := 0.0
	var most_astern := 0.0
	var wash_body := 0
	brace(true)
	for i in range(3700):
		if not r.done.is_empty(): break
		var x: float=r.hull.position.x
		var v: float=r.hull.linear_velocity.x
		var gas := 1.0
		if careful and x>b.x-370.0 and (not rush_dock or g.moor_bank_tick<0):
			gas=clampf(.15+(36.0-v)*.035,-.82,.62)
		if recover and g.moor_wash_tick>=0:
			if wash_body==0: wash_body=r.hull.get_instance_id()
			most_x=maxf(most_x,x)
			most_astern=minf(most_astern,v)
			if g.moor_rebank_tick<0:
				var desired := clampf((b.y-45.0-x)*1.6,-78.0,34.0)
				gas=clampf(.04+(desired-v)*.04,-1.0,.36)
			else:
				gas=clampf(.15+(36.0-v)*.035,-.82,.62)
			if not wash_shown and x>r.sea.finish+35.0:
				wash_shown=true
				await capture("mooring-astern-wash")
		throttle(gas)
		if (careful or recover) and visual and not progress_shown and g.moor_dwell>=8:
			progress_shown=true
			await capture("mooring-approach")
		await physics_frame
	throttle(0.0)
	brace(false)
	var outcome: String=g.still_mooring_result()
	var receipt := {"careful":careful,"home":r.done,"crew":r.crew.aboard(),"ticks":r.tick,
		"settle_ticks":g.moor_dwell,"wash":g.moor_wash_tick,"rebank":g.moor_rebank_tick,"max_x":most_x,"astern_v":most_astern,"bank_tick":g.moor_bank_tick,"bank_speed":g.moor_bank_speed,"arrival_speed":g.moor_arrival_speed,"result":outcome}
	print("STILL_MOORING ", JSON.stringify(receipt))
	check(r.done=="HOME" and r.crew.aboard()==2 and not g._ranked_origin() and not g._eligible_for_best() and r.stars==0,
		"Stock crossing still brings both home without ranked medals")
	if recover:
		check(g.moor_wash_tick>0 and g.moor_bank_tick<0 and g.moor_rebank_tick>g.moor_wash_tick and outcome=="ASTERN RECOVERY CLEARED","Unbanked overrun, actual re-entry and settling, then controlled home")
		check(wash_shown and most_x<r.sea.finish+g.MOOR_OVERRUN_LIMIT and most_astern<-10.0 and wash_body==r.hull.get_instance_id(),"Actual astern recovery in the same native hull before the spillway limit")
	elif rush_dock:
		check(g.moor_bank_tick>0 and g.moor_arrival_speed>g.MOOR_ARRIVAL_SPEED and outcome=="DOCK TOO FAST","A cleared buoy hold does not excuse a fast dock")
	elif careful:
		check(g.moor_bank_tick>0 and g.moor_bank_speed<=g.MOOR_SPEED and g.moor_arrival_speed<=g.MOOR_ARRIVAL_SPEED and outcome=="MOORING CLEARED", "Careful actual approach banked the berth")
		if visual: check(progress_shown,"Saw continuous hold during approach")
	else:
		check(g.moor_bank_tick<0 and g.moor_wash_failed and outcome=="SLOW ZONE MISSED","Continuing ahead past the spillway limit does not earn the berth")

func launch_from_dock() -> void:
	if "--pad-entry" not in OS.get_cmdline_user_args():
		tap(KEY_X)
		return
	for value: float in [0.3,1.0,0.9,0.0]:
		var event := InputEventJoypadMotion.new()
		event.device = 7
		event.axis = JOY_AXIS_TRIGGER_LEFT
		event.axis_value = value
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		if value==1.0 or value==0.9:
			check(g._pad_motion.z==0.0,"Launch trigger never becomes live reverse")
	check(g.still_mooring_run and g.pad_prompt,"Controller launched advertised unranked stunt")

func go() -> void:
	visual = not OS.get_environment("BREAKWATER_PROOF").is_empty()
	if "--isolated-still-mooring" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	var cfg := ConfigFile.new()
	cfg.set_value("solo_rides_v1","5_2_3",123.0)
	check(cfg.save(SLOT)==OK,"Seed isolated ranked record")
	var seed := FileAccess.get_file_as_bytes(SLOT)
	g=Game.instantiate()
	root.add_child(g)
	await physics_frame
	tap(KEY_X)
	check(g.menu and not g.still_mooring_run,"No mooring job from a different course")
	tap(KEY_6)
	check(g.route==5 and g.boat==0,"Select Still Reach")
	if visual: await capture("mooring-dock")
	launch_from_dock()
	check(g.still_mooring_run and g.boat==2 and g.run.tick==0 and not g.sandbox_run,"Mooring uses a fresh stock Rescue Runner")
	if not visual: await arm(true)
	if not visual: tap(KEY_ENTER)
	await arm(false,false,true)
	if visual:
		for i in 72: await physics_frame
		await capture("mooring-clear")
		tap(KEY_TAB)
	else:
		tap(KEY_ENTER)
		check(g.still_mooring_run and g.moor_dwell==0 and g.moor_bank_tick<0 and g.moor_wash_tick<0 and g.moor_rebank_tick<0,"Retry resets settlement")
		await arm(true,true)
		tap(KEY_ENTER)
		await arm(false)
		tap(KEY_TAB)
	check(g.menu and g.route==5 and g.boat==0 and not g.still_mooring_run,"Dock restored")
	check(FileAccess.get_file_as_bytes(SLOT)==seed,"Ranked save bytes unchanged")
	print("MOORING CHECKS ",checks," failures=",failures)
	quit(int(failures>0))
