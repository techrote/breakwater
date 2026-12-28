extends Node2D

# Optional sampler buoy: its native receiver follows the seawater where
# the original Rapier payload splashed. Its float rides the local swell on a short tether.
const PICKUP_SPEED := 105.0
const BUOY_RADIUS := 16.0
const TETHER_REACH := 32.0
const FLOAT_DT := 1.0 / 60.0
const NET_POLE_LENGTH := 60.0
const NET_RADIUS := 9.0
const NET_SPEED := 84.0
const NET_RELATIVE_SPEED := 70.0
const NET_DWELL := 15
var splash: Dictionary = {}
var pickup_tick := -1
var pickup_speed := 0.0
var rushed := false
var float_x := 0.0
var float_speed := 0.0
var receiver: Area2D
var boat_rid := RID()
var pickup_method := ""
var net_out := false
var net_dwell := 0
var net_anchor := Vector2.ZERO
var net_tip := Vector2.ZERO
var net_touch := false
var net_hull_touch := false

func toggle_net() -> void:
	if pickup_tick>=0: return
	net_out=not net_out
	net_dwell=0
	net_touch=false
	net_hull_touch=false
	queue_redraw()

func _pick(run:Node,speed:float,method:String) -> void:
	pickup_tick=run.tick
	pickup_speed=speed
	pickup_method=method

func step(run: Node) -> void:
	if splash.is_empty() and not run.hazards.sample_water_receipt.is_empty() and run.done.is_empty():
		splash=run.hazards.sample_water_receipt.duplicate()
		boat_rid=run.hull.get_rid()
		float_x=float(splash.x)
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
	# The local slope slides an unpowered float downhill. The spring and
	# damping represent its short mooring line; bounds remain tied to the receipt.
	var origin := float(splash.x)
	var slope := float(run.sea.height(float_x+6.0)-run.sea.height(float_x-6.0))/12.0
	float_speed += (clampf(slope,-1.25,1.25)*850.0-(float_x-origin)*3.8-float_speed*2.2)*FLOAT_DT
	var next_x := float_x+float_speed*FLOAT_DT
	float_x=clampf(next_x,origin-TETHER_REACH,origin+TETHER_REACH)
	if next_x!=float_x: float_speed=0.0
	receiver.position=Vector2(float_x,run.sea.height(float_x)-2.0)
	if net_out and run.hull.get_rid()==boat_rid:
		var hull: RigidBody2D = run.hull
		var bow := 60.0*float(run.hull.beam)
		net_anchor=hull.to_global(Vector2(bow,-7.0))
		var reach_x := hull.to_global(Vector2(bow+NET_POLE_LENGTH,-7.0)).x
		net_tip=Vector2(reach_x,float(run.sea.height(reach_x))-2.0)
		net_touch=net_tip.distance_squared_to(receiver.position)<=pow(NET_RADIUS+BUOY_RADIUS,2.0)
		var speed := hull.linear_velocity.length()
		var relative := absf(hull.linear_velocity.x-float_speed)
		# Deploying opts into the bow-net line. An astern pass cannot auto-pick
		# while the net is out; the mesh must stay with the actual moving float.
		net_hull_touch=receiver.overlaps_body(hull)
		var ready: bool = net_touch and not net_hull_touch and run.braced and run.hull.stern_supported \
			and run.hull.wet>=.12 and speed<=NET_SPEED and relative<=NET_RELATIVE_SPEED \
			and hull.linear_velocity.x>=-3.0 and float_x>net_anchor.x
		net_dwell=net_dwell+1 if ready else 0
		if net_dwell>=NET_DWELL: _pick(run,speed,"bow-net")
	elif receiver.overlaps_body(run.hull) and run.hull.get_rid()==boat_rid:
		var speed := float(run.hull.linear_velocity.length())
		rushed=rushed or speed>PICKUP_SPEED
		if run.braced and speed<=PICKUP_SPEED and run.hull.stern_supported and run.hull.wet>=.12:
			_pick(run,speed,"alongside")
	queue_redraw()

func cue(run: Node, use_key: String = "E") -> String:
	if pickup_tick>=0: return "SAMPLE ABOARD / BOTH HOME"
	if not run.hazards.last_acid_contact.is_empty(): return "DROP HIT / SAMPLE LOST"
	if splash.is_empty(): return "NET STAGED / KEEP DROP OFF HULL" if net_out else "STAY BRACED / KEEP DROP OFF HULL"
	if net_out:
		if net_dwell>0: return "NET CONTACT %02d/%02d / HOLD" % [net_dwell,NET_DWELL]
		if net_hull_touch: return "TOO CLOSE / EASE ASTERN"
		if net_touch: return "NET TOUCH / EASE + BRACE"
		return "NET AHEAD / CREEP + BRACE" if float_x>net_anchor.x else "NET OUT / GET WEST OF FLOAT"
	var offset := float_x-float(run.hull.position.x)
	if absf(offset)<95.0 and rushed: return "TOO FAST / EASE INTO SAMPLER"
	return "SAMPLER ASTERN / "+use_key+" NET" if offset < -32.0 else "EASE + BRACE / "+use_key+" BOW NET"

func result(run: Node) -> String:
	if run.done!="HOME": return run.done
	if run.crew.aboard()!=2: return "CREW SHORT"
	if pickup_tick>=0: return "SAMPLE DELIVERED"
	return "DROP HIT / NO SAMPLE" if not run.hazards.last_acid_contact.is_empty() else "SAMPLE MISSED"

func _draw() -> void:
	if not is_instance_valid(receiver) or pickup_tick>=0: return
	var p := receiver.position
	if net_out:
		var hue := Color("94ffd3") if net_dwell>0 else Color("a2dfec")
		draw_line(net_anchor,net_tip,hue,2.0,true)
		draw_arc(net_tip,NET_RADIUS,0,TAU,20,hue,2.0,true)
		draw_line(net_tip-Vector2(NET_RADIUS,0),net_tip+Vector2(NET_RADIUS,0),hue,1.0,true)
		draw_line(net_tip-Vector2(0,NET_RADIUS),net_tip+Vector2(0,NET_RADIUS),hue,1.0,true)
		if net_dwell>0:
			draw_arc(net_tip,12.0,-PI/2.0,-PI/2.0+TAU*float(net_dwell)/NET_DWELL,16,hue,2.0,true)
	var ink := Color("17252a")
	var amber := Color("ffc672")
	draw_line(p+Vector2(0,5),Vector2(float(splash.x),p.y+24),Color("775c41"),2.0,true)
	draw_line(p+Vector2(0,5),p-Vector2(0,33),ink,7.0)
	draw_line(p+Vector2(0,4),p-Vector2(0,33),amber,2.0)
	draw_circle(p+Vector2(0,-30),9.0,ink)
	draw_arc(p+Vector2(0,-30),7.0,0.0,TAU,22,amber,2.0,true)
	draw_colored_polygon(PackedVector2Array([p+Vector2(-14,1),p+Vector2(-9,6),p+Vector2(9,6),p+Vector2(14,1)]),amber)
	draw_line(p+Vector2(-24,0),p+Vector2(-14,0),amber,2.0)
	draw_line(p+Vector2(14,0),p+Vector2(24,0),amber,2.0)
