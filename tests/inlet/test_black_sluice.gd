extends SceneTree
const Game := preload("res://breakwater.tscn")
var held: Dictionary={}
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
		if name=="dive" and not asked and x>910.0:
			tap(KEY_B); asked=true
		if name=="dive" and asked and not pumped and x>1440.0:
			tap(KEY_B); pumped=true
		if name=="surface" and not asked and x>760.0:
			tap(KEY_E); asked=true
		if name!="closed":
			var u: float=(-0.10-ship.rotation)*3.0-ship.angular_velocity*.45
			key(KEY_A,u<-.09); key(KEY_D,u>.09)
			var full: bool=s.ballast or (x<900.0 and name=="dive")
			var waiting: bool=name=="surface" and x>985.0 and s.drop>-142.0
			key(KEY_W,not waiting)
			key(KEY_S,waiting and ship.linear_velocity.x>12.0)
			key(KEY_CTRL,not full)
		await physics_frame
		depth=maxf(depth,s.clearance)
		max_x=maxf(max_x,ship.position.x)
		wet_run=wet_run+1 if s.clearance>=12.0 else 0
		wet_max=maxi(wet_max,wet_run)
		if name=="dive" and r.tick%60==0 and ship.position.x>800 and ship.position.x<1520:
			print("DIVE TRACE ",r.tick," ",ship.position," ",s.clearance," : ",s.through," hits ",s.door_hits)
	for k: Key in [KEY_W,KEY_S,KEY_A,KEY_D,KEY_SPACE,KEY_CTRL]: key(k,false)
	var after: Array=[]
	for rider in r.crew._riders:
		for part: RigidBody2D in rider.parts: after.append(part.get_rid())
	var result:={"mode":name,"finish":r.done,"time":r.tick/60.0,"length":r.sea.finish-138.0,"x":ship.position.x,"max_x":max_x,"max_top_depth":depth,"longest_sustained_ticks":wet_max,"native_hits":s.door_hits,"native_hit_ticks":s.contact_ticks,"floor_hits":s.bed_hits,"gate_ticks":s.wet_cross_ticks,"gate":s.through,"recovered":s.recovered,"crew":r.crew.aboard(),"record":game._ranked_origin(),"identity":token==ship.get_rid() and riders==after}
	print("BLACK SLUICE ",JSON.stringify(result))
	tap(KEY_ESCAPE)
	await physics_frame
	return result
func run_all() -> void:
	if "--isolated-sluice" not in OS.get_cmdline_user_args() or FileAccess.file_exists("user://inlet-times.cfg"):
		quit(2)
		return
	var game:=Game.instantiate()
	root.add_child(game)
	await physics_frame
	var d:=await arm(game,"dive")
	var s:=await arm(game,"surface")
	var n:=await arm(game,"closed")
	var checks := [
		d.get("finish")=="HOME" and d.get("crew")==2 and d.get("identity") and d.get("length")>=3000,
		d.get("gate")=="SUBMERGED" and d.get("recovered") and d.get("gate_ticks")>=32,
		d.get("max_top_depth")>=28 and d.get("longest_sustained_ticks")>=120 and d.get("native_hits")==0 and d.get("floor_hits")==0,
		s.get("finish")=="HOME" and s.get("gate")=="SURFACE LOCK" and s.get("crew")==2 and s.get("identity"),
		s.get("longest_sustained_ticks")==0 and s.get("native_hits")==0 and s.get("time")>d.get("time"),
		n.get("gate")=="" and n.get("finish")!="HOME" and n.get("max_x")<1260 and n.get("native_hit_ticks")>=12,
		not d.get("record",true) and not s.get("record",true) and not n.get("record",true) and not FileAccess.file_exists("user://inlet-times.cfg")
	]
	var failures:=checks.count(false)
	print("BLACK SLUICE CHECKS ",checks.size()," failures ",failures," ",checks)
	game.queue_free()
	await process_frame
	quit(int(failures>0))