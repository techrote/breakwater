extends Node2D
## A single native crate. The joint moves it; the job never writes its transform after launch.
const LAYER := 512
const SPAWN_X := 270.0
const BERTH_LEFT := 398.0
const BERTH_RIGHT := 488.0
const BREAKWATER := 565.0
const LIMIT := 45 * 60
const SETTLE := 18
const PICK_RADIUS := 19.0
const PICK_SPEED := 47.0
const UNLOAD_SPEED := 37.0
const LEE_LEFT := 730.0
const LEE_RIGHT := 842.0
const LEE_BREAKWATER := 955.0
const LEE_TOW_LIMIT := 115.0
const BERTH_REHOOK_CATCHMENT := 62.0
const BERTH_REHOOK_DELAY := 12
var lee_tow := false
var spawn_x := SPAWN_X
var berth_left := BERTH_LEFT
var berth_right := BERTH_RIGHT
var breakwater := BREAKWATER
var peak_immersion_speed := 0.0
var _was_out := false
const G := 300.0
const AMBER := Color("ffc672")
const MINT := Color("91dfce")
var crate: RigidBody2D
var link: PinJoint2D
var berth_latch: PinJoint2D
var berth_receiver: Area2D
var ship: RigidBody2D
var cargo_id: RID
var picked := false
var loose := false
var adrift := false
var tow_breaks := 0
var spare_used := false
var berth_release_tick := -1
var berth_rehooks := 0
var berth_rehook_ready := false
var secured_x := 0.0
var settle_ticks := 0
var ready_to_pick := false
var hitch_side := 1
var ready_hitch_side := 1
var unload_ready := false
var _unload_wait := ""
var outcome := ""
var _sea: RefCounted
var _approach_tick := 0

class Crate extends RigidBody2D:
	func _draw() -> void:
		draw_rect(Rect2(-11,-8,22,16),Color("182325"))
		draw_rect(Rect2(-10,-7,20,14),Color("89613c"))
		draw_rect(Rect2(-9,-6,18,3),Color("ffc672"))
		draw_line(Vector2(-8,5),Vector2(8,-5),Color("d29b57"),2)
		draw_rect(Rect2(-10,-7,20,14),Color("20292b"),false,1.0)

func setup(hull: RigidBody2D, sea, exposed := false, second_stop := false) -> void:
	lee_tow = exposed
	if lee_tow:
		berth_left = LEE_LEFT
		berth_right = LEE_RIGHT
		breakwater = LEE_BREAKWATER
	if second_stop:
		spawn_x = 660.0
		berth_left = 810.0
		berth_right = 910.0
		breakwater = 990.0
	ship = hull
	_sea = sea
	crate = Crate.new()
	crate.position = Vector2(spawn_x,sea.height(spawn_x)+1.0)
	crate.mass = 9.0
	crate.gravity_scale = G / float(ProjectSettings.get_setting("physics/2d/default_gravity",980.0))
	crate.can_sleep = false
	crate.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	crate.linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	crate.angular_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	crate.linear_damp = 0.12
	crate.angular_damp = 0.65
	crate.collision_layer = LAYER
	crate.collision_mask = 1 | 2
	ship.collision_mask |= LAYER
	var solid := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(22,16)
	solid.shape = box
	crate.add_child(solid)
	add_child(crate)
	cargo_id = crate.get_rid()
	# This safety receiver sees native bodies, not visual markers or hull
	# distance. Keep the moving waterline and settle limits independent.
	berth_receiver = Area2D.new()
	berth_receiver.collision_layer = 0
	berth_receiver.collision_mask = LAYER
	var receiver_x := (berth_left + berth_right) * 0.5
	berth_receiver.position = Vector2(receiver_x, sea.height(receiver_x))
	var receiver_shape := CollisionShape2D.new()
	var shaft := RectangleShape2D.new()
	shaft.size = Vector2(berth_right - berth_left - 16.0, 64.0)
	receiver_shape.shape = shaft
	berth_receiver.add_child(receiver_shape)
	add_child(berth_receiver)
	z_index = 6

