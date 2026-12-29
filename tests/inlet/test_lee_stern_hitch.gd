extends SceneTree
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var down: Dictionary={}
var g: Node
var checks := 0
var failed := 0
var pending_frames := 0
var proof := ""
func _initialize() -> void: main.call_deferred()
func expect(ok: bool, name: String) -> void:
	checks+=1
	if not ok:
		failed+=1
		push_error(name)
func key(k: Key, pressed: bool) -> void:
	if down.get(k,false)==pressed: return
	down[k]=pressed
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func tap(k: Key) -> void:
	key(k,true)
	key(k,false)
func take(name: String) -> void:
	if proof.is_empty(): return
	pending_frames+=1
	RenderingServer.frame_post_draw.connect(func() -> void:
		var img:=root.get_texture().get_image()
		expect(img.get_size()==Vector2i(640,360) and img.save_png(proof.path_join(name+".png"))==OK,"Rendered "+name)
		pending_frames-=1
	,CONNECT_ONE_SHOT)
func drive(recover: bool) -> void:
	var c: Node=g.cargo_job
	var h:RigidBody2D=g.run.hull
	var original:=c.crate.get_rid() as RID
	var hull_id:=h.get_rid()
	var correcting:=false
	var dropped:=false
	var picked:=false
	var pickup_tick:=-1
	var pickup_speed:=0.0
	var haul:=0.0
	var photo_haul:=false
	var turned_back:=false
	key(KEY_SPACE,true)
	key(KEY_W,true)
	for i in 1600:
		await physics_frame
		if not g.run.done.is_empty(): break
		if not picked:
			if h.position.x-c.crate.position.x>32.0: correcting=true
			if recover and correcting:
				key(KEY_CTRL,true)
				var error:float=c.crate.position.x-c._hitch_point(-1).x
				var target:=clampf(c.crate.linear_velocity.x+error*2.25,-45.0,65.0)
				key(KEY_W,h.linear_velocity.x<target-4.0)
				key(KEY_S,h.linear_velocity.x>target+4.0)
				turned_back=turned_back or h.linear_velocity.x < -10.0
				if c.ready_to_pick and c.ready_hitch_side<0:
					expect(c.status_text()=="E SECURE STERN HITCH","Live aft hook requests the actual E action")
					pickup_speed=h.linear_velocity.x
					take("01-stern-hitch")
					tap(KEY_E)
					await physics_frame
					picked=c.picked
					pickup_tick=g.run.tick
					expect(picked and c.hitch_side == -1 and c.crate.get_rid()==original and is_instance_valid(c.link) and c.link.get_node_or_null(c.link.node_b)==c.crate,"Same native body attached at the stern")
					key(KEY_S,false)
					key(KEY_W,true)
			continue
		var cx:float=c.crate.position.x
		haul=maxf(haul,cx-c.secured_x)
		if not photo_haul and cx>=520.0:
			photo_haul=true
			expect(is_instance_valid(c.link) and cx+40.0<h.position.x,"The crate trails the hull while navigating the exposed group")
			take("02-stern-haul")
		if not dropped and cx>=c.berth_left-35.0:
			key(KEY_W,false)
			key(KEY_S,c.crate.linear_velocity.x>31.0)
			if c.unload_ready:
				expect(c.berth_receiver.overlaps_body(c.crate),"Marked berth really contains the same crate before release")
				take("03-stern-unload")
				tap(KEY_E)
				dropped=true
				key(KEY_S,false)
	for k: Key in [KEY_W,KEY_S,KEY_CTRL,KEY_SPACE]: key(k,false)
	if recover:
		expect(turned_back and pickup_speed < -10.0 and picked and dropped and haul>450.0 and (not g.run.done.is_empty()),"Turn back after the pass, hook under sternway, cross the swell and unload")
		expect(g.run.done=="CARGO DELIVERED" and c.settle_ticks==c.SETTLE and c._receiver_has_cargo(c.crate) and c.berth_latch.get_node_or_null(c.berth_latch.node_b)==c.crate,"Berth holds the same native crate for all settle ticks")
		take("04-delivered")
	else:
		expect(correcting and not c.picked and g.run.done=="CRATE NOT RECOVERED","Charging past without steering back cannot deliver")
		take("05-rushed-miss")
	expect(not g._ranked_origin() and h.get_rid()==hull_id and c.crate.get_rid()==original and g.run.crew.aboard()==2,"Original hull and crate, two crew, unranked")
	print("LEE STERN ",JSON.stringify({"recovered":recover,"pickup_tick":pickup_tick,"pickup_vx":pickup_speed,"tow_distance":haul,"finish":g.run.tick,"outcome":g.run.done,"settled":c.settle_ticks,"crew":g.run.crew.aboard()}))
	if not proof.is_empty():
		for i in 10: await physics_frame
func main() -> void:
	proof=OS.get_environment("BREAKWATER_PROOF")
	if not "--isolated-cargo-profile" in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	var cfg:=ConfigFile.new()
	cfg.set_value("solo_rides_v1","5_2_3",121.0)
	expect(cfg.save(SLOT)==OK,"Seed isolated ranked control")
	var record:=FileAccess.get_file_as_bytes(SLOT)
	g=Game.instantiate()
	root.add_child(g)
	await physics_frame
	tap(KEY_F12)
	await drive(true)
	tap(KEY_R)
	await physics_frame
	await drive(false)
	tap(KEY_ESCAPE)
	expect(g.menu and Vector2i(g.route,g.boat)==Vector2i.ZERO and FileAccess.get_file_as_bytes(SLOT)==record,"Ranked save and return dock unchanged")
	expect(pending_frames==0,"All requested frames returned")
	print("LEE STERN CHECKS ",checks-failed,"/",checks)
	quit(int(failed>0))
