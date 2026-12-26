extends SceneTree
const Game := preload("res://breakwater.tscn")
var failures := 0
var checks := 0

func _initialize() -> void:
	main.call_deferred()

func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(why)

func main() -> void:
	var g: Variant = Game.instantiate()
	root.add_child(g)
	await process_frame
	for long_tow: bool in [false, true]:
		g._key(KEY_F12 if long_tow else KEY_F3)
		g.set_physics_process(false)
		var c: Variant = g.cargo_job
		var sea: Variant = g.run.sea
		var x: float = (c.berth_left + c.berth_right) * 0.5
		var crate: RigidBody2D = c.crate
		crate.freeze = true
		crate.position = Vector2(x, sea.height(x))
		c.picked = true
		# A live link is needed for the HUD branch; no forces or scores are injected.
		var link := PinJoint2D.new()
		c.add_child(link)
		c.link = link
		for i in 4: await physics_frame
		check(c._receiver_has_cargo(crate), "Native receiver sees the actual crate")
		c.secured_x = x - (449.0 if long_tow else 83.0)
		c.step(sea, 1, false)
		check(not c.unload_ready and c.status_text() == "TOW FARTHER INTO BERTH", "Don't advise release before the required tow distance")
		c.secured_x -= 2.0
		crate.rotation = 1.0
		c.step(sea, 2, false)
		check(not c.unload_ready and c.status_text() == "LET THE CRATE LEVEL OUT", "Don't advise release at a non-settling angle")
		crate.rotation = PI if long_tow else 0.0
		c.step(sea, 3, false)
		check(c.unload_ready and c.status_text().begins_with("E UNLOAD"), "Safe pose advises release; Lee Tow accepts the flipped broad face")
		check(c.outcome.is_empty() and c.settle_ticks == 0 and not c.loose, "Readiness does not award delivery or detach the crate")
		g._key(KEY_ESCAPE)
	print("CARGO_CUE_CHECKS ", checks, " failures ", failures)
	g.queue_free()
	await process_frame
	await process_frame
	quit(int(failures > 0))