func _tow_point() -> Vector2:
	return _hitch_point(hitch_side)

func _hitch_point(side: int) -> Vector2:
	var end := 60.0*float(ship.beam)+15.0 if side>0 else -56.0*float(ship.beam)-15.0
	return ship.to_global(Vector2(end,7.0))

# Both actual action eligibility and the live approach meter use these
# same point-velocity and distance measurements. Ship COM speed alone
# is not the speed of a pitching bow or stern hitch.
func _hitch_measure(side: int) -> Dictionary:
	var point := _hitch_point(side)
	var arm := point - ship.position
	var at_hitch := ship.linear_velocity + ship.angular_velocity*Vector2(-arm.y,arm.x)
	var gap := point.distance_to(crate.position)
	var relative := (at_hitch-crate.linear_velocity).length()
	return {"side":side,"point":point,"gap":gap,"relative":relative,"ready":gap<=PICK_RADIUS and relative<=PICK_SPEED}

func _can_hitch(side: int) -> bool:
	return bool(_hitch_measure(side).ready)

# Read-only handling aid. The actual step still owns request eligibility
# and all joint actions. Keep bow priority, then a legal stern pickup,
# otherwise indicate the closest eligible hitch type.
func hitch_approach() -> Dictionary:
	if not is_instance_valid(crate) or not is_instance_valid(ship) or not cargo_id.is_valid() or crate.get_rid()!=cargo_id or not outcome.is_empty() or is_instance_valid(link) or is_instance_valid(berth_latch): return {}
	if picked and not adrift and not _recoverable_release(_approach_tick): return {}
	var bow := _hitch_measure(1)
	if not lee_tow or bool(bow.ready): return bow
	var stern := _hitch_measure(-1)
	if bool(stern.ready) or float(stern.gap)<float(bow.gap): return stern
	return bow

func _water(sea) -> void:
	for x in [-8.0,8.0]:
		var arm := Vector2(x,5.0).rotated(crate.rotation)
		var p := crate.position + arm
		var depth: float = p.y - sea.height(p.x)
		if depth <= 0.0: continue
		var v := crate.linear_velocity + Vector2(-arm.y,arm.x)*crate.angular_velocity
		var into: float = v.y - sea.velocity(p.x)
		var pressure := clampf(depth/6.0+0.035*into,0.0,4.0)
		crate.apply_force(crate.mass*Vector2(-0.78*v.x,-0.5*G*pressure),arm)
	if not picked:
		# Soft breakaway mooring, not freeze or teleport. Pickup removes tension.
		crate.apply_central_force(Vector2(clampf((spawn_x-crate.position.x)*32.0-crate.linear_velocity.x*6.0,-660.0,660.0),0.0))

func _level_enough() -> bool:
	# The lee contract hauls sealed freight: either broad face can rest
	# against the receiver, but a crate tumbling onto an edge cannot.
	var angle := wrapf(crate.rotation + PI*0.5, 0.0, PI) - PI*0.5 if lee_tow else crate.rotation
	return absf(angle) < 0.65

func _in_berth(sea) -> bool:
	var x := crate.position.x
	var dz: float = crate.position.y-sea.height(x)
	return x>=berth_left+8.0 and x<=berth_right-8.0 and absf(dz)<=15.0

func _receiver_has_cargo(body: RigidBody2D) -> bool:
	return (
		is_instance_valid(body) and cargo_id.is_valid() and body.get_rid() == cargo_id
		and is_instance_valid(berth_receiver) and berth_receiver.overlaps_body(body)
	)

func _settle_blocker(sea) -> String:
	if not _receiver_has_cargo(crate) or not _in_berth(sea): return "POSITION"
	if crate.linear_velocity.length() > UNLOAD_SPEED: return "SPEED"
	if crate.position.x < secured_x + (450.0 if lee_tow else 84.0): return "TOW"
	if not _level_enough(): return "ANGLE"
	return ""

