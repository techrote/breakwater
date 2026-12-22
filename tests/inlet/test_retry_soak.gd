extends SceneTree
const Game := preload("res://breakwater.tscn")
const CYCLES := 24
var failure_count := 0
var checks := 0

func _initialize() -> void:
	exercise.call_deferred()

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failure_count += 1
		push_error(label)

func raw(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	raw(code, true)
	raw(code, false)

func collect(n: Node, ids: Array[int], counts: Array[int]) -> void:
	ids.append(n.get_instance_id())
	if n is RigidBody2D:
		counts[0] += 1
	if n is Joint2D:
		counts[1] += 1
	for child in n.get_children():
		collect(child, ids, counts)

func exercise() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	tap(KEY_ENTER)
	await physics_frame
	expect(not game.menu and game.pilot == "" and not game.sandbox_run, "raw Enter should start normal manual gameplay")
	var baseline: Array[int] = []
	var node_delta_max := 0
	var seen := {}
	for i in CYCLES:
		var clean_ids: Array[int] = []
		var live_counts: Array[int] = [0, 0]
		collect(game.run, clean_ids, live_counts)
		var sample: Array[int] = [clean_ids.size(), live_counts[0], live_counts[1], int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))]
		if i == 2:
			baseline = sample.duplicate()
		if i >= 2:
			node_delta_max = maxi(node_delta_max, absi(sample[3] - baseline[3]))
			expect(sample == baseline, "steady restart graph changed at %d: %s vs %s" % [i, sample, baseline])
		var old_rid: RID = game.run.hull.get_rid()
		expect(old_rid.is_valid() and not seen.has(old_rid), "native live hull RID must be valid and unique at %d" % i)
		seen[old_rid] = true
		expect(game.run.crew.aboard() == 2 and not game.run.launched and game.run.tick == 0 and game.salvage.throw_count == 0,
			"Retry retained prior crossing state at %d" % i)
		raw(KEY_W, true)
		raw(KEY_SPACE, true)
		for frame in 20: await physics_frame
		tap(KEY_X)
		for frame in 4: await physics_frame
		expect(game.run.tick >= 20 and game.salvage.throw_count == 1, "native crossing did not advance and spawn a salvage throw at %d" % i)
		raw(KEY_W, false)
		raw(KEY_SPACE, false)
		if i % 4 == 3:
			tap(KEY_P)
			expect(game.frozen and paused, "matched paused Retry control never entered pause at %d" % i)
		var old_ids: Array[int] = []
		var old_counts: Array[int] = [0, 0]
		collect(game.run, old_ids, old_counts)
		var old_run_id: int = game.run.get_instance_id()
		tap(KEY_R)
		expect(not paused and not game.frozen and game.run.get_instance_id() != old_run_id and game.run.hull.get_rid() != old_rid,
			"raw R did not resume with a new native crossing at %d" % i)
		await process_frame
		await process_frame
		await physics_frame
		var live_old_ids: Array[int] = []
		for id: int in old_ids:
			if is_instance_id_valid(id):
				live_old_ids.append(id)
		expect(live_old_ids.is_empty(), "Retry left detached crossing nodes live at %d: %s" % [i, live_old_ids])
		if i in [0,2,11,23]:
			print("RETRY SAMPLE ",i," pristine=",sample," old_nodes=",old_ids.size()," object_count=",Performance.get_monitor(Performance.OBJECT_COUNT),
				" static_bytes=",Performance.get_monitor(Performance.MEMORY_STATIC),
				" physics2d_active=",Performance.get_monitor(Performance.PHYSICS_2D_ACTIVE_OBJECTS))
	expect(not baseline.is_empty() and baseline[1] >= 21 and baseline[2] >= 20, "not a normal two-rider scene with native bodies and joints")
	print("RETRY SOAK checks=",checks," failures=",failure_count," cycles=",CYCLES," unique_hull_rids=",seen.size(),
		" settled_global_node_delta_max=",node_delta_max," baseline=",baseline)
	# Use the normal, qualified quit path so process lifetime noise is not the soak oracle.
	game._request_quit()
	if failure_count:
		push_error("RETRY SOAK FAILED")
