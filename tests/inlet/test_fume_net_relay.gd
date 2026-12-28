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
func pad_top() -> void:
	for pressed: bool in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.device=0
		e.button_index=JOY_BUTTON_Y
		e.pressed=pressed
		Input.parse_input_event(e)
		Input.flush_buffered_events()
func capture(label: String) -> void:
	if not visual: return
	RenderingServer.frame_post_draw.connect(func() -> void:
		var img:=root.get_texture().get_image()
		expect(img.get_size()==Vector2i(640,360) and img.save_png(OS.get_environment("BREAKWATER_PROOF").path_join(label+".png"))==OK,
			"Native 640x360 frame "+label)
	,CONNECT_ONE_SHOT)

func arm(intended: String) -> Dictionary:
	var r: Node=g.run
	var b: RigidBody2D=r.hull
	var h: Node=r.hazards
	var sample: Node=g.cinder_sample
	var rb:=b.get_rid()
	var actual_splash := {}
	var real_drop := {}
	var changes := []
	var windup: int=-1000
	var pending:=false
	var progress_pic:=-1
	var rupture_pic:=false
	var closest:=INF
	for i in 5400:
		if not r.done.is_empty(): break
		for drop: Node in h._drops:
			real_drop[int(drop.source)]=drop.get_rid()
		if h.event_phase==Haz.WINDUP and sample.delivered.size()<2 and sample.pickup_tick<0:
			windup=r.tick
			pending=true
			print("FUME_WINDUP ",[r.tick,b.position.x,b.linear_velocity.x])
		if not sample.splash.is_empty() and not actual_splash.has(int(sample.splash.source)):
			actual_splash[int(sample.splash.source)]=int(sample.splash.tick)
			changes.append([r.tick,int(sample.splash.source),b.position.x,sample.float_x,b.linear_velocity.x])
			print("FUME_RELAY_FLOAT ",changes[-1])
			pending=false
		var working: bool=not sample.splash.is_empty() and sample.pickup_tick<0 and not sample.dead_float and not sample.lost_float
		var try_net: bool=intended=="relay" and sample.delivered.size()<2
		var try_bump: bool=intended=="bump" and sample.spoiled.is_empty()
		key(KEY_SPACE,true)
		key(KEY_CTRL,(try_net or try_bump) and working)
		key(KEY_W,true)
		key(KEY_S,false)
		if (try_net or try_bump) and working:
			var offset: float=sample.float_x-b.position.x
			var target: float=0.0 if try_bump else ((-56.0*float(r.hull.beam)-58.0) if sample.net_side<0.0 else (60.0*float(r.hull.beam)+58.0))
			var desired := clampf((offset-target)*1.45,-57.0,61.0)
			key(KEY_S,b.linear_velocity.x>desired+4.0)
			key(KEY_W,b.linear_velocity.x<desired-4.0)
			closest=minf(closest,absf(offset-target))
			if progress_pic!=sample.delivered.size() and sample.net_dwell>=7:
				progress_pic=sample.delivered.size()
				capture("fume-net-contact-"+str(progress_pic+1))
		if not rupture_pic and not sample.spoiled.is_empty():
			rupture_pic=true
			capture("fume-"+intended+"-rupture")
		if (try_net or try_bump) and r.tick%240==0:
			print("FUME_RELAY_TRACE ",[r.tick,b.position,b.linear_velocity,working,sample.pickup_tick,sample.net_dwell,sample.delivered.size(),pending])
		await physics_frame
	for k: Key in [KEY_W,KEY_S,KEY_SPACE,KEY_CTRL]: key(k,false)
	var output: Array=[]
	for row: Dictionary in sample.delivered:
		var id:=int(row.source)
		expect(real_drop.has(id) and row.rid==real_drop[id] and actual_splash[id]==row.splash,"Collected the actual live native payload for this distinct gull")
		output.append([id,row.splash,row.tick,row.speed])
	expect(b.get_rid()==rb and r.done=="HOME" and r.crew.aboard()==2 and not g._ranked_origin(),"Original running boat gets both crew home unranked")
	if intended=="relay":
		expect(output.size()==2 and output[0][0]!=output[1][0] and sample.result(r)=="RELAY DELIVERED","Both independent native hot floats delivered")
	else:
		expect(not sample.spoiled.is_empty() and output.is_empty() and sample.result(r)=="0/2 SAMPLES HOME","Approaching as for alongside ruptures a hot float; safe rescue remains possible")
	var result:={"line":intended,"guests":r.crew.aboard(),"pending":pending,"chosen":sample.result(r),"tick":r.tick,"samples":output,"float_stages":changes,"spoiled":sample.spoiled,"left":sample.lost,"closest":closest,"gulls":h.fired,"net_dwell":sample.net_dwell,"hit":h.last_acid_contact.get("tick",-1)}
	print("FUME NET RESULT ",JSON.stringify(result))
	if visual:
		for j in 110:
			if g._finish_wait<=0.0: break
			await physics_frame
		capture("fume-net-"+intended+"-result")
		await process_frame
		await RenderingServer.frame_post_draw
	return result

func main() -> void:
	visual=not OS.get_environment("BREAKWATER_PROOF").is_empty()
	if "--isolated-fume-net" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT): quit(2); return
	var cfg:=ConfigFile.new()
	cfg.set_value("solo_rides_v1","15_0_3",156.0)
	expect(cfg.save(SLOT)==OK,"Seed only the isolated record fixture")
	var seed:=FileAccess.get_file_as_bytes(SLOT)
	g=Game.instantiate()
	root.add_child(g)
	await physics_frame
	tap(KEY_E); tap(KEY_E); tap(KEY_4); tap(KEY_TAB)
	var selection:=Vector2i(g.route,g.boat)
	expect(g.menu and g.route==Haz.FUME_BANK and g.boat==1,"Normal Fume Bank dock, selected hull retained later")
	if visual:
		capture("fume-net-dock")
		await process_frame
		await RenderingServer.frame_post_draw
	tap(KEY_X)
	for line: String in ["relay","bump"]:
		if not g.cinder_sample_run or not is_instance_valid(g.cinder_sample):
			expect(false,"Fume Net Relay must launch from the dock");quit(2);return
		expect(g.cinder_sample.relay and g.boat==0 and g.run.tick==0 and g.cinder_sample.splash.is_empty(),"Fresh Fume Relay uses original boat and real dock")
		if line=="relay": tap(KEY_E)
		await arm(line)
		tap(KEY_R)
	tap(KEY_ESCAPE)
	expect(g.menu and not g.cinder_sample_run and Vector2i(g.route,g.boat)==selection,"Return restores ordinary Fume dock selection")
	tap(KEY_F8)
	expect(g.fume_wing_run and not g.cinder_sample_run,"F8 still launches only Wing Run")
	tap(KEY_ESCAPE)
	tap(KEY_ENTER)
	expect(g._ranked_origin() and not g.run.hazards.sampler_enabled and FileAccess.get_file_as_bytes(SLOT)==seed,"Ordinary Fume Rescue launches ranked; original record bytes unchanged")
	print("FUME NET CHECKS ",checks-failed,"/",checks)
	quit(int(failed>0))