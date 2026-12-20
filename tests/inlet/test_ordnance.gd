extends SceneTree
const Game := preload("res://breakwater.tscn")
const Shot := preload("res://scripts/inlet/ordnance.gd")
const Hazard := preload("res://scripts/inlet/hazards.gd")
var bad := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, why: String) -> void:
	if not ok:
		push_error(why)
		bad += 1

func _run() -> void:
	check(Shot._sweep(Vector2(0,5),Vector2(30,5),Rect2(16,4,1,3))==Vector2(16,5),"thin emitter tunnelling")
	check(Shot._sweep(Vector2(0,9),Vector2(30,9),Rect2(16,4,1,3))==Vector2.INF,"parallel miss")
	var game := Game.instantiate()
	root.add_child(game)
	game._key(KEY_5)
	game._key(KEY_G)
	for i in 900:
		await physics_frame
		if not game.run.hazards.targets().is_empty(): break
	var lane: Hazard = game.run.hazards
	check(lane.active==Hazard.BEAM and lane.hp==2,"live forebeam target missing")
	game._key(KEY_X)
	Input.action_press("pulse_fire")
	var first_damage := false
	for i in 62:
		await physics_frame
		if lane.hp==1: first_damage = true
		if lane.wrecks.size()==1: break
	Input.action_release("pulse_fire")
	check(first_damage and game.pulse.hit_count>=2,"pulse did not damage the emitter twice")
	check(lane.wrecks.size()==1 and lane.active==-1 and lane.targets().is_empty(),"destroyed emitter was not removed")
	check(lane.contacts==0,"emitter did not stop affecting the lane")
	check(game.demo_run and game.pilot=="","firing takeover changed eligibility")
	if "--capture-destruction" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		check(img.save_png("user://beam-disabled.png")==OK,"destruction capture failed")
	for i in 75: await physics_frame
	check(lane.wrecks.size()==1 and lane.next==1 and lane.active==-1,"destroyed station respawned")
	print("PULSE shots ",game.pulse.shot_count," hits ",game.pulse.hit_count," disabled ",lane.wrecks.size(),
		" hazard contacts ",lane.contacts," tick ",game.run.tick," FAILURES ",bad)
	game._key(KEY_R)
	check(game.run.hazards.wrecks.is_empty() and game.pulse.hit_count==0,"retry did not reset combat state")
	game.queue_free()
	await process_frame
	quit(int(bad>0))
