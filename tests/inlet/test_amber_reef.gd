extends SceneTree
const Game := preload("res://breakwater.tscn")
const Sea := preload("res://scripts/inlet/swell.gd")
const SLOT := "user://inlet-times.cfg"
var held := {}
var g: Node
var checks := 0
var fails := 0
var visual := false

func _initialize() -> void: main.call_deferred()

func expect(ok: bool, why: String) -> void:
	checks+=1
	if not ok:
		fails+=1
		push_error(why)

func key(k: Key, down: bool) -> void:
	if held.get(k,false)==down: return
	held[k]=down
	var e := InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(k: Key) -> void:
	key(k,true); key(k,false)

func capture(label: String) -> void:
	if not visual: return
	RenderingServer.frame_post_draw.connect(func() -> void:
		var img := root.get_texture().get_image()
		expect(img.get_size()==Vector2i(640,360) and img.save_png(OS.get_environment("BREAKWATER_PROOF").path_join(label+".png"))==OK,
			"Native 640x360 frame "+label)
	,CONNECT_ONE_SHOT)

func arm(name: String, settle: int) -> Dictionary:
	if not g.menu: tap(KEY_ESCAPE)
	tap(KEY_ENTER)
	var r: Node = g.run
	var b: RigidBody2D = r.hull
	var hull_id := b.get_rid()
	var crew_id: int = r.crew.get_instance_id()
	expect(g.route==Sea.MOORING_ROUTE and g.boat==0 and g._ranked_origin() and r.tick==0 and r.crew.aboard()==2,
		"Ordinary ranked dock and unchanged two-crew stock hull")
	expect(not g._record_key().ends_with("v1") and g._record_key().ends_with("_amber_reef_v2"),"Retuned course gets a distinct PB/split record key")
	expect(r.hazards==null,"No enemy or synthetic attack can cause the reef result")
	for x in settle: await physics_frame
	var entry := -1
	var exit := -1
	var crest := -INF
	var face := 0.0
	var rough_slam := 0.0
	var first_loss_x := -1.0
	var shown_warn := false
	var shown_lee := false
	var shown_crest := false
	var prefix := HashingContext.new()
	prefix.start(HashingContext.HASH_SHA256)
	for i in 2500:
		var x := b.position.x
		var in_reef := x>=1260 and x<Sea.REEF_LEE
		if entry<0:
			prefix.update(var_to_bytes([r.tick,b.position,b.linear_velocity,b.rotation,b.angular_velocity,r.crew.aboard()]))
			if in_reef: entry=r.tick
		if not shown_warn and x>=1280:
			var msg: String=g.mooring_reef_hint()
			expect(msg.begins_with("AMBER REEF"),"Reef warning visible before the rough water")
			shown_warn=true
			capture(name+"-01-warning")
		if x>=1410 and x<Sea.REEF_LEE:
			var y: float=r.sea.height(x)
			crest=maxf(crest,Sea.LEVEL-y)
			face=maxf(face,absf(r.sea.height(x+14.0)-r.sea.height(x-14.0)))
			rough_slam=maxf(rough_slam,float(b.get("impact")))
			if not shown_crest and x>=1570:
				shown_crest=true
				capture(name+"-02-reef")
		if not shown_lee and x>=Sea.REEF_LEE:
			expect(g.mooring_reef_hint()=="LEE WATER / REGAIN SPEED","Recovery cue comes after the actual reef")
			exit=r.tick
			shown_lee=true
			capture(name+"-03-lee")
		key(KEY_W,true)
		key(KEY_SPACE,name!="unbraced" or not in_reef)
		key(KEY_CTRL,(name=="precision" and in_reef) or (name=="committed" and x>=1260.0 and x<1670.0))
		await physics_frame
		if first_loss_x<0 and r.first_loss_tick>=0: first_loss_x=b.position.x
		if r.done!="": break
	for k in [KEY_W,KEY_SPACE,KEY_CTRL]: key(k,false)
	var row := {"arm":name,"settle":settle,"same_hull":r.hull.get_rid()==hull_id,"same_crew":r.crew.get_instance_id()==crew_id,
		"ticks":r.tick,"done":r.done,"held":r.crew.aboard(),"eligible":g._eligible_for_best(),"loss":r.loss_cause,
		"loss_tick":r.first_loss_tick,"loss_x":first_loss_x,"boosts":b.get("stern_boost_count"),"throws":g.salvage.throw_count,
		"entry":entry,"exit":exit,"crest":crest,"face":face,"reef_slam":rough_slam,"prefix":prefix.finish().hex_encode()}
	print("AMBER REEF RAW ",JSON.stringify(row))
	expect(entry>0 and exit>entry and crest>14 and face>14,"Ran in and out of genuinely rough native surface")
	expect(row.same_hull and row.same_crew and row.boosts==0 and row.throws==0,"No body replacement, boost, or attack")
	if visual:
		for frame in 92:
			if g._finish_wait<=0.0: break
			await physics_frame
		expect(g._finish_wait<=0.0 and not r.done.is_empty(),"Normal result reveal finished")
		capture(name+"-04-result")
		await process_frame
		await RenderingServer.frame_post_draw
	return row

