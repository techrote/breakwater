extends Node2D
## Native contact pickup; the sensor never pushes or steers the hull.
const POSITION := Vector2(1498, 192)
const RADIUS := 12.0
const RECOVERY_X := 2360.0
const RECOVERY_LEAD := 2050.0
const RECOVERY_RADIUS := 13.0
const RECOVERY_SPEED := 185.0
const SPARE_X := 2780.0
const SPARE_LEAD := 2390.0
const SPARE_SPEED := 155.0
var sensor: Area2D
var recovery: Area2D
var spare: Area2D
var using_spare := false
var spare_recovered := false
var spare_contact := false
var recovery_tick := -1
var recovery_speed := 0.0
var recovery_contact := false
var pickup_tick := -1
var air_miss_tick := -1
var bank_tick := -1
var hold_ticks := 0
var hold_origin := 0.0

func _ready() -> void:
	position=POSITION
	z_index=4
	sensor=_pickup_area(RADIUS)
	recovery=_pickup_area(RECOVERY_RADIUS)
	recovery.position=Vector2(RECOVERY_X-POSITION.x,48.0)
	spare=_pickup_area(13.0)
	spare.position=Vector2(SPARE_X-POSITION.x,48.0)

func _pickup_area(radius: float) -> Area2D:
	var area:=Area2D.new()
	area.collision_layer=0
	area.collision_mask=1
	area.monitorable=false
	var body:=CollisionShape2D.new()
	var disc:=CircleShape2D.new()
	disc.radius=radius
	body.shape=disc
	area.add_child(body)
	add_child(area)
	return area

func float_available() -> bool:
	return recovery_tick<0 and bank_tick<0 and (pickup_tick<0 or air_miss_tick>=0)

func recovery_cue(run: Node) -> String:
	if recovery_tick>=0: return "SPARE ABOARD / BOTH HOME" if spare_recovered else "FLOAT ABOARD / BOTH HOME"
	if not float_available() or run.hull.position.x<RECOVERY_LEAD: return ""
	if using_spare:
		if run.hull.position.x>SPARE_X+55.0: return "FLOATS MISSED / HEAD HOME"
		if spare_contact: return "SPARE PASSED FAST / EASE EARLIER"
		return "SPARE FLOAT AHEAD / EASE + BRACE"
	if recovery_contact: return "TOO FAST / EASE AND BRACE"
	return "LANDING MISSED / AMBER FLOAT" if air_miss_tick>=0 else "AMBER FLOAT / EASE + BRACE"

func _step_recovery(run: Node, hull: RigidBody2D) -> void:
	recovery.position.y=run.sea.height(RECOVERY_X)-POSITION.y-2.0
	spare.position.y=run.sea.height(SPARE_X)-POSITION.y-2.0
	queue_redraw()
	if not float_available(): return
	using_spare=using_spare or hull.position.x>SPARE_LEAD
	var contact:=recovery.overlaps_body(hull)
	var spare_touch:=using_spare and spare.overlaps_body(hull)
	var supported: bool=hull.get("stern_supported") and hull.get("wet")>=0.12
	var speed:=hull.linear_velocity.length()
	recovery_contact=contact and speed>RECOVERY_SPEED
	spare_contact=spare_touch and speed>SPARE_SPEED
	if not (supported and run.braced and absf(hull.rotation)<0.42): return
	if (contact and speed<=RECOVERY_SPEED) or (spare_touch and speed<=SPARE_SPEED):
		spare_recovered=not contact and spare_touch
		recovery_speed=speed
		recovery_tick=run.tick

func step(run: Node, ignition_x: float, launch_begin: float, launch_end: float) -> void:
	if run.crew.aboard()!=2 or not run.done.is_empty(): return
	var hull: RigidBody2D=run.hull
	# The surface section is a real fallback even after a catch went wrong.
	# Keep the original pickup receipt but don't let an aborted air route
	# bank on a later incidental wet stretch.
	if pickup_tick>=0 and bank_tick<0 and air_miss_tick<0 and hull.position.x>=RECOVERY_LEAD:
		air_miss_tick=run.tick
		hold_ticks=0
	_step_recovery(run,hull)
	if bank_tick>=0 or recovery_tick>=0 or air_miss_tick>=0: return
	if hull.get("stern_boost_count")!=1 or ignition_x<launch_begin or ignition_x>launch_end: return
	if pickup_tick<0 and sensor.overlaps_body(hull) and not hull.get("stern_supported") and hull.get("wet")<0.12 and hull.get("air_time")>=0.08:
		pickup_tick=run.tick
		queue_redraw()
	if pickup_tick<0 or run.tick<=pickup_tick: return
	var supported: bool=run.braced and hull.get("stern_supported") and hull.get("wet")>=0.12 and absf(hull.rotation)<0.42 and hull.linear_velocity.x>12.0
	if not supported:
		hold_ticks=0
		return
	if hold_ticks==0:hold_origin=hull.position.x
	hold_ticks+=1
	if hold_ticks>=12 and hull.position.x-hold_origin>=12.0:
		bank_tick=run.tick

func _float(p: Vector2, buoy_tint: Color, two_flags: bool) -> void:
	var wire_tint:=Color("b0c9ca")
	draw_line(p+Vector2(0,-5),p+Vector2(0,-23),wire_tint,1.5)
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-24),p+Vector2(12,-21),p+Vector2(0,-15)]),buoy_tint)
	if two_flags:
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-16),p+Vector2(-11,-13),p+Vector2(0,-8)]),buoy_tint)
	draw_colored_polygon(PackedVector2Array([p+Vector2(-11,-5),p+Vector2(11,-5),p+Vector2(7,5),p+Vector2(-7,5)]),Color("503f32"))
	draw_line(p+Vector2(-8,0),p+Vector2(8,0),buoy_tint,2.5)
	draw_circle(p+Vector2(0,-7),3.5,Color("fff1be"))

func _draw() -> void:
	if float_available():
		_float(recovery.position,Color("ffc372"),false)
		if using_spare: _float(spare.position,Color("8adbe0"),true)
	var wire:=Color("889fa8")
	draw_line(Vector2(-18,-34),Vector2(18,-34),wire,2)
	draw_line(Vector2(-10,-34),Vector2(0,-14),wire,1)
	draw_line(Vector2(10,-34),Vector2(0,-14),wire,1)
	if pickup_tick>=0:
		draw_circle(Vector2(0,-13),2.5,Color("ddad59"))
		return
	var glow:=Color("83f2ce")
	draw_arc(Vector2.ZERO,RADIUS,0.0,TAU,24,glow,1.8)
	draw_colored_polygon(PackedVector2Array([Vector2(-8,0),Vector2(0,-8),Vector2(8,0),Vector2(0,8)]),Color("224354"))
	draw_rect(Rect2(-2,-4,4,8),glow)
	draw_rect(Rect2(-4,-2,8,4),glow)
