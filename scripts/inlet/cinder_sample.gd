extends Node2D

# Optional sampler buoy: its native receiver follows the seawater where
# the original Rapier payload splashed. Neither receiver nor marks steer.
const PICKUP_SPEED := 105.0
const BUOY_RADIUS := 16.0
var splash: Dictionary = {}
var pickup_tick := -1
var pickup_speed := 0.0
var rushed := false
var receiver: Area2D
var boat_rid := RID()

func step(run: Node) -> void:
	if splash.is_empty() and not run.hazards.sample_water_receipt.is_empty() and run.done.is_empty():
		splash=run.hazards.sample_water_receipt.duplicate()
		boat_rid=run.hull.get_rid()
		receiver=Area2D.new()
		receiver.collision_layer=0
		receiver.collision_mask=1
		receiver.monitorable=false
		var shape := CollisionShape2D.new()
		var disc := CircleShape2D.new()
		disc.radius=BUOY_RADIUS
		shape.shape=disc
		receiver.add_child(shape)
		add_child(receiver)
	if not is_instance_valid(receiver) or pickup_tick>=0 or not run.done.is_empty(): return
	var x := float(splash.x)
	receiver.position=Vector2(x,run.sea.height(x)-2.0)
	if receiver.overlaps_body(run.hull) and run.hull.get_rid()==boat_rid:
		var speed := float(run.hull.linear_velocity.length())
		rushed=rushed or speed>PICKUP_SPEED
		if run.braced and speed<=PICKUP_SPEED and run.hull.stern_supported and run.hull.wet>=.12:
			pickup_tick=run.tick
			pickup_speed=speed
	queue_redraw()

func cue(run: Node) -> String:
	if pickup_tick>=0: return "SAMPLE ABOARD / BOTH HOME"
	if not run.hazards.last_acid_contact.is_empty(): return "DROP HIT / SAMPLE LOST"
	if splash.is_empty(): return "STAY BRACED / KEEP DROP OFF HULL"
	var offset := float(splash.x)-float(run.hull.position.x)
	if absf(offset)<95.0 and rushed: return "TOO FAST / EASE INTO SAMPLER"
	return "SAMPLER ASTERN / EASE BACK" if offset < -32.0 else "AMBER SAMPLER / EASE + BRACE"

func result(run: Node) -> String:
	if run.done!="HOME": return run.done
	if run.crew.aboard()!=2: return "CREW SHORT"
	if pickup_tick>=0: return "SAMPLE DELIVERED"
	return "DROP HIT / NO SAMPLE" if not run.hazards.last_acid_contact.is_empty() else "SAMPLE MISSED"

func _draw() -> void:
	if not is_instance_valid(receiver) or pickup_tick>=0: return
	var p := receiver.position
	var ink := Color("17252a")
	var amber := Color("ffc672")
	draw_line(p+Vector2(0,5),p-Vector2(0,33),ink,7.0)
	draw_line(p+Vector2(0,4),p-Vector2(0,33),amber,2.0)
	draw_circle(p+Vector2(0,-30),9.0,ink)
	draw_arc(p+Vector2(0,-30),7.0,0.0,TAU,22,amber,2.0,true)
	draw_colored_polygon(PackedVector2Array([p+Vector2(-14,1),p+Vector2(-9,6),p+Vector2(9,6),p+Vector2(14,1)]),amber)
	draw_line(p+Vector2(-24,0),p+Vector2(-14,0),amber,2.0)
	draw_line(p+Vector2(14,0),p+Vector2(24,0),amber,2.0)
