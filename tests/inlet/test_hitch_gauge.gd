extends SceneTree
const Game:=preload("res://breakwater.tscn")
const SLOT:="user://inlet-times.cfg"
var game:Node
var checks:=0
var failed:=0
var down:Dictionary={}
var proof:=OS.get_environment("BREAKWATER_PROOF")
func _initialize()->void: run_main.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failed+=1
		push_error(label)
func key(code:Key,pressed:bool)->void:
	if down.get(code,false)==pressed:return
	down[code]=pressed
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func tap(code:Key)->void:
	key(code,true)
	key(code,false)
func clear()->void:
	for code:Key in [KEY_W,KEY_S,KEY_CTRL,KEY_SPACE]:key(code,false)
func capture(name:String)->void:
	if proof.is_empty():return
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(proof.path_join(name+".png"))==OK,"Native visible witness "+name)
func expected(c:Node,h:RigidBody2D,side:int)->Dictionary:
	var x:float=60.0*float(h.beam)+15.0 if side>0 else -56.0*float(h.beam)-15.0
	var point:=h.to_global(Vector2(x,7.0))
	var arm:=point-h.position
	var local_velocity:=h.linear_velocity+h.angular_velocity*Vector2(-arm.y,arm.x)
	return {"side":side,"gap":point.distance_to(c.crate.position),"relative":(local_velocity-c.crate.linear_velocity).length(),"point":point}
func measured(c:Node,h:RigidBody2D,v:Dictionary)->bool:
	if v.is_empty():return false
	var actual:=expected(c,h,int(v.side))
	return is_equal_approx(float(v.gap),float(actual.gap)) and is_equal_approx(float(v.relative),float(actual.relative)) and (v.point as Vector2).is_equal_approx(actual.point) and bool(v.ready)==(float(actual.gap)<=c.PICK_RADIUS and float(actual.relative)<=c.PICK_SPEED)
func bow()->void:
	var c:Node=game.cargo_job
	var h:RigidBody2D=game.run.hull
	var id:RID=c.crate.get_rid()
	var initial:Dictionary=c.hitch_approach()
	check(not initial.is_empty() and initial.side==1 and initial.gap>c.PICK_RADIUS and not initial.ready and measured(c,h,initial),"True far-away bow envelope")
	tap(KEY_E)
	await physics_frame
	await physics_frame
	check(not c.picked and not is_instance_valid(c.link),"Out-of-range action still denied")
	key(KEY_SPACE,true)
	key(KEY_CTRL,true)
	key(KEY_W,true)
	var valid:=true
	var checked:=0
	var positive:Dictionary={}
	for i in 500:
		await physics_frame
		var q:Dictionary=c.hitch_approach()
		valid=valid and measured(c,h,q)
		checked+=1
		if c.ready_to_pick and not q.is_empty() and q.ready:
			positive=q
			if not proof.is_empty():await capture("bow-ready")
			tap(KEY_E)
			await physics_frame
			await physics_frame
			break
	clear()
	check(valid and checked>20 and not positive.is_empty(),"Pre-pickup bow observations agree with independent actual native pose/velocity")
	check(c.picked and c.hitch_side==1 and c.crate.get_rid()==id and is_instance_valid(c.link) and c.link.get_node_or_null(c.link.node_b)==c.crate,"Native action joins original crate at measured bow")
	check(c.hitch_approach().is_empty(),"Gauge vanishes after legitimate attachment")
	print("HITCH BOW ",JSON.stringify({"tick":game.run.tick,"sample":positive,"checked":checked,"same_body":id==c.crate.get_rid()}))
func stern()->void:
	var c:Node=game.cargo_job
	var h:RigidBody2D=game.run.hull
	var id:RID=c.crate.get_rid()
	var bad:Dictionary={}
	var good:Dictionary={}
	var correcting:=false
	var attempted:=false
	var valid:=true
	var checked:=0
	var reversed:=false
	key(KEY_SPACE,true)
	key(KEY_W,true)
	for i in 1000:
		await physics_frame
		var q:Dictionary=c.hitch_approach()
		if q.is_empty():break
		valid=valid and measured(c,h,q)
		checked+=1
		if not attempted and float(q.gap)<=c.PICK_RADIUS and float(q.relative)>c.PICK_SPEED+8.0 and not q.ready and not c.ready_to_pick:
			bad=q
			attempted=true
			if not proof.is_empty():await capture("bow-too-fast")
			tap(KEY_E)
			await physics_frame
			await physics_frame
			check(not c.picked and not is_instance_valid(c.link),"In range but overspeed action remains denied")
		if h.position.x-c.crate.position.x>32.0:correcting=true
		if correcting:
			key(KEY_CTRL,true)
			var err:float=c.crate.position.x-c._hitch_point(-1).x
			var target:=clampf(c.crate.linear_velocity.x+err*2.25,-45.0,65.0)
			key(KEY_W,h.linear_velocity.x<target-4.0)
			key(KEY_S,h.linear_velocity.x>target+4.0)
			reversed=reversed or h.linear_velocity.x<-10.0
			if c.ready_to_pick and c.ready_hitch_side<0 and int(q.side)<0 and q.ready:
				good=q
				if not proof.is_empty():await capture("stern-ready")
				tap(KEY_E)
				await physics_frame
				await physics_frame
				break
	clear()
	check(attempted and not bad.is_empty(),"Real near but excessive relative-speed negative observed")
	check(valid and checked>50 and reversed and not good.is_empty(),"Real aft approach selects stern after reverse, point measurement agrees")
	check(c.picked and c.hitch_side<0 and c.crate.get_rid()==id and is_instance_valid(c.link) and c.link.get_node_or_null(c.link.node_b)==c.crate,"Actual stern action joins original crate")
	check(c.hitch_approach().is_empty(),"Gauge hidden while attached")
	print("HITCH STERN ",JSON.stringify({"tick":game.run.tick,"bad":bad,"good":good,"checked":checked,"reversed":reversed,"same_body":id==c.crate.get_rid()}))
func run_main()->void:
	if "--isolated-hitch-gauge" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2);return
	var cfg:=ConfigFile.new()
	cfg.set_value("solo_rides_v1","5_2_3",121.0)
	check(cfg.save(SLOT)==OK,"Isolated ranked fixture")
	var original:=FileAccess.get_file_as_bytes(SLOT)
	game=Game.instantiate()
	root.add_child(game)
	await physics_frame
	tap(KEY_F3)
	check(game.cargo_run and not game.lee_tow and not game._ranked_origin(),"Ordinary unranked sheltered cargo")
	await bow()
	tap(KEY_ESCAPE)
	tap(KEY_F12)
	check(game.cargo_run and game.lee_tow and not game._ranked_origin(),"Ordinary exposed cargo")
	await stern()
	tap(KEY_ESCAPE)
	check(game.menu and not game.cargo_run and FileAccess.get_file_as_bytes(SLOT)==original,"Original dock and ranked bytes unchanged")
	for i in 3:await physics_frame
	game.queue_free()
	for i in 3:await process_frame
	print("HITCH GAUGE ",checks-failed,"/",checks)
	quit(int(failed>0))
