extends SceneTree
const Crossing := preload("res://scripts/inlet/crossing.gd")
const Sea := preload("res://scripts/inlet/swell.gd")
const Hull := preload("res://scripts/inlet/hull.gd")
func _initialize() -> void: run_matrix.call_deferred()

func sample(h: Hull, sea: Sea, pos: Vector2, angle: float, trim: float, legacy: bool) -> Vector3:
	h.bow_burial_trial = not legacy
	h.bow_trim_trial = not legacy
	h.bow_recovery_trial = not legacy
	h.position = pos
	h.rotation = angle
	h.linear_velocity = Vector2.ZERO
	h.angular_velocity = 0.0
	h.sail(sea, 1.0/60.0, 0.0, trim, false)
	return Vector3(h.bow_load, h.pad_lift_per_weight, h.nose_down_recovery)

func run_matrix() -> void:
	var total := 0
	var failed := 0
	for route in Sea.NAMES.size():
		for craft in Hull.MODELS.size():
			var r := Crossing.new()
			root.add_child(r)
			r.prepare(route, craft)
			var h := r.hull
			var sea := r.sea
			var wet := Vector2(700.0, sea.height(700.0)+26.0)
			var air := Vector2(700.0, wet.y-300.0)
			var defaults: bool = h.bow_burial_trial and h.bow_trim_trial and h.bow_recovery_trial
			var off := sample(h, sea, wet, 0.32, 1.0, true)
			var on := sample(h, sea, wet, 0.32, 1.0, false)
			var wheelie := sample(h, sea, wet, -0.83, 1.0, false)
			var neutral := sample(h, sea, wet, -0.83, 0.0, false)
			var flying := sample(h, sea, air, -0.83, 1.0, false)
			var checks := [defaults, on.x>0.5 and on.y>0.0 and on.y<off.y, wheelie.z>0.2, neutral.z==0.0, flying.z==0.0 and flying.x==0.0]
			if checks.has(false):
				print("FLEET FAIL ",route," ",craft," ",checks," ",off," ",on," ",wheelie)
				failed += 1
			total += 1
			r.free()
	print("FLEET ", total-failed, "/", total, " hull/course pairs passed")
	quit(int(failed>0))