func _release() -> void:
	if not is_instance_valid(link): return
	PhysicsServer2D.joint_clear(link.get_rid())
	link.queue_free()
	link = null
	loose = true
	settle_ticks = 0

func _catch_in_berth() -> void:
	var anchor := StaticBody2D.new()
	anchor.collision_layer = 0
	anchor.collision_mask = 0
	anchor.position = crate.position
	add_child(anchor)
	berth_latch = PinJoint2D.new()
	berth_latch.position = crate.position
	add_child(berth_latch)
	berth_latch.node_a = berth_latch.get_path_to(anchor)
	berth_latch.node_b = berth_latch.get_path_to(crate)

func release_for_exit() -> void:
	if is_instance_valid(link):
		PhysicsServer2D.joint_clear(link.get_rid())
	if is_instance_valid(berth_latch):
		PhysicsServer2D.joint_clear(berth_latch.get_rid())

func _can_rescue_berth_release(sea) -> bool:
	return lee_tow and berth_rehooks==0 and _receiver_has_cargo(crate) and _in_berth(sea) and crate.position.x>=secured_x+450.0

func _recoverable_release(tick: int) -> bool:
	return loose and berth_release_tick>=0 and tick-berth_release_tick>=BERTH_REHOOK_DELAY and berth_rehooks==0 and settle_ticks==0 and not _unload_wait.is_empty()

# A second authored freight body is present from launch, but no secure
# action or outcome is admitted until the first receiver has custody.
func idle_step(sea) -> void:
	_water(sea)
	queue_redraw()


func custody_valid(sea) -> bool:
	return outcome == "CARGO DELIVERED" and is_instance_valid(berth_latch) and crate.get_rid()==cargo_id and _receiver_has_cargo(crate) and _in_berth(sea)


# The second leg passes the first docked load in the pier's adjacent
# lane (the side-on world has no lateral navigation). Only this one
# already secured hull/crate pair is exempt; receiver and body remain live.
func berth_lane_clearance(sea) -> bool:
	if not custody_valid(sea): return false
	crate.add_collision_exception_with(ship)
	ship.add_collision_exception_with(crate)
	return true


