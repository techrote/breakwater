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
var net_side := 0.0
var relay := false
var delivered: Array[Dictionary] = []
var spoiled: Array[int] = []
var lost: Array[int] = []
var dead_float := false
var lost_float := false
var receipt_tick := -1
var rupture_age := 18
var rupture_at := Vector2.ZERO
const RELAY_SAMPLES := 2
const RELAY_TETHER := 62.0
const RELAY_CURRENT := 36.0

func toggle_net() -> void:
	if pickup_tick>=0 and (not relay or delivered.size()>=RELAY_SAMPLES): return
	net_out=not net_out
	net_dwell=0
	net_touch=false
	net_hull_touch=false
	net_side=0.0
	queue_redraw()

func _pick(run:Node,speed:float,method:String) -> void:
	pickup_tick=run.tick
	pickup_speed=speed
	pickup_method=method
	if relay:
		delivered.append({"source":int(splash.source),"splash":int(splash.tick),"tick":run.tick,"speed":speed,"rid":splash.rid})

func step(run: Node) -> void:
	if relay and rupture_age<18:
		rupture_age+=1
		queue_redraw()
	var receipt: Dictionary=run.hazards.sample_water_receipt
	var replace: bool=splash.is_empty() or (relay and delivered.size()<RELAY_SAMPLES and (pickup_tick>=0 or dead_float or lost_float))
	if relay and not splash.is_empty() and pickup_tick<0 and not dead_float and not lost_float and run.hull.position.x-float_x>510.0:
		lost_float=true
		lost.append(int(splash.source))
		replace=true
	if replace and not receipt.is_empty() and run.done.is_empty() and int(receipt.tick)>receipt_tick:
		receipt_tick=int(receipt.tick)
		if is_instance_valid(receiver): receiver.queue_free()
		splash=receipt.duplicate()
		pickup_tick=-1
		net_dwell=0
		net_touch=false
		net_hull_touch=false
		net_side=0.0
		dead_float=false
		lost_float=false
		float_speed=0.0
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
	if not is_instance_valid(receiver) or pickup_tick>=0 or dead_float or lost_float or not run.done.is_empty(): return
	# The local slope slides an unpowered float downhill. The spring and
	# damping represent its short mooring line; bounds remain tied to the receipt.
	var origin := float(splash.x)
	var slope := float(run.sea.height(float_x+6.0)-run.sea.height(float_x-6.0))/12.0
	var spring := 2.1 if relay else 3.8
	var current := RELAY_CURRENT if relay else 0.0
	var tether := RELAY_TETHER if relay else TETHER_REACH
	float_speed += (clampf(slope,-1.25,1.25)*850.0-(float_x-origin)*spring-float_speed*2.2+current)*FLOAT_DT
	var next_x := float_x+float_speed*FLOAT_DT
	float_x=clampf(next_x,origin-tether,origin+tether)
	if next_x!=float_x: float_speed=0.0
	receiver.position=Vector2(float_x,run.sea.height(float_x)-2.0)
	if relay and receiver.overlaps_body(run.hull):
		# These floats rupture on a real hull contact. A later physical splash is a fresh attempt.
		spoiled.append(int(splash.source))
		dead_float=true
		rupture_at=receiver.position
		rupture_age=0
		net_dwell=0
		queue_redraw()
		return
	if net_out and run.hull.get_rid()==boat_rid:
		var hull: RigidBody2D = run.hull
		if net_side==0.0: net_side=-1.0 if relay and float_x<hull.position.x else 1.0
		var deck_end := (60.0 if net_side>0.0 else -56.0)*float(run.hull.beam)
		net_anchor=hull.to_global(Vector2(deck_end,-7.0))
		var reach_x := hull.to_global(Vector2(deck_end+net_side*NET_POLE_LENGTH,-7.0)).x
		net_tip=Vector2(reach_x,float(run.sea.height(reach_x))-2.0)
		net_touch=net_tip.distance_squared_to(receiver.position)<=pow(NET_RADIUS+BUOY_RADIUS,2.0)
		var speed := hull.linear_velocity.length()
		var relative := absf(hull.linear_velocity.x-float_speed)
		# Deploying opts into the bow-net line. An astern pass cannot auto-pick
		# while the net is out; the mesh must stay with the actual moving float.
		net_hull_touch=receiver.overlaps_body(hull)
		var ready: bool = net_touch and not net_hull_touch and run.braced and run.hull.stern_supported \
			and run.hull.wet>=.12 and speed<=NET_SPEED and relative<=NET_RELATIVE_SPEED \
			and hull.linear_velocity.x*net_side>=-3.0 and (float_x-net_anchor.x)*net_side>0.0
		net_dwell=net_dwell+1 if ready else 0
		if net_dwell>=NET_DWELL: _pick(run,speed,"bow-net")
	elif not relay and receiver.overlaps_body(run.hull) and run.hull.get_rid()==boat_rid:
		var speed := float(run.hull.linear_velocity.length())
		rushed=rushed or speed>PICKUP_SPEED
		if run.braced and speed<=PICKUP_SPEED and run.hull.stern_supported and run.hull.wet>=.12:
			_pick(run,speed,"alongside")
	queue_redraw()

