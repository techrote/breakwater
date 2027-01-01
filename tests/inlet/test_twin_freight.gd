extends SceneTree
const Game:=preload("res://breakwater.tscn")
const SLOT:="user://inlet-times.cfg"
var checks:=0
var failures:=0
var g:Node
var held:Dictionary={}
func _initialize()->void: go.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	print("TWIN_FREIGHT ","PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func key(k:Key,down:bool)->void:
	if held.get(k,false)==down:return
	held[k]=down
	var ev:=InputEventKey.new()
	ev.keycode=k
	ev.physical_keycode=k
	ev.pressed=down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
func tap(k:Key)->void:
	key(k,true)
	key(k,false)
func wait(n:int)->void:
	for i in n: await physics_frame
func drive(deliver_second:bool)->void:
	var a:Node=g.twin_freight_first
	var b:Node=g.twin_freight_second
	var ai:RID=a.crate.get_rid()
	var bi:RID=b.crate.get_rid()
	var hull:RID=g.run.hull.get_rid()
	check(ai!=bi and ai.is_valid() and bi.is_valid() and g.cargo_job==a and a.crate.position.x<b.crate.position.x,"two original physical cargo bodies staged at launch")
	check(not g._ranked_origin() and not g.sandbox_run and g.active_dispatch_job()==8,"unranked actual dispatch variant")
	key(KEY_SPACE,true);key(KEY_CTRL,true);key(KEY_W,true)
	var secured:=false
	var released:=false
	var first_tick:=-1
	var second_pick:=-1
	var second_drop:=-1
	var phase:=0
	var retained:=true
	var identity:=true
	for i in 1800:
		await physics_frame
		var c:Node=g.cargo_job
		identity=identity and a.crate.get_rid()==ai and b.crate.get_rid()==bi and g.run.hull.get_rid()==hull
		if g.run.done!="":break
		if c==b and phase==0:
			phase=1
			first_tick=g.run.tick
			check(a.custody_valid(g.run.sea) and a.settle_ticks==a.SETTLE and not b.picked and g.run.done=="","first real custody advances active job, not terminal result")
			secured=false;released=false
			key(KEY_S,false);key(KEY_W,true)
		if phase==1: retained=retained and a.custody_valid(g.run.sea)
		if phase==1 and not deliver_second:continue
		if phase==1 and not secured:
			# Match the actual second crate's bow-relative position and speed;
			# entering a new leg with residual speed is not the first start.
			var gap_x:float=c.crate.position.x-c._hitch_point(1).x
			var target_v:float=clampf(c.crate.linear_velocity.x+gap_x*1.2,-28.0,36.0)
			key(KEY_W,g.run.hull.linear_velocity.x<target_v-4.0)
			key(KEY_S,g.run.hull.linear_velocity.x>target_v+4.0)
		if not secured and c.ready_to_pick:
			tap(KEY_E)
			await physics_frame;await physics_frame
			secured=c.picked and is_instance_valid(c.link)
			check(secured and c.link.get_node_or_null(c.link.node_b)==c.crate,"normal E connects exact active native crate")
			if phase==1:
				second_pick=g.run.tick
				key(KEY_S,false);key(KEY_W,true)
		if secured and not released and c.crate.position.x>=c.berth_left+18.0:
			key(KEY_W,false)
			key(KEY_S,c.crate.linear_velocity.x>33.0)
			if c.unload_ready:
				check(c.berth_receiver.overlaps_body(c.crate),"active genuine receiver overlaps intended crate")
				tap(KEY_E)
				released=true
				key(KEY_S,false)
				if phase==1:second_drop=g.run.tick
		if i%100==99:print("TWIN_STEP ",i," phase=",phase," hull=",g.run.hull.position," crate=",c.crate.position," speed=",c.crate.linear_velocity," status=",c.status_text())
	for k:Key in [KEY_W,KEY_S,KEY_CTRL,KEY_SPACE]:key(k,false)
	check(identity and retained and first_tick>0,"both native identities retained and first actual berth holds throughout second leg")
	if deliver_second:
		check(g.run.done=="TWIN FREIGHT DELIVERED" and b.custody_valid(g.run.sea) and b.settle_ticks==b.SETTLE and second_pick>first_tick and second_drop>second_pick,"both actual physical deliveries required")
		check(g.run.crew.aboard()==2,"both original crew aboard")
	else:
		check(g.run.done=="CRATE NOT RECOVERED" and not b.picked and not b.custody_valid(g.run.sea),"first berth alone cannot pay out or infer second pickup")
	print("TWIN_RESULT ",JSON.stringify({"positive":deliver_second,"first_custody":first_tick,"second_pick":second_pick,"second_drop":second_drop,"result":g.run.done,"tick":g.run.tick,"crew":g.run.crew.aboard(),"first":str(a.crate.position),"second":str(b.crate.position)}))
func go()->void:
	if "--isolated-twin-freight" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):quit(2);return
	if not "Rapier" in PhysicsServer2D.get_class():quit(3);return
	var cfg:=ConfigFile.new()
	cfg.set_value("solo_rides_v1","3_2_3",112.0)
	check(cfg.save(SLOT)==OK,"isolated ranked seed")
	var seed:=FileAccess.get_file_as_bytes(SLOT)
	g=Game.instantiate();root.add_child(g);g.sound.set_muted(true)
	await wait(3)
	var dock:=Vector2i(g.route,g.boat)
	tap(KEY_F7);tap(KEY_PAGEDOWN);tap(KEY_1);await wait(3)
	check(g.cargo_run and not g.twin_freight_run and g.active_dispatch_job()==8,"ordinary single cargo unchanged on entry")
	tap(KEY_N);await wait(3)
	check(g.twin_freight_run and not g.run.launched,"optional prelaunch twin freight")
	await drive(true)
	tap(KEY_R);await wait(3)
	check(g.twin_freight_run and not g.run.launched and not g.twin_freight_first.picked,"retry fresh twin job")
	await drive(false)
	tap(KEY_ESCAPE);await wait(3)
	check(g.menu and g.show_stunt_board and not g.twin_freight_run and Vector2i(g.route,g.boat)==dock,"returns existing dispatch dock")
	check(FileAccess.get_file_as_bytes(SLOT)==seed,"ranked record bytes untouched")
	print("TWIN_CHECKS ",checks-failures,"/",checks)
	quit(int(failures>0))
