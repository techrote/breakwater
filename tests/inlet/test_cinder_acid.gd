extends SceneTree
const Game := preload("res://breakwater.tscn")
const Haz := preload("res://scripts/inlet/hazards.gd")
const SLOT := "user://inlet-times.cfg"
var down := {}
var g: Node
var checks := 0
var failed := 0
var visual := false

func _initialize() -> void: main.call_deferred()
func expect(v: bool, m: String) -> void:
	checks+=1
	if not v:
		failed+=1
		push_error(m)
func key(k: Key,v: bool) -> void:
	if down.get(k,false)==v: return
	down[k]=v
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=v
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func tap(k: Key) -> void:
	key(k,true); key(k,false)
func capture(label: String) -> void:
	if not visual: return
	RenderingServer.frame_post_draw.connect(func() -> void:
		var img:=root.get_texture().get_image()
		expect(img.get_size()==Vector2i(640,360) and img.save_png(OS.get_environment("BREAKWATER_PROOF").path_join(label+".png"))==OK,
			"Native 640x360 frame "+label)
	,CONNECT_ONE_SHOT)

func arm(a: String) -> Dictionary:
	var r: Node=g.run
	var b: RigidBody2D=r.hull
	var h: Node=r.hazards
	var hull_rid:=b.get_rid()
	var gull_rid:=RID()
	var drop_rid:=RID()
	var prefix:=HashingContext.new()
	prefix.start(HashingContext.HASH_SHA256)
	var approach := HashingContext.new()
	approach.start(HashingContext.HASH_SHA256)
	expect(g.route==Haz.CINDER_FERRY and g.boat==0 and g._ranked_origin() and r.tick==0 and r.crew.aboard()==2 and h.last_acid_contact.is_empty(),
		"Ordinary Cinder Ferry start, stock hull, live opponent only, clean retry")
	expect(h.acid_drops_released==0 and not g.cinder_clean_pass(),"Retry has neither release credit nor a stunt result")
	var windup:=-1
	var release:=-1
	var hit_tick:=-1
	var actual_contact:=false
	var drop_sample:=[]
	var notice:=""
	var warning:=""
	var last_drop:=Vector2.ZERO
	var at_drop_held:=-1
	var dropped:=false
	for i in 1900:
		if r.done!="": break
		if h._bodies.has(0) and not gull_rid.is_valid():
			var gull:RigidBody2D=h._bodies[0].body
			gull_rid=gull.get_rid()
			expect(gull.get("kind")==Haz.GULL and gull.contact_monitor,"The first and only rival is a real native monitor-enabled gull")
		if windup<0 and h.event_phase==Haz.WINDUP:
			windup=r.tick
			warning=h.cinder_acid_notice()
			capture(a+"-01-gull-windup")
		if windup<0 or windup==r.tick:
			approach.update(var_to_bytes([r.tick,b.position,b.linear_velocity,b.rotation,b.angular_velocity,r.crew.aboard(),windup]))
		if not dropped:
			prefix.update(var_to_bytes([r.tick,b.position,b.linear_velocity,b.rotation,b.angular_velocity,r.crew.aboard(),windup]))
		if h._drops.size()>0:
			var drop:RigidBody2D=h._drops[0]
			last_drop=drop.position
			if not dropped:
				at_drop_held=r.crew.aboard()
				dropped=true
				release=r.tick
				drop_rid=drop.get_rid()
				drop_sample=[b.position.x,b.position.y,drop.position.x,drop.position.y]
				expect(drop.collision_layer==32 and drop.contact_monitor and drop.get("source")==0,
					"Winding gull releases one real native drop collider")
				expect(h.cinder_acid_notice()=="ACID DROP / KEEP BRACED","Live cue exists only while the released body exists")
				capture(a+"-02-native-drop")
		if hit_tick<0 and not h.last_acid_contact.is_empty():
			var hit: Dictionary=h.last_acid_contact
			hit_tick=int(hit.tick)
			actual_contact=hit.rid==drop_rid and hit.source==0
			notice=h.cinder_acid_notice()
			expect(actual_contact and int(hit.before)==2,"Native collision belongs to the observed drop and first contact precedes any passenger loss")
			capture(a+"-03-native-contact")
		var since: int = r.tick-windup if windup>=0 else -1
		var brake:=a!="evade" and since>=0 and since<65
		key(KEY_CTRL,windup<0)
		key(KEY_W,not brake)
		key(KEY_S,brake)
		key(KEY_SPACE,a!="exposed" or not dropped or hit_tick>=0)
		await physics_frame
	for k in [KEY_W,KEY_CTRL,KEY_S,KEY_SPACE]: key(k,false)
	var row:Dictionary={"arm":a,"end":r.done,"crew":r.crew.aboard(),"eligible":g._eligible_for_best(),"loss":r.loss_cause,
		"first_loss":r.first_loss_tick,"gull":str(gull_rid),"drop":str(drop_rid),"hull":str(hull_rid),"fired":h.fired.size(),
		"windup":windup,"release":release,"actual_contact":actual_contact,"hit_tick":hit_tick,"notice":notice,"drop_sample":drop_sample,
		"last_drop":str(last_drop),"at_drop_held":at_drop_held,"prefix":prefix.finish().hex_encode(),"approach":approach.finish().hex_encode(),"booster":b.get("stern_boost_count"),
		"throws":g.salvage.throw_count,"ticks":r.tick,"released":h.acid_drops_released,"clean_pass":g.cinder_clean_pass()}
	expect(row.end=="HOME" and row.fired==1 and windup>0 and release>windup and at_drop_held==2 and warning=="GULL DIVING / KEEP MOVING" and row.booster==0 and row.throws==0,
		"Full normal crossing, one animated rival, real warning and drop, no untracked attack or boost")
	expect(row.released==1,"Exactly one real acid release")
	expect(row.clean_pass==(a=="evade"),"Only a homeward no-contact crossing qualifies for Clean Pass")
	print("CINDER ACID RAW ",JSON.stringify(row))
	if visual:
		for frame in 95:
			if g._finish_wait<=0.0: break
			await physics_frame
		expect(g._finish_wait<=0.0 and not r.done.is_empty(),"Real result card finish")
		capture(a+"-04-result")
		await process_frame
		await RenderingServer.frame_post_draw
	return row