func cue(run: Node, use_key: String = "E") -> String:
	if relay:
		if delivered.size()>=RELAY_SAMPLES: return "2/2 SEALED / BOTH CREW HOME"
		if dead_float: return "FLOAT RUPTURED / NEXT GULL"
		if lost_float: return "FLOAT LEFT ASTERN / NEXT GULL"
		if pickup_tick>=0: return "1/2 SEALED / DRIVE TO NEXT GULL"
		if splash.is_empty(): return "DRIVE THROUGH / "+use_key+" NET"
		if not net_out: return "HOT FLOAT / "+use_key+" NET ONLY"
		if net_side<0.0 and net_dwell==0 and not net_touch: return "STERN NET / EASE ASTERN"
	if pickup_tick>=0: return "SAMPLE ABOARD / BOTH HOME"
	if not relay and not run.hazards.last_acid_contact.is_empty(): return "DROP HIT / SAMPLE LOST"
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
	if relay:
		return "RELAY DELIVERED" if delivered.size()>=RELAY_SAMPLES else "%d/2 SAMPLES HOME"%delivered.size()
	if pickup_tick>=0: return "SAMPLE DELIVERED"
	return "DROP HIT / NO SAMPLE" if not run.hazards.last_acid_contact.is_empty() else "SAMPLE MISSED"

func _draw() -> void:
	if relay and rupture_age<18:
		var fade := 1.0-float(rupture_age)/18.0
		draw_arc(rupture_at,5.0+float(rupture_age)*1.4,0,TAU,24,Color(1.0,0.45,0.24,fade),2.0,true)
	if not is_instance_valid(receiver) or pickup_tick>=0 or dead_float or lost_float: return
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
	var amber := Color("ff9670") if relay else Color("ffc672")
	draw_line(p+Vector2(0,5),Vector2(float(splash.x),p.y+24),Color("775c41"),2.0,true)
	draw_line(p+Vector2(0,5),p-Vector2(0,33),ink,7.0)
	draw_line(p+Vector2(0,4),p-Vector2(0,33),amber,2.0)
	draw_circle(p+Vector2(0,-30),9.0,ink)
	draw_arc(p+Vector2(0,-30),7.0,0.0,TAU,22,amber,2.0,true)
	draw_colored_polygon(PackedVector2Array([p+Vector2(-14,1),p+Vector2(-9,6),p+Vector2(9,6),p+Vector2(14,1)]),amber)
	draw_line(p+Vector2(-24,0),p+Vector2(-14,0),amber,2.0)
	draw_line(p+Vector2(14,0),p+Vector2(24,0),amber,2.0)
