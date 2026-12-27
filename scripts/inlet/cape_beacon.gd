extends Node2D
## Native contact pickup; the sensor never pushes or steers the hull.
const POSITION := Vector2(1498, 192)
const RADIUS := 12.0
var sensor: Area2D
var pickup_tick := -1
var bank_tick := -1
var hold_ticks := 0
var hold_origin := 0.0

func _ready() -> void:
	position=POSITION
	z_index=4
	sensor=Area2D.new()
	sensor.collision_layer=0
	sensor.collision_mask=1
	sensor.monitorable=false
	var body:=CollisionShape2D.new()
	var disc:=CircleShape2D.new()
	disc.radius=RADIUS
	body.shape=disc
	sensor.add_child(body)
	add_child(sensor)

func step(run: Node, ignition_x: float, launch_begin: float, launch_end: float) -> void:
	if run.crew.aboard()!=2 or bank_tick>=0 or not run.done.is_empty(): return
	var hull: RigidBody2D=run.hull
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

func _draw() -> void:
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
