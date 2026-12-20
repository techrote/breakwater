extends SceneTree
const Game := preload("res://breakwater.tscn")
const Shot := preload("res://scripts/inlet/ordnance.gd")
const Hazard := preload("res://scripts/inlet/hazards.gd")
var failures:=0

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, reason: String) -> void:
	if not value:
		failures+=1
		push_error(reason)

func run() -> void:
	var game:=Game.instantiate()
	root.add_child(game)
	game._key(KEY_5)
	game._key(KEY_G)
	var lane: Hazard=game.run.hazards
	check(lane!=null,"Dock 51 has no active actor director")
	if failures>0: quit(1);return
	# Spawn one real carrier in an isolated repeatable pose; gameplay never uses this test placement.
	lane._place(0,0)
	lane.next=1
	var unit: RigidBody2D=lane.targets()[0]["body"]
	unit.position=game.run.hull.position+Vector2(154,-34)
	unit.freeze=true
	var probe:=Shot.new()
	root.add_child(probe)
	await physics_frame
	var origin: Vector2=unit.global_position+Vector2(-80,0)
	var aim: Vector2=unit.global_position+Vector2(0,-3)
	var received:=0
	for j: int in 40:
		await physics_frame
		probe.step(origin,aim,j==0 or j==14,lane.targets(),lane.damage)
		if probe.hit_count>0: received=1
		if lane.wrecks.size()==1: break
	check(received==1 and probe.hit_count==2,"two real pulse sweeps must intersect the carrier body")
	check(lane.wrecks.size()==1 and lane.targets().is_empty(),"only one wreck, removed from live targets")
	await physics_frame
	check(unit.collision_layer==0 and unit.collision_mask==0,"disabled body must be non-damaging")
	check(game.demo_run,"scripted origin has not become a solo record")
	game._key(KEY_X)
	check(game.demo_run and game.pilot=="","taking over leaves demo scoring ineligible")
	if "--capture-destruction" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("user://beam-disabled.png")==OK,"destruction capture failed")
	for j: int in 75: await physics_frame
	check(lane.wrecks.size()==1 and lane.next==1,"wreck cannot respawn or double-score")
	game._key(KEY_R)
	check(game.run.hazards.wrecks.is_empty() and game.pulse.hit_count==0,"retry resets encounter and pulse state")
	print("PHYSICAL PULSE shots ",probe.shot_count," hits ",probe.hit_count," FAILURES ",failures)
	probe.queue_free()
	game.queue_free()
	await process_frame
	quit(int(failures>0))
