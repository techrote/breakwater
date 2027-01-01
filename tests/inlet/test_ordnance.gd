extends SceneTree
const Game := preload("res://breakwater.tscn")
const Throw := preload("res://scripts/inlet/physical_throw.gd")
const Hull := preload("res://scripts/inlet/hull.gd")
const Hazard := preload("res://scripts/inlet/hazards.gd")
const Sea := preload("res://scripts/inlet/swell.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, reason: String) -> void:
	checks += 1
	if not value:
		failures+=1
		push_error(reason)

func fixture(miss: bool) -> Dictionary:
	var scene := Node2D.new()
	root.add_child(scene)
	var hull := Hull.new()
	hull.setup(0)
	hull.freeze = true
	hull.position = Vector2(138.0,100.0)
	scene.add_child(hull)
	var ocean := Sea.new(4)
	ocean.update(0.0,hull.position.x)
	var lane := Hazard.new()
	lane.setup(ocean)
	scene.add_child(lane)
	lane._place(0,0)
	lane.next = 1
	var unit: RigidBody2D = lane.targets()[0].body
	unit.position = hull.position + Vector2(127.0,-25.0)
	unit.freeze = true
	var salvage := Throw.new()
	scene.add_child(salvage)
	await physics_frame
	var aim: Vector2 = unit.global_position - Vector2(0.0,18.0 if not miss else 104.0)
	check(salvage.throw_towards(hull,aim),"native projectile spawn failed")
	check(not salvage.throw_towards(hull,aim),"same-tick input bypassed throw cooldown")
	var item: RigidBody2D = salvage.get_child(0)
	var layers_ok := item.collision_mask == 16 and item.collision_layer == 64 and item.contact_monitor 		and item.continuous_cd == RigidBody2D.CCD_MODE_CAST_SHAPE
	var initial := item.global_position
	var init_vy := item.linear_velocity.y
	var arc_frames := 0
	var travelled := 0.0
	var gravity_change := 0.0
	var own_contact := false
	for i in 110:
		await physics_frame
		if is_instance_valid(item):
			arc_frames += 1
			travelled = maxf(travelled,item.global_position.x-initial.x)
			gravity_change = maxf(gravity_change,item.linear_velocity.y-init_vy)
			own_contact = own_contact or item.get_colliding_bodies().has(hull)
		salvage.step(lane)
		if salvage.hit_count > 0:
			await process_frame
			break
	var receipt := {"miss":miss,"recorded_frames":arc_frames,"dx":travelled,"delta_vy":gravity_change,
		"hits":salvage.hit_count,"contacts":salvage.contact_count,"wrecks":lane.wrecks.size(),
		"alive":lane.targets().size(),"children":salvage.get_child_count(),"own_contact":own_contact,
		"layers":layers_ok,"dead_mask":unit.collision_mask,
		"feedback":salvage.feedback_text(),"marker":salvage._marker_ticks,"impact":salvage._impact_point}
	scene.queue_free()
	await process_frame
	return receipt

func raw_click(game: Node, pos: Vector2) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = pos
	mouse.pressed = true
	game._unhandled_input(mouse)

func run() -> void:
	var hit: Dictionary = await fixture(false)
	var miss: Dictionary = await fixture(true)
	check(hit.layers and miss.layers and not hit.own_contact and not miss.own_contact,
		"native CCD throws must collide with enemy but not the launching hull")
	check(hit.recorded_frames >= 5 and hit.dx > 60 and hit.delta_vy > 30,
		"hit must follow a gravity-bent, multi-tick rigid body arc")
	check(hit.contacts==1 and hit.hits==1 and hit.wrecks==1 and hit.alive==0 and hit.dead_mask==0,
		"one real collider hit must produce one disabled carrier and one wreck")
	check(miss.contacts==0 and miss.hits==0 and miss.wrecks==0 and miss.alive==1
		and miss.recorded_frames>=95 and miss.children==0,
		"nearby upward miss must preserve carrier and retire at its bounded lifetime")
	check(hit.feedback == "TARGET DISABLED" and hit.marker > 0 and hit.impact.x > 138.0,
		"confirmed hit needs feedback at the actual native impact")
	check(miss.feedback == "THROW MISSED" and miss.marker == 0,
		"expiry must be a miss with no false impact marker")
	var game := Game.instantiate()
	root.add_child(game)
	await physics_frame
	game._key(KEY_5)
	game._key(KEY_G)
	check(game.demo_run and game.pilot=="care", "precondition: Dock demo")
	var cursor: Vector2 = game.run.hull.get_global_transform_with_canvas().origin + Vector2(145.0,-55.0)
	raw_click(game,cursor)
	for i in 4: await physics_frame
	check(game.salvage.throw_count==1 and game.salvage.get_child_count()==1,
		"mouse must queue a persistent native throwable, not a legacy pulse")
	var game_body := game.salvage.get_child(0) as RigidBody2D
	check(game_body!=null and game_body.collision_layer==64 and game_body.collision_mask==16
		and game.get("pulse")==null, "mouse must not invoke pulse and must exclude hull and rider physics layers")
	check(game.demo_run and game.pilot=="" and game.run.crew.aboard()==2,
		"native throw takeover must keep unranked demo origin and leave crew intact")
	var old_manager = game.salvage
	game._key(KEY_R)
	check(game.salvage!=old_manager and game.salvage.hit_count==0 and game.salvage.throw_count==0
		and game.run.hazards.wrecks.is_empty(),"retry kept a throwable or hit/encounter state from prior run")
	check(game.salvage_status_text()=="THROW READY" and game.salvage._marker_ticks==0,
		"retry must clear prior feedback and begin ready")
	game._key(KEY_ENTER)
	var x := InputEventKey.new()
	x.keycode = KEY_X
	x.pressed = true
	game._unhandled_input(x)
	for i in 4: await physics_frame
	var forward := game.salvage.get_child(0) as RigidBody2D if game.salvage.get_child_count()>0 else null
	check(game.salvage.throw_count==1 and forward!=null and forward.linear_velocity.x>0.0,
		"fresh X should dispatch exactly one forward native chunk")
	for i in 12: await physics_frame
	x.echo = true
	game._unhandled_input(x)
	for i in 4: await physics_frame
	check(game.salvage.throw_count==1,"X repeat must not release a second chunk after cooldown")
	game.queue_free()
	await process_frame
	print("NATIVE THROW CHECKS ",checks," FAILURES ",failures," HIT ",hit," MISS ",miss)
	quit(int(failures>0))
