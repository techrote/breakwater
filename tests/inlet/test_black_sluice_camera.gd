extends SceneTree
const Game := preload("res://breakwater.tscn")
var held: Dictionary={}
var start_dive:=560.0
var end_dive:=1390.0
var factors:="both"
func _initialize() -> void: run_all.call_deferred()
func key(code: Key, value: bool) -> void:
	if held.get(code,false)==value: return
	held[code]=value
	var e:=InputEventKey.new()
	e.keycode=code; e.physical_keycode=code; e.pressed=value
	Input.parse_input_event(e); Input.flush_buffered_events()
func tap(code: Key) -> void: key(code,true); key(code,false)
func arm(game: Node, name: String) -> Dictionary:
	tap(KEY_F9)
	if not game.sluice_run:
		push_error("F9 did not start Black Sluice")
		return {}
	var r: Node=game.run
	var ship: Node=r.hull
	var s: Node=game.sluice
	ship.bow_trim_trial = factors in ["both","trim"]
	ship.bow_burial_trial = factors in ["both","buoy"]
	var token: RID=ship.get_rid()
	var riders: Array=[]
	for rider in r.crew._riders:
		for part: RigidBody2D in rider.parts: riders.append(part.get_rid())
	var asked:=false
	var pumped:=false
	var reached:=false
	var prev:=0.0
	var depth:=0.0
	var wet_max:=0
	var wet_run:=0
	var max_x:=0.0
	var cadence:=0.0
	key(KEY_SPACE,true); key(KEY_W,true)
	for f in 4400 if name!="closed" else 1250:
		if r.done!="": break
		var x: float=ship.position.x
		if name=="surface" and not asked and x>760.0:
			tap(KEY_E); asked=true
		if name!="closed":
			var submerged_approach: bool=name=="dive" and x>start_dive and x<end_dive
			var waiting: bool=name=="surface" and x>985.0 and s.drop>-142.0
			var u: float=(-0.10-ship.rotation)*3.0-ship.angular_velocity*.45
			key(KEY_W,not waiting)
			key(KEY_S,waiting and ship.linear_velocity.x>12.0)
			key(KEY_CTRL,not submerged_approach)
			key(KEY_A,not submerged_approach and u<-.09)
			key(KEY_D,submerged_approach or u>.09)
		await physics_frame
		depth=maxf(depth,s.clearance)
		max_x=maxf(max_x,ship.position.x)
		wet_run=wet_run+1 if s.clearance>=12.0 else 0
		wet_max=maxi(wet_max,wet_run)
		if name=="dive" and r.tick%30==0 and ship.position.x>800 and ship.position.x<1520:
			print("DIVE TRACE ",r.tick," ",ship.position," ",s.clearance," : ",s.through," hits ",s.door_hits," bury ",ship.bow_load," lift ",ship.pad_lift_per_weight," pitch ",ship.rotation)
	for k: Key in [KEY_W,KEY_S,KEY_A,KEY_D,KEY_SPACE,KEY_CTRL]: key(k,false)
	var after: Array=[]
	for rider in r.crew._riders:
		for part: RigidBody2D in rider.parts: after.append(part.get_rid())
	var result:={"factors":factors,"mode":name,"finish":r.done,"time":r.tick/60.0,"length":r.sea.finish-138.0,"x":ship.position.x,"max_x":max_x,"max_top_depth":depth,"longest_sustained_ticks":wet_max,"native_hits":s.door_hits,"native_hit_ticks":s.contact_ticks,"floor_hits":s.bed_hits,"min_cross_depth":s.least_cross_depth,"gate_ticks":s.wet_cross_ticks,"gate":s.through,"recovered":s.recovered,"crew":r.crew.aboard(),"record":game._ranked_origin(),"identity":token==ship.get_rid() and riders==after}
	print("BLACK SLUICE ",JSON.stringify(result))
	tap(KEY_ESCAPE)
	await physics_frame
	return result
var cam_subject: Node
var camera_hot:=false
var minimum_margin:=1000.0
var clipped:=0
var samples:=0
var submerged_samples:=0
var max_bottom:=0.0
var frame_number:=0
var last_grab:=-1
var cap_dir:=""
func actual_frame() -> void:
	if not camera_hot or not is_instance_valid(cam_subject) or not cam_subject.sluice_run: return
	var r: Node = cam_subject.run
	if r.tick<3 or r.done!="": return
	var sluice: Node=cam_subject.sluice
	var body: Rect2=sluice.vessel_envelope() if sluice.has_method("vessel_envelope") else sluice.call("_envelope")
	var xf:=root.canvas_transform
	var tl:=xf*body.position
	var br:=xf*body.end
	var clearance:=minf(minf(tl.x,640.0-br.x),minf(tl.y-57.0,324.0-br.y))
	minimum_margin=minf(minimum_margin,clearance)
	max_bottom=maxf(max_bottom,br.y)
	if clearance<0: clipped+=1
	samples+=1
	if sluice.clearance>=12.0: submerged_samples+=1
	if not cap_dir.is_empty() and r.tick>=255 and r.tick<=850 and (last_grab<0 or r.tick-last_grab>=3):
		last_grab=r.tick
		var im:=root.get_texture().get_image()
		if im!=null and not im.is_empty():
			im.save_png(cap_dir+"/f%05d.png"%frame_number)
			frame_number+=1

func camera_trial(game: Node, scenario: String, close: bool) -> Dictionary:
	cam_subject=game
	minimum_margin=1000.0; clipped=0; samples=0; submerged_samples=0; max_bottom=0.0
	game.zoomed=close
	camera_hot=true
	var row:=await arm(game,scenario)
	camera_hot=false
	print("CAMERA BOUNDS ",JSON.stringify({"arm":scenario,"close":close,"samples":samples,"submerged_samples":submerged_samples,"clipped":clipped,"margin":minimum_margin,"bottom":max_bottom,"frames":frame_number}))
	return {"row":row,"clipped":clipped,"margin":minimum_margin,"samples":samples}

func run_all() -> void:
	var game:=Game.instantiate()
	root.add_child(game)
	await physics_frame
	var args:=OS.get_cmdline_user_args()
	if "--isolated-sluice-camera" not in args:
		quit(2)
		return
	var rendered:= "--record-motion" in args
	var visual_close:= "--close" in args
	if rendered:
		cap_dir=ProjectSettings.globalize_path("user://frames")
		DirAccess.make_dir_recursive_absolute(cap_dir)
		RenderingServer.frame_post_draw.connect(actual_frame)
	else: process_frame.connect(actual_frame)
	var a:=await camera_trial(game,"dive",visual_close)
	var checks: Array=[a.row.get("finish")=="HOME",a.row.get("gate")=="SUBMERGED",a.samples>250,a.clipped==0]
	if not rendered and "--one" not in args:
		var b:=await camera_trial(game,"dive",true)
		var c:=await camera_trial(game,"surface",true)
		checks.append_array([b.row.get("finish")=="HOME",b.clipped==0,c.row.get("finish")=="HOME",c.clipped==0])
	print("CAMERA CHECKS ",checks," frames ",frame_number)
	game.queue_free()
	await process_frame
	quit(int(checks.has(false)))
