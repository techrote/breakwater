extends RefCounted

# Standalone unranked objective; this reads the boat and sea but never steers,
# edits terrain, changes crew, or touches the crossing's own records.
const MIN_SUBMERGENCE := 0.5
const EDGE_SAMPLE_SPACING := 6.0
const RECOVERY_TICKS := 15
const RECOVERY_DISTANCE := 20.0
const RECOVERY_MAX_PITCH := PI / 9.0
const RECOVERY_MIN_WET := 0.12
const RECOVERY_MIN_VX := 15.0

var first_x := 232.0
var second_x := 256.0
var mark_count := 0
var lost_first_mark := ""
var completed := false
var recovery_ticks := 0
var recovery_distance := 0.0
var full_depth := -INF
var _last_x := 0.0
var _have_last := false
var _last_submerged := false
var _recovery_start := 0.0
var _solid: CollisionPolygon2D

func setup(mark_a: float, mark_b: float) -> void:
	assert(mark_a < mark_b, "Underkeel markers must be in forward order")
	first_x = mark_a
	second_x = mark_b
	mark_count = 0
	lost_first_mark = ""
	completed = false
	recovery_ticks = 0
	recovery_distance = 0.0
	full_depth = -INF
	_last_x = 0.0
	_have_last = false
	_last_submerged = false
	_recovery_start = 0.0
	_solid = null

func phase_text() -> String:
	if completed:
		return "SURVEY COMPLETE"
	if mark_count == 2:
		return "SURFACE UPRIGHT"
	if mark_count == 1:
		return "STAY UNDER / MARK 2"
	return "DIVE / MARK 1"

func step(hull: RigidBody2D, sea, _dt := 1.0 / 60.0) -> void:
	if completed:
		return
	var x := hull.global_position.x
	full_depth = _measure_polygon(hull, sea)
	var submerged := full_depth >= MIN_SUBMERGENCE
	if mark_count < 2:
		if not submerged or (mark_count == 1 and x < first_x):
			# A shallow breach or backing out spoils a partial survey. There
			# is deliberately no partial-credit route across two dives.
			if mark_count == 1:
				lost_first_mark = "SURFACED" if not submerged else "BACKED OUT"
			mark_count = 0
		if _have_last and _last_submerged and submerged and x > _last_x:
			if mark_count == 0 and _last_x < first_x and x >= first_x:
				mark_count = 1
			elif mark_count == 1 and _last_x < second_x and x >= second_x:
				mark_count = 2
				lost_first_mark = ""
	if mark_count == 2:
		var pitch := absf(wrapf(hull.global_rotation, -PI, PI))
		var recovered := is_finite(full_depth) and full_depth <= -MIN_SUBMERGENCE and float(hull.get("wet")) >= RECOVERY_MIN_WET and bool(hull.get("stern_supported"))
		recovered = recovered and x >= second_x and pitch <= RECOVERY_MAX_PITCH and hull.linear_velocity.x >= RECOVERY_MIN_VX
		if recovered and _have_last and x > _last_x:
			if recovery_ticks == 0:
				_recovery_start = x
			recovery_ticks += 1
			recovery_distance = x - _recovery_start
			completed = recovery_ticks >= RECOVERY_TICKS and recovery_distance >= RECOVERY_DISTANCE
		else:
			recovery_ticks = 0
			recovery_distance = 0.0
	_last_x = x
	_have_last = true
	_last_submerged = submerged

func _measure_polygon(hull: RigidBody2D, sea) -> float:
	if not is_instance_valid(_solid) or _solid.get_parent() != hull:
		_solid = null
		for child in hull.get_children():
			if child is CollisionPolygon2D and not child.disabled and child.polygon.size() >= 3:
				_solid = child
				break
	if not is_instance_valid(_solid) or _solid.disabled:
		return -INF
	var shape := _solid.polygon
	var minimum := INF
	for i in range(shape.size()):
		var a := _solid.to_global(shape[i])
		var b := _solid.to_global(shape[(i + 1) % shape.size()])
		var splits := maxi(1, ceili(a.distance_to(b) / EDGE_SAMPLE_SPACING))
		for n in range(splits):
			var point := a.lerp(b, float(n) / splits)
			minimum = minf(minimum, point.y - float(sea.height(point.x)))
	return minimum
