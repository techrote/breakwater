extends SceneTree
const Game := preload("res://breakwater.tscn")
const CYCLES := 80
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
	var seen := {}
	var baselines := {}
	var dock_baseline := -1
	for i in CYCLES:
		var mode := i % 4
		var key: Key = [KEY_ENTER, KEY_T, KEY_Y, KEY_O][mode]
		tap(key)
		await physics_frame
		var ids: Array[int] = []
		var counts: Array[int] = [0, 0]
		collect(game.run, ids, counts)
		var rid: RID = game.run.hull.get_rid()
		expect(not game.menu and game.run.crew.aboard() == (4 if mode == 1 else 2), "wrong mode/crew %d" % i)
		expect(rid.is_valid() and not seen.has(rid), "reused native hull RID")
		seen[rid] = true
		if baselines.has(mode):
			expect(baselines[mode] == counts, "native body/joint counts drifted")
		else:
			baselines[mode] = counts.duplicate()
		var x0: float = game.run.hull.position.x
		raw(KEY_W, true)
		raw(KEY_SPACE, true)
		for frame in 80: await physics_frame
		raw(KEY_W, false)
		raw(KEY_SPACE, false)
		expect(game.run.tick >= 75 and absf(game.run.hull.position.x - x0) > 10, "crossing did not progress %d" % i)
		var old_nodes: Array[int] = []
		var after: Array[int] = [0, 0]
		collect(game.run, old_nodes, after)
		tap(KEY_ESCAPE)
		await process_frame
		await process_frame
		await physics_frame
		expect(game.menu and not game.outer_bar_run and not game.heavy_crew_run and not game.dive_survey_run, "ordinary dock not restored")
		var survivors := 0
		for id in old_nodes:
			survivors += int(is_instance_id_valid(id))
		expect(survivors == 0, "retired crossing still live")
		var dock_count := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		if i == 3: dock_baseline = dock_count
		if i >= 3: expect(dock_count == dock_baseline, "settled dock node count drifted")
		print("MIXED ", i, " mode=", mode, " bodies/joints=", counts, " old=", old_nodes.size(), " survivors=", survivors, " dock=", dock_count, " elapsed_ms=", Time.get_ticks_msec(), " static_bytes=", Performance.get_monitor(Performance.MEMORY_STATIC))
	print("MIXED SOAK checks=", checks, " failures=", failure_count," unique_hulls=", seen.size())
	game._request_quit()

