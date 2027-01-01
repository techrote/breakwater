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
func drive(g: Node, lift: float, plunge: float, trim_x: float) -> Dictionary:
	tap(KEY_F9)
	var r: Node=g.run
	var b: Node=r.hull
	var s: Node=g.sluice
	var air := 0.0
	var splash_x := -1.0
	var jet := []
	var just_pressed := false
	var ship_id: RID=b.get_rid()
	var capture := OS.get_environment("BREAKWATER_PROOF")
	var seen := {}
	var contact := []
	key(KEY_SPACE,true)
	for f in 3200:
		if not r.done.is_empty(): break
		var x: float=b.position.x
		var submerged_approach: bool=x>trim_x and x<1390.0
		var fired: int=b.stern_boost_count
		var launch := lift>0.0 and fired==0 and x>=lift
		var dive: bool = plunge>0.0 and fired==(1 if lift>0.0 else 0) and x>=plunge and b.stern_boost_ready
		var fire: bool=(launch or dive) and not just_pressed
		key(KEY_G,dive and fire)
		key(KEY_SHIFT,fire)
		just_pressed=fire
		var u: float=(-0.10-b.rotation)*3.0-b.angular_velocity*.45
		key(KEY_W,true)
		key(KEY_CTRL,not submerged_approach)
		key(KEY_A,not submerged_approach and u<-.09)
		key(KEY_D,submerged_approach or u>.09)
		await physics_frame
		if b.stern_boost_count>fired:
			jet.append([r.tick,roundi(b.position.x),b.stern_boost_diving, snappedf(b.rotation,.01),snappedf(b.wet,.01)])
		if b.stern_boost_count==1 and lift>0.0:
			if not b.stern_supported and b.wet<.12: air=maxf(air,b.air_time)
			if air>.06 and splash_x<0.0 and b.wet>=.12: splash_x=b.position.x
		for phase in ["launch_tick","air_tick","reentry_tick","plunge_tick","jet_line_banked"]:
			if not seen.has(phase) and (bool(s.get(phase)) if phase=="jet_line_banked" else int(s.get(phase))>=0):
				seen[phase]=r.tick
				if not capture.is_empty() and lift==320.0 and phase!="launch_tick":
					await process_frame
					await RenderingServer.frame_post_draw
					if root.get_texture().get_image().save_png(capture.path_join(phase+".png"))!=OK: push_error("Could not write phase capture"); quit(3)
		if not capture.is_empty() and lift==320.0 and s.wet_cross_ticks>=16 and not seen.has("gate_image"):
			await process_frame
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(capture.path_join("gate-crossing.png"))!=OK: push_error("Could not write gate capture"); quit(3)
			seen["gate_image"]=r.tick
		if x>950.0 and x<1390.0 and r.tick%60==0: contact.append([roundi(b.position.x),roundi(s.clearance),roundi(b.position.y)])
		if s.door_hits>0 and r.tick>1200: break
	for k: Key in [KEY_W,KEY_A,KEY_D,KEY_SPACE,KEY_SHIFT,KEY_G,KEY_CTRL]: key(k,false)
	var row: Dictionary={"lift":lift,"plunge":plunge,"trim":trim_x,"time":r.tick,"outcome":r.done,"path":s.through,"jet":jet,"air":air,
		"splash_x":roundi(splash_x),"door":s.door_hits,"bed":s.bed_hits,"wet":s.wet_cross_ticks,"deep":s.least_cross_depth,"crew":r.crew.aboard(),"return":s.recovered,"samples":contact,"phases":seen,"banked":s.jet_line_banked,"same_hull":ship_id==b.get_rid(),"ranked":g._ranked_origin()}
	print("SLUICE JET PROBE ",JSON.stringify(row))
	tap(KEY_ESCAPE)
	await physics_frame
	return row
func go() -> void:
	if "--isolated-bow-sluice" not in OS.get_cmdline_user_args() or FileAccess.file_exists("user://inlet-times.cfg"): quit(2); return
	var g:=Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await physics_frame
	var errors := 0
	for p in [[320.0,555.0,520.0],[400.0,660.0,520.0],[-1.0,-1.0,560.0]]:
		var o := await drive(g,p[0],p[1],p[2])
		var jet_line: bool = p[0]>0
		if not (o.outcome=="HOME" and o.path=="SUBMERGED" and o.crew==2 and o.door==0 and o.bed==0 and o.return and o.deep>=12.0 and o.same_hull and not o.ranked and o.banked==jet_line): errors+=1
		if jet_line and not (o.air>=.08 and o.jet.size()==2 and not o.jet[0][2] and o.jet[1][2] and int(o.phases.get("jet_line_banked",-1))>int(o.phases.get("plunge_tick",-1))): errors+=1
	if FileAccess.file_exists("user://inlet-times.cfg"): errors+=1
	print("BLACK SLUICE JET CONTRACT ",errors," failures")
	g.queue_free()
	await process_frame
	quit(int(errors>0))
