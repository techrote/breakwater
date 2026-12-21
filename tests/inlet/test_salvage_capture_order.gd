extends SceneTree
const Hull=preload("res://scripts/inlet/hull.gd")
const Sea=preload("res://scripts/inlet/swell.gd")
const Hazards=preload("res://scripts/inlet/hazards.gd")
const Salvage=preload("res://scripts/inlet/physical_throw.gd")
class Crew:
	extends Node
	func aboard() -> int: return 2
	func impact(_amount: float) -> void: pass

func _initialize() -> void:
	run.call_deferred()

func trial(hit: bool, after: bool, reference_frame: int) -> Dictionary:
	var scene:=Node2D.new()
	root.add_child(scene)
	var hull:=Hull.new()
	hull.setup(0)
	hull.freeze=true
	hull.position=Vector2(138,100)
	scene.add_child(hull)
	var ocean:=Sea.new(4)
	ocean.update(0,138)
	var lane:=Hazards.new()
	lane.setup(ocean)
	scene.add_child(lane)
	lane._place(0,0)
	lane.next=1
	var carrier: RigidBody2D=lane.targets()[0].body
	carrier.position=Vector2(184,48)
	carrier.freeze=true
	var crew:=Crew.new()
	scene.add_child(crew)
	var salvage:=Salvage.new()
	scene.add_child(salvage)
	for j in 3: await physics_frame
	var sight := lane._sight(carrier,hull,hull.global_position+Vector2(-18,-4))
	salvage.throw_towards(hull,carrier.position+Vector2(0,-13 if hit else -98))
	var chunk: RigidBody2D=salvage.get_child(0)
	var contact_frame:=0
	var native:=false
	for i in range(1,31):
		await physics_frame
		native=chunk.get_colliding_bodies().has(carrier)
		if (hit and native) or (not hit and i==reference_frame):
			contact_frame=i
			carrier.phase=Hazards.COMMIT
			lane._bodies[0].phase_tick=0
			lane._bodies[0].aim=hull.position
			if after: salvage.harvest_contacts(lane, true)
			lane.step(hull,crew,11,false)
			salvage.step(lane, not after)
			break
		salvage.step(lane)
	var out:={"hit_aim":hit,"process_salvage_first":after,"frame":contact_frame,"native_contact":native,"captures":lane.captures,"hits":salvage.hit_count,"sight":sight,"wrecks":lane.wrecks.size(),"hull":str(hull.position),"carrier":str(carrier.position)}
	scene.queue_free()
	await process_frame
	return out

func timing() -> bool:
	var scene:=Node2D.new()
	root.add_child(scene)
	var hull:=Hull.new()
	hull.setup(0)
	hull.freeze=true
	scene.add_child(hull)
	var o:=Salvage.new()
	scene.add_child(o)
	if not o.throw_forward(hull): return false
	var body=o.get_child(0)
	o.harvest_contacts(null,true)
	var clean: bool=body.age==0 and not o.can_throw()
	for tick in range(1,101):
		o.step(null,false)
		clean=clean and body.age==tick
		if tick==9: clean=clean and not o.can_throw()
		if tick==10: clean=clean and o.can_throw()
		if tick==99: clean=clean and not body.is_queued_for_deletion()
		if tick==100: clean=clean and body.is_queued_for_deletion()
	scene.queue_free()
	await process_frame
	return clean

func game_trial(hit: bool) -> bool:
	var game=preload("res://breakwater.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.route=4
	game._key(KEY_ENTER)
	game.set_physics_process(false)
	var round=game.run
	var hull: RigidBody2D=round.hull
	hull.position=Vector2(138,100)
	hull.freeze=true
	round.launched=true
	var lane=round.hazards
	lane._place(0,0)
	lane.next=1
	var carrier: RigidBody2D=lane.targets()[0].body
	carrier.position=Vector2(184,48)
	carrier.freeze=true
	for i in 3: await physics_frame
	var salvage=game.salvage
	salvage.throw_towards(hull,carrier.position+Vector2(0,-13 if hit else -98))
	var chunk: RigidBody2D=salvage.get_child(0)
	for i in range(1,4):
		await physics_frame
		if i<3: salvage.step(lane)
	var observed:=chunk.get_colliding_bodies().has(carrier)
	carrier.phase=Hazards.COMMIT
	lane._bodies[0].phase_tick=0
	lane._bodies[0].aim=hull.position
	game._physics_process(1.0/60.0)
	var correct: bool=observed==hit and lane.captures==(0 if hit else 1) and salvage.hit_count==(1 if hit else 0)
	print("ORDINARY GAME TICK HIT ",hit," NATIVE ",observed," CAPTURE ",lane.captures," HITS ",salvage.hit_count)
	game.queue_free()
	await process_frame
	return correct

func run() -> void:
	var old:=await trial(true,false,0)
	var miss:=await trial(false,false,old.frame)
	var reordered:=await trial(true,true,0)
	print("TRACTOR ORDER WITNESS ",JSON.stringify([old,miss,reordered]))
	var ok: bool=old.sight and old.native_contact and old.hits==1 and old.captures==1 and miss.sight and not miss.native_contact and miss.hits==0 and miss.captures==1 and reordered.native_contact and reordered.hits==1 and reordered.captures==0
	var timing_ok: bool=await timing()
	print("NEWBORN AGE 0; COOLDOWN 10; RETIRES 100: ",timing_ok)
	var integration_hit: bool=await game_trial(true)
	var integration_miss: bool=await game_trial(false)
	quit(0 if ok and timing_ok and integration_hit and integration_miss else 2)