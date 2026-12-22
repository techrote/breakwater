extends SceneTree
## Native, normal F5 Game. No fixture teleport, velocity or event injection.
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
const OPTIONS := "user://breakwater-options.cfg"
var checks := 0
var failures := 0
var pressed := {}

func _initialize() -> void:
	main.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func key(k: Key, down: bool) -> void:
	if bool(pressed.get(k,false)) == down: return
	pressed[k] = down
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(k: Key) -> void:
	key(k,true)
	key(k,false)

func drive(label: String, reverse_after_loss: bool, fx: bool) -> Dictionary:
	var game := Game.instantiate()
	# Same startup option that --no-outboard-gibs sets, before Game builds
	# its production effect node. No simulation controls are written here.
	game.show_outboard_gibs = fx
	root.add_child(game)
	await physics_frame
	tap(KEY_F5)
	var hull: RigidBody2D = game.run.hull
	check(game.heroic_run and not game.menu and game.route==3 and game.boat==2
		and absf(hull.position.x-138.0)<1.0 and game.run.crew.aboard()==2
		and not game.sandbox_run and not game._ranked_origin(),
		"Raw F5 opens native Rescue from the ordinary starting dock, with two seated riders")
	check(game.outboard_gibs.enabled==fx, "Production FX node inherits the startup graphics option")
	var ignition := -1
	var loss_tick := -1
	var first_loss_x := 0.0
	var hit_receipt := {}
	var hit_flecks := 0
	var event_count := 0
	var reverse_steps := 0
	var grab_tick := -1
	var capture := OS.get_cmdline_user_args().has("--capture-breakup") and DisplayServer.get_name() != "headless"
	var loose_ids: Dictionary = {}
	var moved_apart := false
	var moved_parts := {}
	for _i: int in range(2100):
		var tick: int = game.run.tick
		var x := hull.position.x
		var reverse := reverse_after_loss and loss_tick>=0 and tick-loss_tick<90
		# Fixed raw pilot: brace through the first airborne swat and landing,
		# release at x1800, then reverse for 1.50 sim seconds once crew ejects.
		key(KEY_W,not reverse)
		key(KEY_S,reverse)
		key(KEY_SPACE,x<1800.0)
		key(KEY_A,x>=1160.0 and x<1330.0)
		var boost := ignition<0 and x>=1250.0
		key(KEY_SHIFT,boost)
		if boost: ignition=tick+1
		await physics_frame
		if int(game.run.tick)==tick: continue
		if reverse: reverse_steps += 1
		if loss_tick<0 and game.run.crew.aboard()<2:
			loss_tick = game.run.first_loss_tick
			first_loss_x = hull.position.x
		for e: Dictionary in game.run.outboard_strikes:
			event_count += 1
			check(int(e.tick)>loss_tick and loss_tick>=0 and not game.run.crew._riders[int(e.rider)].seat,
				"Only a previously released physical rider can generate a later strike")
			check(is_finite(float(e.relative_speed)) and float(e.relative_speed)>=48.0
				and Vector2(e.point).is_finite() and float(e.fraction)>=0.0 and float(e.fraction)<=1.0,
				"Native swept receipt has a finite contact point, fraction and moving-tip speed")
			if hit_receipt.is_empty():
				hit_receipt = {"id":int(e.rider),"tick":int(e.tick),"part":str(e.part),
					"speed":float(e.relative_speed),"x":Vector2(e.point).x,"y":Vector2(e.point).y}
				hit_flecks=game.outboard_gibs.flecks.size()
				grab_tick = int(e.tick)
		for witness: Dictionary in game.run.robot_breakaways:
			var rider = game.run.crew._riders[int(witness.rider)]
			var part: RigidBody2D = rider.parts[int(witness.part_index)]
			if not loose_ids.has(witness.body_id):
				check(part.get_instance_id()==int(witness.body_id) and bool(part.get("detached"))
					and part.collision_layer==1024 and part.collision_mask==2,
					"The original struck body continues as isolated native robot debris")
				check(int(witness.pins_after)==0 and int(witness.pins_before)==9 and rider.seat==null
					and rider.parents.is_empty() and witness.part_ids.size()==10 and witness.cables_start==9 and witness.snaps.is_empty(),
					"One genuine strike replaces the nine hard pins with breakable cables")
				var all_detached := true
				var pull_axis: Vector2 = witness.pull_axis
				for i in rider.parts.size():
					var original: RigidBody2D = rider.parts[i]
					all_detached = all_detached and bool(original.get("detached")) and original.get_instance_id()==int(witness.part_ids[i])
					moved_parts[original.get_instance_id()] = original.global_position
				check(all_detached and pull_axis.x<0.0 and pull_axis.y<0.0 and float(witness.grab_speed)>400.0 and int(witness.grind_steps) in range(10,18),
					"Only the contacted part is captured, with a brief varied wrap and an up-left exit")
				check(Vector2(witness.start_velocity).is_finite()
					and part.global_position.distance_to(witness.start_pose.origin)<10.0,
					"The same moving part carries its native strike pose and finite velocity")
				loose_ids[witness.body_id] = part.global_position.distance_to(rider.vest.global_position)
			elif game.run.tick-int(witness.tick)==45:
				var release: Dictionary = witness.release
				check(not release.is_empty() and int(release.get("age",-1))==int(witness.grind_steps)
					and Vector2(release.get("velocity",Vector2.ZERO)).x < -150.0
					and Vector2(release.get("velocity",Vector2.ZERO)).y < -180.0
					and float(release.get("hub_distance",99.0))<17.0,
					"The original caught body releases from the rotor and launches up-left")
				var separated := 0
				for piece: RigidBody2D in rider.parts:
					var separation := piece.global_position.distance_to(rider.vest.global_position)
					if separation >= 19.0 and piece.global_position.distance_to(moved_parts[piece.get_instance_id()]) >= 19.0:
						separated += 1
				print("TEAR ",witness.rider," separated ",separated," retained ",rider.cables.size()," snaps ",witness.snaps.map(func(e: Dictionary) -> int: return int(e.tick))," release ",witness.release)
				check(separated>=1 and witness.snaps.size()>=2 and rider.cables.size()>0
					and int(witness.snaps[0].tick)-int(witness.tick)>=3,
					"Original parts visibly separate after a sustained pull, with some cables still holding")
				moved_apart = moved_apart or separated>=3
		if capture and grab_tick>=0 and int(game.run.tick)-grab_tick in [5,10,17,23,34,44]:
			await RenderingServer.frame_post_draw
			var p := "user://breakup-%s-%d.png" % [label,int(game.run.tick)-grab_tick]
			check(root.get_texture().get_image().save_png(p)==OK,"Rendered a real contact frame")
		if not game.run.done.is_empty(): break
	for k: Key in [KEY_W,KEY_S,KEY_SPACE,KEY_A,KEY_SHIFT]: key(k,false)
	var score: Dictionary = game.heroic_ledger.snapshot()
	check(game.run.done=="HOME" and game.run.crew.aboard()==0 and game.run.loss_cause=="HARD LANDING"
		and loss_tick>=0 and int(hull.get("stern_boost_count"))==1 and game.run.hazards.swats==1
		and game.salvage.throw_count==0 and not game._eligible_for_best(),
		"Real earlier custody loss, normal course finish, no projectile/cheat/record")
	check(int(score.base)==100 and int(score.total)==100 and int(score.multiplier)==1 and int(score.failures)==2,
		"Outboard contact and effects cannot change the banked Heroic score")
	check(event_count==game.run.outboard_contacts.size(),"Retained native receipt count agrees with live events")
	var struck_riders := {}
	for event: Dictionary in game.run.outboard_contacts:
		struck_riders[int(event.rider)] = true
	check((event_count >= 1 if reverse_after_loss else event_count == 0)
		and event_count == struck_riders.size() and event_count <= game.run.crew.total()
		and hit_flecks==(6 if reverse_after_loss and fx else 0)
		and reverse_steps==(90 if reverse_after_loss else 0),
		"Matched check: native contacts are unique per rider, and only the powered reverse route can show a burst")
	check((not loose_ids.is_empty() and moved_apart) if reverse_after_loss else loose_ids.is_empty(),
		"Confirmed Rapier contact separates a real moving part; forward control never breaks a part")
	var snap_ticks: Array = []
	for witness: Dictionary in game.run.robot_breakaways:
		snap_ticks.append(witness.snaps.map(func(e: Dictionary) -> int: return int(e.tick)))
	var out := {"arm":label,"original_parts":moved_parts.size(),"snap_ticks":snap_ticks,"parts_moved_apart":moved_apart,"hit":hit_receipt,"flecks_on_event":hit_flecks,"native_contacts":event_count,
		"first_loss_tick":loss_tick,"first_loss_x":first_loss_x,"reverse_steps":reverse_steps,
		"done":game.run.done,"tick":game.run.tick,"crew":game.run.crew.aboard(),"score":score,
		"x":hull.position.x,"y":hull.position.y,"splits":game.run.split_ticks.duplicate()}
	print("OUTBOARD GAME ARM ",JSON.stringify(out))
	game.queue_free()
	await process_frame
	await physics_frame
	return out