func main() -> void:
	visual=not OS.get_environment("BREAKWATER_PROOF").is_empty()
	if "--isolated-acid-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2);return
	var cfg:=ConfigFile.new()
	cfg.set_value("solo_rides_v1","7_0_3",2.0)
	cfg.set_value("solo_splits_v1","7_0_3",[100,200,300])
	cfg.set_value("solo_rides_v1","6_0_3",15.0)
	expect(cfg.save(SLOT)==OK,"Seed disposable legacy records")
	g=Game.instantiate()
	root.add_child(g)
	await physics_frame
	tap(KEY_E);tap(KEY_2)
	expect(g.route==Haz.CINDER_FERRY and g.menu and g.best()==0.0 and g._record_key()=="7_0_3_acid_pass_v2",
		"Real route selection, old PB never judged against revised ACID pass")
	if visual:
		capture("00-dock")
		await process_frame
		await RenderingServer.frame_post_draw
	tap(KEY_ENTER)
	var evade:Dictionary=await arm("evade")
	tap(KEY_R)
	var guard:Dictionary=await arm("braced")
	tap(KEY_R)
	var risk:Dictionary=await arm("exposed")
	expect(evade.hit_tick<0 and not evade.actual_contact and evade.crew==2 and evade.eligible,
		"Keeping momentum evades a genuinely released payload")
	expect(guard.actual_contact and guard.crew==2 and guard.eligible and guard.notice=="ACID HIT / BRACE HELD",
		"Accepting direct drop contact while braced protects both passengers")
	expect(risk.actual_contact and risk.loss=="ACID DROP" and risk.first_loss==risk.hit_tick and risk.crew==1 and not risk.eligible
		and risk.notice=="ACID HIT / CREW LOST","Same approaching maneuver unbraced at impact loses exactly one crew and cannot set a PB")
	expect(evade.approach==guard.approach and guard.approach==risk.approach,"Same native approach through the real windup before choosing throttle or brake")
	expect(guard.prefix==risk.prefix and guard.release==risk.release and guard.drop_sample==risk.drop_sample
		and guard.gull!=risk.gull and guard.drop!=risk.drop and guard.hull!=risk.hull,"Identical sampled prefix and release geometry; Retry creates new native world, not stale IDs")
	expect(cfg.load(SLOT)==OK and cfg.get_value("solo_rides_v1","7_0_3",0.0)==2.0
		and cfg.get_value("solo_splits_v1","7_0_3",[])==[100,200,300]
		and cfg.get_value("solo_rides_v1","6_0_3",0.0)==15.0
		and cfg.get_value("solo_rides_v1","7_0_3_acid_pass_v2",0.0)>0.0,"Old Cinder and neighbor records unchanged, new PB in separate course-revision slot")
	g.queue_free()
	await process_frame
	print("CINDER ACID CHECKS ",checks-failed,"/",checks)
	quit(int(failed>0))
