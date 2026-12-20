extends SceneTree

const Hazards := preload("res://scripts/inlet/hazards.gd")
const Hull := preload("res://scripts/inlet/hull.gd")
const Sea := preload("res://scripts/inlet/swell.gd")

class CrewProbe extends Node:
	var loads: Array[float] = []
	func aboard() -> int:
		return 2
	func impact(amount: float) -> void:
		loads.append(amount)

class Fixture extends Node2D:
	var hull: Hull

var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func expect(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(why)

func _fixture() -> Fixture:
	var scene := Fixture.new()
	root.add_child(scene)
	scene.hull = Hull.new()
	scene.hull.setup(0)
	scene.hull.freeze = true
	scene.add_child(scene.hull)
	return scene

func _run() -> void:
	var scene := _fixture()
	var hull := scene.hull
	var crew := CrewProbe.new()
	scene.add_child(crew)
	var lane := Hazards.new()
	lane.setup(Sea.new(3))
	scene.add_child(lane)
	lane.prime_before(850.0)
	expect(lane.next == 1 and lane.fired.is_empty() and lane.targets().is_empty(),
		"practice must skip old marks and not wake them")
	hull.position = Vector2(float(lane.marks[1][0]) - Hazards.WAKE_DISTANCE - 1.0, -80.0)
	lane.step(hull, crew, 1, false)
	expect(lane.targets().is_empty(), "future actor spawned before wake")
	hull.position.x += 2.0
	lane.step(hull, crew, 2, false)
	var live := lane.targets()
	expect(live.size() == 1 and int(live[0].id) == 1, "next encounter did not spawn exactly one fresh gull")
	if live.size() == 1:
		var gull: RigidBody2D = live[0].body
		expect(gull.collision_layer == 16 and gull.collision_mask == 1 and gull.contact_monitor,
			"gull is not an actual monitored enemy collider")
		var nose := hull.position + Vector2(48.0 * hull.beam, -8.0)
		gull.position = nose + Vector2(0, -27)
		for i in 3: await physics_frame
		lane.step(hull, crew, 3, false)
		expect(lane.contacts == 0 and lane.swats == 0, "near miss registered a swat")
		gull.position = nose + Vector2(0, -3)
		gull.linear_velocity = Vector2.ZERO
		var bow_contact := false
		for tick in range(4, 16):
			await physics_frame
			bow_contact = bow_contact or gull.get_colliding_bodies().has(hull)
			lane.step(hull, crew, tick, false)
			if lane.swats > 0: break
		expect(bow_contact and lane.contacts == 1 and lane.swats == 1,
			"native bow contact must register exactly one swat")
		expect(lane.wrecks == [1] and lane.targets().is_empty() and crew.loads.is_empty(),
			"swatted gull should stop targeting and not injure crew")
		await process_frame
		expect(gull.collision_layer == 0 and gull.collision_mask == 0, "wreck kept live Rapier collision")
		hull.position.x -= 4.0
		lane.step(hull, crew, 17, false)
		hull.position.x += 4.0
		lane.step(hull, crew, 18, false)
		expect(lane.fired.size() == 1 and lane.swats == 1 and lane.wrecks.size() == 1,
			"recrossing wake duplicated a swat or encounter")
	scene.queue_free()
	await process_frame
	print("ENEMY ACTOR CHECKS ", checks, " FAILURES ", failures)
	quit(int(failures > 0))