func main() -> void:
	if not OS.get_cmdline_user_args().has("--isolated-outboard-profile") or FileAccess.file_exists(SLOT) or FileAccess.file_exists(OPTIONS):
		push_error("Outboard Game requires --isolated-outboard-profile and a fresh profile")
		quit(2)
		return
	if OS.get_cmdline_user_args().has("--capture-breakup") and DisplayServer.get_name() != "headless":
		root.unfocusable = true
		root.position = Vector2i(-2400,-1400)
	var on: Dictionary = await drive("positive-fx-on",true,true)
	var off: Dictionary = await drive("positive-fx-off",true,false)
	var neg: Dictionary = await drive("keep-forward-control",false,true)
	check(not on.hit.is_empty() and not off.hit.is_empty() and int(on.hit.id)==int(off.hit.id)
		and str(on.hit.part)==str(off.hit.part) and int(on.native_contacts)==int(off.native_contacts)
		and str(on.done)==str(off.done) and int(on.crew)==int(off.crew) and on.score==off.score
		and int(on.original_parts)==int(off.original_parts) and on.snap_ticks==off.snap_ticks,
		"FX on/off preserve native hit identity and count, result, custody and full ledger")
	check(absf(float(on.x)-float(off.x))<8.0 and absf(float(on.y)-float(off.y))<4.0
		and absi(int(on.tick)-int(off.tick))<=3 and absf(float(on.hit.get("speed",0))-float(off.hit.get("speed",99)))<20.0,
		"Paired routes preserve native timing, finish pose and contact speed within solver sampling tolerance")
	check(int(neg.native_contacts)==0 and neg.score==on.score and int(neg.first_loss_tick)>=0,
		"Physical release/finish are not sufficient to mint contact")
	check(not FileAccess.file_exists(SLOT),"No campaign records are persisted")
	print("OUTBOARD GAME CHECKS ",checks," failures ",failures)
	quit(int(failures>0))
