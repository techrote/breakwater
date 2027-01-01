extends SceneTree
const Game := preload("res://breakwater.tscn")
var held := {}
func _initialize() -> void: go.call_deferred()
func key(code: Key, value: bool) -> void:
	if held.get(code,false)==value: return
	held[code]=value
	var e:=InputEventKey.new()
	e.keycode=code; e.physical_keycode=code; e.pressed=value
	Input.parse_input_event(e); Input.flush_buffered_events()
func tap(code: Key) -> void: key(code,true); key(code,false)
func frame(name: String) -> void:
	var out := OS.get_environment("BREAKWATER_PROOF")
	if out.is_empty(): return
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(out.path_join(name+".png"))!=OK:
		push_error("Could not save recovery proof")
		quit(3)
func drive(g: Node, abort: bool, lift: float, plunge: float, trim: float) -> Dictionary:
	tap(KEY_F9)
	var r: Node=g.run
	var b: Node=r.hull
	var s: Node=g.sluice
	var ship_id: RID=b.get_rid()
	var jets := []
	var just_pressed := false
	var branched := false
	var before_open_x := 0.0
	var approach_speed := 0.0
	var closest_edge := 5000.0
	var slow_image := false
	var pass_image := false
	var warning := ""
	var stop_start := -1
	key(KEY_SPACE,true)
	for f in 3600:
		if not r.done.is_empty(): break
		var x: float=b.position.x
		var fired: int=b.stern_boost_count
		var launch: bool=fired==0 and x>=lift
		var dive: bool=fired==1 and x>=plunge and b.stern_boost_ready
		var fire: bool=(launch or dive) and not just_pressed
		key(KEY_G,dive and fire)
		key(KEY_SHIFT,fire)
		just_pressed=fire
		if fired==2 and x>800.0 and not branched and abort:
			warning=s.instruction()
			approach_speed=b.linear_velocity.x
			tap(KEY_E)
			branched=true
		var after_dive: bool=x>trim and x<1390.0 and not branched
		var waiting: bool=branched and s.drop>=-142.0
		var target:=clampf((990.0-x)*.70,-65.0,50.0)
		var slow: bool=waiting and b.linear_velocity.x>target+3.0
		var u: float=(-0.10-b.rotation)*3.0-b.angular_velocity*.45
		key(KEY_W,not waiting or b.linear_velocity.x<target-7.0)
		key(KEY_S,slow)
		key(KEY_CTRL,not after_dive)
		key(KEY_A,not after_dive and u<-.09)
		key(KEY_D,after_dive or u>.09)
		if slow and stop_start<0: stop_start=r.tick
		await physics_frame
		if b.stern_boost_count>fired: jets.append([r.tick,roundi(b.position.x),b.stern_boost_diving])
		if waiting:
			before_open_x=maxf(before_open_x,b.position.x)
			closest_edge=minf(closest_edge,1244.0-s.vessel_envelope().end.x)
			if not slow_image and s.stand_off_ticks>=30 and lift==470.0:
				slow_image=true
				await frame("held-before-door")
		if not pass_image and s.surface_recovery() and lift==470.0:
			pass_image=true
			await frame("through-open-lock")
		if not abort and s.door_hits>0 and r.tick>1100: break
	for k: Key in [KEY_W,KEY_S,KEY_A,KEY_D,KEY_SPACE,KEY_SHIFT,KEY_G,KEY_CTRL]: key(k,false)
	var row: Dictionary={"abort":abort,"lift":lift,"time":r.tick,"outcome":r.done,"path":s.through,"jets":jets,"called":s.called_tick,
		"crew":r.crew.aboard(),"door":s.door_hits,"bed":s.bed_hits,"wet":s.wet_cross_ticks,"deep":s.least_cross_depth,"same_hull":ship_id==b.get_rid(),
		"warning":warning,"approach_speed":approach_speed,"braked_from":stop_start,"hold_ticks":s.stand_off_ticks,"hold_max_x":before_open_x,"nearest_closed_door":closest_edge,
		"recovered":s.recovered,"surface_save":s.surface_recovery(),"clean_jet":s.jet_line_banked,"ranked":g._ranked_origin()}
	print("SLUICE ABORT ",JSON.stringify(row))
	tap(KEY_ESCAPE)
	await physics_frame
	return row
func go() -> void:
	if "--isolated-bow-sluice" not in OS.get_cmdline_user_args() or FileAccess.file_exists("user://inlet-times.cfg"): quit(2); return
	var g:=Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await physics_frame
	var errors:=0
	for p in [[false,470.0,740.0,560.0],[true,470.0,740.0,560.0],[true,525.0,790.0,590.0]]:
		var o:=await drive(g,p[0],p[1],p[2],p[3])
		if not (o.jets.size()==2 and not o.jets[0][2] and o.jets[1][2] and o.same_hull and not o.ranked): errors+=1
		if p[0]:
			if not (o.outcome=="HOME" and o.path=="SURFACE LOCK" and o.crew==2 and o.door==0 and o.bed==0 and not o.clean_jet and o.nearest_closed_door>12.0 and o.warning.contains("LOCK")): errors+=1
			# The later line clears the moving door, but never holds far enough back.
			if p[1]==470.0 and not (o.surface_save and o.hold_ticks>=18 and o.nearest_closed_door>60.0): errors+=1
			if p[1]==525.0 and (o.surface_save or o.hold_ticks!=0): errors+=1
		else:
			if not (not o.surface_save and not o.clean_jet and o.called<0 and o.path=="SHALLOW UNDERPASS"): errors+=1
	if FileAccess.file_exists("user://inlet-times.cfg"): errors+=1
	print("BLACK SLUICE ABORT CONTRACT ",errors," failures")
	g.queue_free()
	await process_frame
	quit(int(errors>0))
