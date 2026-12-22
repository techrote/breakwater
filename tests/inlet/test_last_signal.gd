extends SceneTree
## Last Signal ordinary campaign. No pose writes or direct gameplay method calls.
const Game := preload("res://breakwater.tscn")
const H := preload("res://scripts/inlet/hazards.gd")
const SLOT := "user://inlet-times.cfg"
const MARK := 4
var down := {}
var failures := 0
var checks := 0

func _initialize() -> void: exercise.call_deferred()

func key(code: Key, pressed: bool) -> void:
	if down.get(code,false)==pressed: return
	down[code]=pressed
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	key(code,true)
	key(code,false)

func expect(ok: bool, message: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(message)

func arm(boat: int, stern_time: int, settle: int, full: bool) -> Dictionary:
	var game:=Game.instantiate()
	root.add_child(game)
	game.sound.set_muted(true)
	await physics_frame
	tap(KEY_E)
	tap(KEY_E)
	tap(KEY_6)
	for i in boat: tap(KEY_TAB)
	tap(KEY_ENTER)
	var r: Node=game.run
	var b: Node=r.hull
	var h: Node=r.hazards
	var stock: bool=game._ranked_origin() and not game.menu and game.boat==boat and game.route==17 and r.tick==0 and r.crew.aboard()==2
	var hull_id: int=b.get_instance_id()
	var crew_id: int=r.crew.get_instance_id()
	var identity:=true
	for i in settle: await physics_frame
	var prefix:=HashingContext.new()
	prefix.start(HashingContext.HASH_SHA256)
	var warning_tick:=-1
	var warning_x:=-1.0
	var warning_y:=-1.0
	var warning_speed:=0.0
	var warning_crew:=-1
	var warning_captures:=-1
	var locked_ticks:=0
	var lock_first:=-1
	var lock_last:=-1
	var final_gone:=-1
	var held:=2
	var last_crew_drop:= -1
	var stern_used:=0
	var min_vx:=INF
	var max_x_after_warning:=-INF
	var reverse_cells:=0.0
	var mark_anchor:=-1.0
	var min_reverse_x:=INF
	var activated:=false
	var no_contact_hold:=0
	for i in 5200:
		if r.done!="": break
		identity=identity and r.hull.get_instance_id()==hull_id and r.crew.get_instance_id()==crew_id
		var final: Dictionary=h._bodies.get(MARK,{})
		var phase: int=int(final.body.phase) if not final.is_empty() else -1
		if warning_tick<0:
			prefix.update(var_to_bytes([r.tick,b.position,b.linear_velocity,b.rotation,b.angular_velocity,b.wet,b.impact,
				r.crew.aboard(),h.fired,h.contacts,h.captures,phase]))
			if phase==H.WINDUP:
				warning_tick=r.tick
				warning_x=b.position.x
				warning_y=b.position.y
				warning_speed=b.linear_velocity.x
				warning_crew=r.crew.aboard()
				warning_captures=h.captures
				mark_anchor=final.home.x
		if warning_tick>=0:
			max_x_after_warning=maxf(max_x_after_warning,b.position.x)
			reverse_cells=maxf(reverse_cells,max_x_after_warning-b.position.x)
			if not final.is_empty() and final.beam:
				locked_ticks+=1
				if lock_first<0: lock_first=r.tick
				lock_last=r.tick
			if final_gone<0 and (phase==H.RECOVER or phase<0): final_gone=r.tick
		var astern:=warning_tick>=0 and stern_used<stern_time
		if astern:
			stern_used+=1
			activated=true
			min_vx=minf(min_vx,b.linear_velocity.x)
			min_reverse_x=minf(min_reverse_x,b.position.x)
			no_contact_hold+=int(b.wet<0.08)
		key(KEY_W,not astern)
		key(KEY_S,astern)
		key(KEY_SPACE,true)
		key(KEY_CTRL,not full and not astern)
		var u: float=(-0.10-b.rotation)*3.0-b.angular_velocity*0.45
		key(KEY_A,not full and u<-.09);key(KEY_D,not full and u>.09)
		await physics_frame
		if r.crew.aboard()<held:
			last_crew_drop=r.tick
			held=r.crew.aboard()
	for k: Key in [KEY_W,KEY_S,KEY_SPACE,KEY_CTRL,KEY_A,KEY_D]: key(k,false)
	var record := {"boat":boat,"settle":settle,"full":full,"stock":stock,"same_cast":identity,"warning_tick":warning_tick,
		"warning_x":warning_x,"warning_y":warning_y,"warning_speed":warning_speed,"warning_crew":warning_crew,
		"warning_captures":warning_captures,"mark_anchor":mark_anchor,"prefix":prefix.finish().hex_encode(),
		"locks":locked_ticks,"final_capture_added":h.captures-warning_captures if warning_tick>=0 else -1,
		"lock_first":lock_first,"lock_last":lock_last,"recovered_tick":final_gone,"s_ticks":stern_used,
		"min_vx":min_vx if activated else 0.0,"min_reverse_x":min_reverse_x if activated else 0.0,
		"reverse_cells":reverse_cells,"dry_s_ticks":no_contact_hold,"crew":r.crew.aboard(),"x":b.position.x,
		"ticks":r.tick,"done":r.done,"eligible":game._eligible_for_best(),"first_loss":r.first_loss_tick,
		"last_crew_drop":last_crew_drop,"loss":r.loss_cause,"max_slam":r.worst,"throws":game.salvage.throw_count,
		"boosts":b.stern_boost_count,"fired":h.fired.size(),"contacts":h.contacts}
	print("SIGNAL RAW ",JSON.stringify(record))
	game.queue_free()
	await process_frame
	await physics_frame
	return record

func exercise() -> void:
	if "--isolated-last-signal-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		push_error("Last Signal requires an explicit fresh profile")
		quit(2);return
	var full := "--full" in OS.get_cmdline_user_args()
	var settle := 30 if "--settled" in OS.get_cmdline_user_args() else 0
	var s_time := 73
	var boat_filter := -1
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--stern="): s_time=clampi(arg.get_slice("=",1).to_int(),1,150)
		if arg.begins_with("--boat="): boat_filter=arg.get_slice("=",1).to_int()
	if boat_filter not in [-1,0,2]:
		push_error("Choose stock hull ID 0 or 2")
		quit(2);return
	for boat: int in [0,2]:
		if boat_filter>=0 and boat!=boat_filter: continue
		var held: Dictionary=await arm(boat,0,settle,full)
		var astern: Dictionary=await arm(boat,s_time,settle,full)
		for row: Dictionary in [held,astern]:
			expect(row.stock and row.same_cast and row.throws==0 and row.boosts==0,"Stock origin and identity, no boost/throws")
			expect(row.warning_tick>=0 and row.fired==5,"Final stock carrier reaches native warning")
		expect(held.prefix==astern.prefix and held.warning_tick==astern.warning_tick,"Byte-identical sampled approach to warning")
		expect(held.s_ticks==0 and astern.s_ticks==s_time,"Matched keyboard diverges only at ordinary sternway input")
	print("LAST SIGNAL CHECKS ",checks," failures ",failures)
	quit(int(failures>0))
