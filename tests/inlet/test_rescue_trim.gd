extends SceneTree

const Helm := preload("res://scripts/inlet/helm.gd")

func _initialize() -> void:
	var stock := Helm.new()
	var rescue := Helm.new()
	rescue.rescue_pitch_curve = true
	# No contacts: the old wet-line datum stays at the horizon.
	var dt := 1.0 / 60.0
	var failures := PackedStringArray()
	for angle in [35.0, 50.0, 59.0]:
		var pitch := deg_to_rad(angle)
		if not is_equal_approx(stock.input(1.0, pitch, 1.0, dt), rescue.input(1.0, pitch, 1.0, dt)):
			failures.append("unexpected mid-angle cap at %s deg" % angle)
	if rescue.input(1.0, 0.0, 1.0, dt) <= stock.input(1.0, 0.0, 1.0, dt):
		failures.append("missing low-angle boost")
	var old_85 := stock.input(1.0, deg_to_rad(85.0), 1.0, dt)
	var out_85 := rescue.input(1.0, deg_to_rad(85.0), 1.0, dt)
	var out_89 := rescue.input(1.0, deg_to_rad(89.0), 1.0, dt)
	if not (out_85 < old_85 * 0.4 and out_89 < out_85 and out_89 < 0.025):
		failures.append("insufficient upright wheelie suppression")
	if not is_equal_approx(out_89, -rescue.input(-1.0, deg_to_rad(-89.0), 1.0, dt)):
		failures.append("curve is not mirrored")
	if absf(rescue.input(-1.0, deg_to_rad(89.0), 1.0, dt)) < 0.75:
		failures.append("insufficient corrective authority")
	if rescue.input(0.0, deg_to_rad(89.0), 1.0, dt) != 0.0:
		failures.append("released stick must not auto-right")
	if failures.is_empty():
		print("rescue trim PASS: 35/50/59 preserved; outward %.4f/%.4f at 85/89 degrees" % [out_85, out_89])
	else:
		for failure in failures:
			push_error(failure)
	quit(0 if failures.is_empty() else 1)
