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

func arm(kind: String) -> void:
	var r: Node = g.run
	var b: RigidBody2D = r.hull
	var h: Node = r.hazards
	var sample: Node = g.cinder_sample
	var ship_id := b.get_rid()
	var drop_id := RID()
	var windup := -1
	var drop_tick := -1
	var approach := false
	var back_v := 0.0
	var hatch := false
	var float_travel := 0.0
	for i in 2700:
		if not r.done.is_empty(): break
		if windup<0 and h.event_phase==Haz.WINDUP:
			windup=r.tick
			if kind=="recover": capture("cinder-gull")
		if drop_tick<0 and not h._drops.is_empty():
			drop_tick=r.tick
			drop_id=h._drops[0].get_rid()
			if kind=="recover": capture("cinder-native-drop")
		var reversing: bool = kind=="hit" and windup>=0 and r.tick-windup<65
		key(KEY_CTRL,windup<0)
		key(KEY_S,reversing)
		key(KEY_W,not reversing)
		key(KEY_SPACE,true)
		if not sample.splash.is_empty():
			float_travel=maxf(float_travel,absf(sample.float_x-float(sample.splash.x)))
		if kind=="recover" and not sample.splash.is_empty() and sample.pickup_tick<0:
			var offset: float = sample.float_x-b.position.x
			if not approach and absf(offset)<230.0:
				approach=true
				capture("cinder-sampler-approach")
			var desired := clampf(offset*1.3,-65.0,65.0)
			key(KEY_CTRL,true)
			key(KEY_S,b.linear_velocity.x>desired+4.0)
			key(KEY_W,b.linear_velocity.x<desired-4.0)
			back_v=minf(back_v,b.linear_velocity.x)
		if not hatch and sample.pickup_tick>=0:
			hatch=true
			capture("cinder-acid-aboard")
		await physics_frame
	for k: Key in [KEY_W,KEY_S,KEY_SPACE,KEY_CTRL]: key(k,false)
	var outcome: String = sample.result(r)
	expect(r.done=="HOME" and r.crew.aboard()==2 and not g._ranked_origin() and b.get_rid()==ship_id,"Both crew safely HOME on the stock same hull without ranked credit")
	if kind=="recover":
		expect(not sample.splash.is_empty() and sample.splash.rid==drop_id and sample.splash.tick>drop_tick and h.last_acid_contact.is_empty(),"Deposited actual native drop into seawater")
		expect(sample.pickup_tick>sample.splash.tick and sample.pickup_speed<=sample.PICKUP_SPEED and sample.boat_rid==ship_id and outcome=="SAMPLE DELIVERED","Native recipient recovers that sample and delivers both crew")
		expect(back_v<-10.0,"Real astern maneuver reacquires the sample, not a scripted teleport")
		expect(float_travel>8.0 and float_travel<=sample.TETHER_REACH,"Wave-driven receiver actually moves within its mooring radius")
	elif kind=="hit":
		expect(not h.last_acid_contact.is_empty() and h.last_acid_contact.rid==drop_id and sample.splash.is_empty() and outcome=="DROP HIT / NO SAMPLE","Bracing saves both riders but the actual hull hit cannot create a sample")
	else:
		expect(not sample.splash.is_empty() and sample.splash.rid==drop_id and sample.pickup_tick<0 and outcome=="SAMPLE MISSED","Same real splash, but rushing on fails pickup")
	print("CINDER SAMPLE ",JSON.stringify({"kind":kind,"windup":windup,"drop":drop_tick,"splash":sample.splash.get("tick",-1),
		"x":sample.splash.get("x",0.0),"float_travel":float_travel,"pickup":sample.pickup_tick,"speed":sample.pickup_speed,"back":back_v,
		"hit":h.last_acid_contact.get("tick",-1),"finish":r.tick,"crew":r.crew.aboard(),"outcome":outcome}))
	for frame in 95:
		if g._finish_wait<=0.0: break
		await physics_frame
	if visual:
		capture("cinder-"+kind+"-result")
		await process_frame
		await RenderingServer.frame_post_draw

func main() -> void:
	visual=not OS.get_environment("BREAKWATER_PROOF").is_empty()
	if "--isolated-cinder-sample" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT): quit(2); return
	var cfg := ConfigFile.new()
	cfg.set_value("solo_rides_v1","7_0_3_acid_pass_v2",113.0)
	expect(cfg.save(SLOT)==OK,"Seed isolated ranked fixture")
	var seed := FileAccess.get_file_as_bytes(SLOT)
	g=Game.instantiate()
	root.add_child(g)
	await physics_frame
	tap(KEY_E); tap(KEY_2); tap(KEY_TAB)
	var dock := Vector2i(g.route,g.boat)
	expect(g.menu and g.route==Haz.CINDER_FERRY and g.boat==1,"Select actual Cinder dock with another hull")
	if visual:
		capture("cinder-dock")
		await process_frame
		await RenderingServer.frame_post_draw
	tap(KEY_X)
	for kind: String in ["recover","rush","hit"]:
		expect(g.cinder_sample_run and g.boat==0 and g.run.tick==0 and g.cinder_sample.splash.is_empty(),"Launch and retry the real optional job only")
		await arm(kind)
		tap(KEY_R)
	tap(KEY_ESCAPE)
	expect(g.menu and not g.cinder_sample_run and Vector2i(g.route,g.boat)==dock,"Back preserves the originally selected hull")
	tap(KEY_ENTER)
	expect(g._ranked_origin() and not g.run.hazards.sampler_enabled and FileAccess.get_file_as_bytes(SLOT)==seed,"Existing ranked Cinder path and bytes unchanged")
	print("CINDER SAMPLE CHECKS ",checks-failed,"/",checks)
	quit(int(failed>0))