func step(sea, tick: int, request: bool) -> bool:
	_approach_tick = tick
	_water(sea)
	if not outcome.is_empty(): return false
	var original := crate.get_rid() == cargo_id and cargo_id.is_valid()
	var within_reach := original and _can_hitch(1)
	ready_hitch_side = 1
	if original and lee_tow and not within_reach and _can_hitch(-1):
		within_reach = true
		ready_hitch_side = -1
	_unload_wait = _settle_blocker(sea) if picked else "POSITION"
	berth_rehook_ready = within_reach and _recoverable_release(tick)
	ready_to_pick = within_reach and (not picked or adrift or berth_rehook_ready)
	unload_ready = is_instance_valid(link) and _unload_wait.is_empty()
	if lee_tow and is_instance_valid(link):
		# Measure the same physical crate meeting the moving surface. A
		# hard downward re-entry can tear the tow off before reaching the lee.
		var sample_x := crate.position.x
		var depth: float = crate.position.y + 5.0 - sea.height(sample_x)
		if _was_out and depth >= 0.0:
			var immersion: float = crate.linear_velocity.y - sea.velocity(sample_x)
			peak_immersion_speed = maxf(peak_immersion_speed, immersion)
			if immersion > LEE_TOW_LIMIT:
				_release()
				tow_breaks += 1
				if spare_used:
					outcome = "SPARE LINE PARTED"
				else:
					# The original crate keeps moving. A parted line is not an unload.
					adrift = true
					loose = false
				queue_redraw()
				return true
		_was_out = depth < 0.0
	var changed := false
	if request and is_instance_valid(link):
		berth_release_tick = tick if _can_rescue_berth_release(sea) else -1
		_release()
		changed = true
	elif request and ready_to_pick:
		hitch_side = ready_hitch_side
		link = PinJoint2D.new()
		link.position = crate.position
		link.disable_collision = true
		add_child(link)
		link.node_a = link.get_path_to(ship)
		link.node_b = link.get_path_to(crate)
		if adrift:
			spare_used = true
			adrift = false
			_was_out = crate.position.y + 5.0 < sea.height(crate.position.x)
		elif berth_rehook_ready:
			berth_rehooks += 1
			berth_release_tick = -1
			berth_rehook_ready = false
			loose = false
			_was_out = crate.position.y + 5.0 < sea.height(crate.position.x)
		else:
			secured_x = crate.position.x
		picked = true
		changed = true
	if loose and not changed:
		# Off-berth or high-speed dumps do not magically gain custody. The
		# free, same native body must actually remain in the marked water.
		if _unload_wait.is_empty():
			settle_ticks += 1
			if settle_ticks>=SETTLE:
				_catch_in_berth()
				outcome = "CARGO DELIVERED"
		else:
			settle_ticks = 0
			var drift_limit := BERTH_REHOOK_CATCHMENT if berth_release_tick>=0 else 24.0
			if crate.position.x < berth_left-18.0 or crate.position.x > berth_right+drift_limit or crate.position.y > 360:
				outcome = "CARGO LOST"
	if outcome.is_empty() and adrift and (crate.position.y>360.0 or crate.position.x>berth_right+24.0):
		outcome = "TOW LINE PARTED"
	if outcome.is_empty() and (ship.position.x>breakwater or tick>=LIMIT):
		outcome = "TOW LINE PARTED" if adrift else ("BERTH MISSED" if picked else "CRATE NOT RECOVERED")
	queue_redraw()
	return changed

func status_text(action := "E", precision := "CTRL") -> String:
	if adrift:
		if ready_to_pick and ready_hitch_side<0: return "STERN SPARE / %s SECURE"%action
		return "LINE PARTED / %s USE SPARE"%action if ready_to_pick else "LINE PARTED / MATCH CRATE SPEED"
	if is_instance_valid(link):
		if _unload_wait == "TOW": return "TOW FARTHER INTO BERTH"
		if _unload_wait == "ANGLE": return "LET THE CRATE LEVEL OUT"
	if lee_tow and is_instance_valid(link):
		var x := crate.position.x
		if x>=310.0 and x<365.0:
			return "AMBER AHEAD / %s EASE OFF"%precision
		if x>=365.0 and x<680.0:
			return "ROUGH WATER / %s SLOW TOW"%precision
	if lee_tow and is_instance_valid(link) and crate.position.x>=680.0 and not unload_ready:
		return "LEE BERTH / START BRAKING"
	if is_instance_valid(link):
		return "%s UNLOAD / HOLD IT IN BERTH"%action if unload_ready else ("SLOW CRATE IN BERTH" if crate.position.x>=berth_left else "CARRY TO THE TWIN POSTS")
	if is_instance_valid(berth_latch): return "CARGO SECURED"
	if loose:
		if settle_ticks>0: return "BERTH HOLD %02d/%02d" % [settle_ticks,SETTLE]
		if berth_rehook_ready: return "%s REHOOK THE BERTH CRATE"%action
		if berth_release_tick>=0: return "DRIFTING / MATCH CRATE SPEED"
		return "CRATE LOOSE / WATCH THE POSTS"
	if ready_to_pick and ready_hitch_side<0: return "%s SECURE STERN HITCH"%action
	if lee_tow and not picked and ship.position.x>crate.position.x+24.0:
		return "CRATE ASTERN / REVERSE AND MATCH"
	return "%s SECURE CRATE"%action if ready_to_pick else "APPROACH AMBER CRATE SLOWLY"

