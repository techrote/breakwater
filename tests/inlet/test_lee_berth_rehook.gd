extends SceneTree
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var checks := 0
var failures := 0
var visual := false
var g: Node
var queued_frames := 0
func _initialize() -> void: main.call_deferred()
func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)

func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(k: Key) -> void:
	key(k,true)
	key(k,false)

func capture(label: String) -> void:
	if not visual: return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.save_png(OS.get_environment("BREAKWATER_PROOF").path_join(label+".png"))==OK,"Saved real renderer "+label)

func queue_capture(label: String) -> void:
	if not visual: return
	queued_frames += 1
	RenderingServer.frame_post_draw.connect(func() -> void:
		var image := root.get_texture().get_image()
		check(image.save_png(OS.get_environment("BREAKWATER_PROOF").path_join(label+".png"))==OK,
			"Saved real renderer "+label)
		queued_frames -= 1
	, CONNECT_ONE_SHOT)


func arm(kind: String) -> void:
	var c: Node=g.cargo_job
	var hull: Node=g.run.hull
	var id: RID=c.crate.get_rid()
	var dropped := false
	var release := -1
	var rehook := -1
	var corrected := false
	var return_speed := 0.0
	var first_haul := -1.0
	var release_speed := -1.0
	var recovered_pos := 0.0
	var was_live := false
	key(KEY_SPACE,true)
	key(KEY_CTRL,true)
	key(KEY_W,true)
	for i in 1800:
		await physics_frame
		if not g.run.done.is_empty(): break
		var cx: float=c.crate.position.x
		if not c.picked and c.ready_to_pick:
			tap(KEY_E)
		elif c.picked and not dropped:
			if kind=="clean" and cx>=c.berth_left-35.0:
				key(KEY_W,false)
				key(KEY_S,c.crate.linear_velocity.x>31.0)
				if c.unload_ready:
					tap(KEY_E)
					dropped=true
					key(KEY_S,false)
			elif kind!="clean" and cx>=809.0:
				release_speed=c.crate.linear_velocity.length()
				first_haul=c.secured_x
				tap(KEY_E)
				dropped=true
				release=g.run.tick
		if dropped and kind=="save" and rehook<0 and c.loose:
			was_live=was_live or c.berth_release_tick>=0
			var error: float=c.crate.position.x-c._tow_point().x
			var desired := clampf(c.crate.linear_velocity.x+error*2.0,-34.0,48.0)
			key(KEY_W,hull.linear_velocity.x<desired-3.0)
			key(KEY_S,hull.linear_velocity.x>desired+3.0)
			if c.berth_rehook_ready:
				recovered_pos=c.crate.position.x
				check(c.status_text()=="E REHOOK THE BERTH CRATE","Cue reflects still-loose crate within the native pickup envelope")
				queue_capture("lee-berth-rehook")
				tap(KEY_E)
				await physics_frame
				if c.berth_rehooks==1:
					rehook=g.run.tick
					check(c.secured_x==first_haul and c.link.get_node_or_null(c.link.node_b)==c.crate,"Real same-body pin and original haul distance survived the recapture")
		if rehook>=0 and not corrected:
			return_speed=minf(return_speed,hull.linear_velocity.x)
			var target: float = (c.berth_left+c.berth_right)*.5
			var follow := clampf((target-cx)*1.8,-40.0,40.0)
			key(KEY_W,c.crate.linear_velocity.x<follow-4.0)
			key(KEY_S,c.crate.linear_velocity.x>follow+4.0)
			if c.unload_ready and absf(cx-target)<43.0:
				key(KEY_W,false)
				key(KEY_S,false)
				tap(KEY_E)
				corrected=true
	if kind=="clean":
		check(g.run.done=="CARGO DELIVERED" and c.berth_rehooks==0,"Unchanged clean delivery uses no berth recovery")
	elif kind=="save":
		check(was_live and release_speed>c.UNLOAD_SPEED and rehook>release and corrected and return_speed<-10.0 and c.berth_rehooks==1 and g.run.done=="CARGO DELIVERED","Rushed native release, bounded recapture, second unload and actual berth custody")
	else:
		check(release_speed>c.UNLOAD_SPEED and c.berth_rehooks==0 and g.run.done in ["CARGO LOST","BERTH MISSED"],"Ignoring the same drifting crate cannot deliver")
	check(c.crate.get_rid()==id and g.run.crew.aboard()==2 and not g._ranked_origin(),"Same native crate, both crew, no ranked origin")
	if g.run.done=="CARGO DELIVERED":
		check(c.settle_ticks==c.SETTLE and c._receiver_has_cargo(c.crate) and c.berth_latch.get_node_or_null(c.berth_latch.node_b)==c.crate,"Final delivery still requires actual 18-tick receiver custody")
	print("LEE BERTH ",JSON.stringify({"arm":kind,"release":release,"release_speed":release_speed,"rehook":rehook,"rehook_x":recovered_pos,"finish":g.run.tick,"outcome":g.run.done,"crew":g.run.crew.aboard(),"reverse":return_speed,"same":c.crate.get_rid()==id,"settled":c.settle_ticks}))
	for k in [KEY_W,KEY_S,KEY_CTRL,KEY_SPACE]: key(k,false)
	if visual:
		for i in 72: await physics_frame
		await capture("lee-"+kind+"-result")

func main() -> void:
	visual = not OS.get_environment("BREAKWATER_PROOF").is_empty()
	if "--isolated-cargo-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	var cfg := ConfigFile.new()
	cfg.set_value("solo_rides_v1","5_2_3",121.0)
	check(cfg.save(SLOT)==OK,"Seed isolated ranked record")
	var record:=FileAccess.get_file_as_bytes(SLOT)
	g=Game.instantiate()
	root.add_child(g)
	await physics_frame
	tap(KEY_F12)
	for arm_name: String in ["clean","save","ignore"]:
		await arm(arm_name)
		tap(KEY_R)
	tap(KEY_ESCAPE)
	check(g.menu and Vector2i(g.route,g.boat)==Vector2i.ZERO and FileAccess.get_file_as_bytes(SLOT)==record,"Dock restoration and byte-identical ranked save")
	print("LEE BERTH CHECKS ",checks-failures,"/",checks)
	quit(int(failures>0))