func main() -> void:
	visual=not OS.get_environment("BREAKWATER_PROOF").is_empty()
	if "--isolated-reef-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2);return
	var cfg:=ConfigFile.new()
	cfg.set_value("solo_rides_v1","11_0_3",2.0)
	cfg.set_value("solo_splits_v1","11_0_3",[111,222,333])
	cfg.set_value("solo_rides_v1","0_0_3",13.0)
	expect(cfg.save(SLOT)==OK,"Seeded old, non-comparable record and untouched course record only in test profile")
	g=Game.instantiate()
	root.add_child(g)
	await physics_frame
	tap(KEY_E)
	tap(KEY_6)
	expect(g.menu and g.route==Sea.MOORING_ROUTE and g.best()==0.0,"Ordinary course tile selects Lost Mooring and old PB is not copied into new layout")
	if visual:
		capture("00-dock")
		await process_frame
		await RenderingServer.frame_post_draw
	var safe: Dictionary=await arm("precision",0)
	var fast: Dictionary=await arm("committed",0)
	var risk: Dictionary=await arm("rush",0)
	for row: Dictionary in [safe, fast]:
		expect(row.held==2 and row.eligible and row.done=="HOME","Two real full course clears with crew and rank")
	expect(safe.prefix==fast.prefix and fast.prefix==risk.prefix,"Same native sampled approach before the input choice")
	expect(fast.exit-fast.entry+12<safe.exit-safe.entry,"Commitment gives material time gain in the reef")
	expect(risk.held<2 and not risk.eligible and risk.loss in ["HARD LANDING","LONG AIRTIME"] and risk.loss_x>=1390.0 and risk.loss_x<=1850.0,
		"Rushing while braced still incurs an actual crew loss on the reef and cannot set a PB")
	if not visual:
		var repeat:Dictionary=await arm("precision",38)
		expect(repeat.done=="HOME" and repeat.held==2 and repeat.eligible,"Second settled normal safe departure also finishes")
	expect(cfg.load(SLOT)==OK and cfg.get_value("solo_rides_v1","11_0_3",0.0)==2.0
		and cfg.get_value("solo_splits_v1","11_0_3",[])==[111,222,333]
		and cfg.get_value("solo_rides_v1","0_0_3",0.0)==13.0
		and cfg.get_value("solo_rides_v1","11_0_3_amber_reef_v2",0.0)>0.0,"Old PB/splits retained and a distinct new course PB recorded")
	g.queue_free()
	await process_frame
	print("AMBER REEF CHECKS ",checks-fails,"/",checks)
	quit(int(fails>0))