func _draw() -> void:
	if not is_instance_valid(crate): return
	# Crate is marked at its actual position; berth posts are fixed in x.
	var cp := crate.position
	var p := cp+Vector2(0,-21)
	draw_polyline(PackedVector2Array([p+Vector2(-5,0),p+Vector2(0,5),p+Vector2(5,0),p+Vector2(0,-5),p+Vector2(-5,0)]),MINT if (adrift and ready_to_pick) or berth_rehook_ready else (Color("ed8b70") if adrift else AMBER),1.0)
	if adrift:
		draw_line(p+Vector2(-9,0),p+Vector2(-16,0),Color("ed8b70"),2.0)
		draw_line(p+Vector2(9,0),p+Vector2(16,0),Color("ed8b70"),2.0)
	if berth_release_tick>=0 and loose and settle_ticks==0:
		var tether := _tow_point().lerp(cp,0.70)
		if tether.distance_to(_tow_point())>3.0:
			draw_dashed_line(_tow_point(),tether,MINT if berth_rehook_ready else AMBER,1.0,3.0)
	if is_instance_valid(berth_latch):
		draw_line(cp,Vector2(cp.x,_sea.height(cp.x)-7.0),MINT,1.0)
	if is_instance_valid(link):
		draw_line(_tow_point()-ship.transform.x*float(hitch_side)*14.0,cp,AMBER,1.5)
	# Show the currently measured hitch as a small cross near the crate;
	# no preview line through a distant scene and no aim assistance.
	var approach := hitch_approach()
	if not approach.is_empty() and float(approach.gap)<=PICK_RADIUS*3.0 and int(approach.side)>0:
		var bow: Vector2 = approach.point
		var tint := MINT if bool(approach.ready) else AMBER
		draw_line(bow-Vector2(0,4),bow+Vector2(0,4),tint,1.0)
		draw_line(bow-Vector2(4,0),bow+Vector2(4,0),tint,1.0)
	if lee_tow and (not picked or adrift or berth_rehook_ready):
		var stern := _hitch_point(-1)
		var hue := MINT if ready_to_pick and ready_hitch_side<0 else AMBER.darkened(0.24)
		draw_line(stern-Vector2(0,4),stern+Vector2(0,4),hue,1.0)
		draw_line(stern-Vector2(4,0),stern+Vector2(4,0),hue,1.0)
	if lee_tow:
		for gate_x in [370.0, 675.0]:
			var gy: float = _sea.height(gate_x)
			draw_line(Vector2(gate_x,gy-22),Vector2(gate_x,gy),AMBER,1.5)
			draw_colored_polygon(PackedVector2Array([Vector2(gate_x,gy-23),Vector2(gate_x+10,gy-20),Vector2(gate_x,gy-17)]),AMBER)
	for x in [berth_left,berth_right]:
		var y: float = _sea.height(x)
		var v := Vector2(x,y)
		draw_line(v+Vector2(0,-34 if lee_tow else -27),v+Vector2(0,4),MINT,2.0)
		var inward := 9.0 if x==berth_left else -9.0
		var lip := -32.0 if lee_tow else -25.0
		draw_line(v+Vector2(0,lip),v+Vector2(inward,lip),MINT,2.0)
		draw_line(v+Vector2(-4,3),v+Vector2(4,3),MINT,1.0)
	# This is the live receiver dwell, not a hull-position objective meter.
	if loose and settle_ticks>0:
		var x := (berth_left+berth_right)*0.5
		var at := Vector2(x-17.0,_sea.height(x)-43.0)
		var fill := Vector2(32.0*clampf(float(settle_ticks)/SETTLE,0.0,1.0),3.0)
		draw_rect(Rect2(at,Vector2(34,5)),Color("182325"))
		draw_rect(Rect2(at+Vector2(1,1),fill),MINT if is_instance_valid(berth_latch) else AMBER)
