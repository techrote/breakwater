extends SceneTree

const Gibs := preload("res://scripts/inlet/outboard_gibs.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(pass_check: bool, message: String) -> void:
	if not pass_check:
		failures += 1
		push_error(message)

func _run() -> void:
	var gibs := Gibs.new()
	root.add_child(gibs)
	var event := {"rider": 0, "point": Vector2(10, 20), "relative_speed": 80.0,
		"motor_velocity": Vector2(60, 0), "rider_velocity": Vector2(-20, 0), "tick": 3}
	gibs.enabled = false
	gibs.burst(event)
	_check(gibs.flecks.is_empty(), "Disabled burst should leave no flecks")
	gibs.enabled = true
	gibs.burst(event)
	gibs.burst(event)
	_check(gibs.flecks.size() == 12, "Replay of same rider event should not duplicate effects")
	var chunks := gibs.flecks.filter(func(f: Dictionary) -> bool: return bool(f["chunk"]))
	_check(chunks.size()==4 and chunks.all(func(f: Dictionary) -> bool: return int(f["size"])>=5 and float(f["life"])>=0.66),
		"Four readable chunks stay on screen longer without raising the event budget")
	event["rider"] = 1
	gibs.burst(event)
	_check(gibs.flecks.size() == 24, "Both riders should fit inside cap")
	event["rider"] = 2
	gibs.burst(event)
	_check(gibs.flecks.size() == 24, "Hard cap must survive an extra rider event")
	_check(not gibs.is_class("CollisionObject2D") and gibs.get_child_count() == 0, "Effects must not add physics nodes")
	await process_frame
	await process_frame
	for i in range(60):
		gibs.tick(1.0 / 60.0)
	_check(gibs.flecks.is_empty(), "Flecks must expire")
	print("OUTBOARD GIBS ", "PASS" if failures == 0 else "FAIL")
	quit(failures)
