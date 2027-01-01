extends Node2D
## Still Reach drill: the tow line acts on the existing floating vest and hull.
const START_X := 430.0
const PICKUP_RADIUS := 29.0
const CLOSE_SPEED := 82.0
const HOLD_TICKS := 8
const LINE_REST := 18.0
const LINE_LIMIT := 84.0
const Course := preload("res://scripts/inlet/crossing.gd")
const Crew := preload("res://scripts/inlet/crew.gd")
var rider: Crew.Rider
var run: Course
var dwell := 0
var secure_tick := -1
var secured := false
var parted := false
var rushed_contact := false
var body_id := 0
var overboard_tick := -1
var outcome := ""
var stern_cleat := false

func setup(course: Course, staged := true, stern_start := false) -> void:
	run = course
	stern_cleat = staged and stern_start
	if not staged: return
	rider = run.crew._riders[1]
	run.crew._release(rider)
	# Author the initial floating pose before the first physics frame only.
	var spawn_x := 28.0 if stern_cleat else START_X
	var offset := Vector2(spawn_x,run.sea.height(spawn_x)+0.5)-Vector2(rider.vest.global_position)
	for part in rider.parts:
		part.position += offset
		part.linear_velocity = Vector2.ZERO
	body_id = rider.vest.get_instance_id()
	run._was_aboard = run.crew.aboard()

func _cleat_at(stern: bool) -> Vector2:
	return run.hull.to_global(Vector2(-76.0 if stern else 34.0,-2.0))

func cleat() -> Vector2:
	return _cleat_at(stern_cleat)

func watch_overboard() -> void:
	if rider!=null: return
	for candidate in run.crew._riders:
		if candidate.seat!=null: continue
		rider = candidate
		body_id = rider.vest.get_instance_id()
		overboard_tick = run.tick
		return

func _delta() -> Vector2:
	return Vector2(rider.vest.global_position)-cleat()

func _relative_velocity() -> Vector2:
	var arm: Vector2 = cleat()-run.hull.global_position
	return Vector2(rider.vest.linear_velocity)-(Vector2(run.hull.linear_velocity)+arm.orthogonal()*float(run.hull.angular_velocity))

# Read the same physical quantities used by pickup, not a separate success
# trigger. The overlay is advisory and never steers or changes power.
func helm() -> Dictionary:
	if rider==null or rider.root_broken or not is_instance_valid(run): return {}
	var span := _delta()
	var length := span.length()
	if secured:
		return {"phase":"TOW","direction":"","cleat":"STERN" if stern_cleat else "BOW","meter":clampf((length-LINE_REST)/(LINE_LIMIT-LINE_REST),0.0,1.0)}
	var wet: bool = run.hull.wet >= 0.18 and run.hull.air_time < 0.08
	var direction := "RIDER ASTERN" if span.x < -6.0 else ("RIDER AHEAD" if span.x > 6.0 else "RIDER LEVEL")
	var closing := _relative_velocity().length()<=CLOSE_SPEED
	if not rider.splashed or not wet: return {"phase":"WAIT FOR WATER","direction":direction,"meter":-1.0}
	if length>PICKUP_RADIUS: return {"phase":"LINE PARTED" if parted else "EASE IN","direction":direction,"meter":-1.0}
	if not closing: return {"phase":"TOO FAST","direction":direction,"meter":-1.0}
	return {"phase":"PICKUP","direction":direction,"cleat":"STERN" if stern_cleat else "BOW","meter":float(dwell)/HOLD_TICKS}

func step() -> void:
	if not run.launched or rider==null: return
	if rider.root_broken:
		secured = false
		dwell = 0
		queue_redraw()
		return
	var span := _delta()
	var length := span.length()
	var relative := _relative_velocity()
	var wet: bool = run.hull.wet >= 0.18 and run.hull.air_time < 0.08
	if secured and length > LINE_LIMIT:
		secured = false
		parted = true
		dwell = 0
	if secured:
		hold_line()
	elif rider.splashed and wet and length <= PICKUP_RADIUS:
		if relative.length()>CLOSE_SPEED: rushed_contact = true
		if run.braced and relative.length()<=CLOSE_SPEED:
			dwell += 1
			if dwell>=HOLD_TICKS:
				secured = true
				parted = false
				secure_tick = run.tick
		else: dwell = 0
	else: dwell = 0
	queue_redraw()

func hold_line() -> void:
	if not secured or rider==null or rider.root_broken: return
	var span := _delta()
	var length := span.length()
	if length > LINE_REST:
		var line := span/length
		var tension := clampf((length-LINE_REST)*23.0+_relative_velocity().dot(line)*3.5,0.0,1050.0)
		rider.vest.apply_central_force(-line*tension)
		run.hull.apply_force(line*tension,cleat()-run.hull.global_position)
	queue_redraw()

func finish() -> void:
	if run.done!="HOME":
		outcome = run.done
	elif rider!=null and secured and not rider.root_broken and _delta().length()<=LINE_LIMIT and run.crew.aboard()==1:
		outcome = "RIDER BROUGHT HOME"
	else:
		outcome = "RECOVERY MISSED"

func cue() -> String:
	if rider==null: return ""
	if rider.root_broken: return "RIDER LOST / RETRY"
	if secured: return "IN SLING / EASE HOME"
	if _delta().length()<PICKUP_RADIUS and _relative_velocity().length()>CLOSE_SPEED: return "TOO FAST / EASE OFF"
	if dwell>0: return "HOLD BRACE / SECURING"
	if parted: return "LINE PARTED / TURN BACK"
	if _delta().x < -35.0: return "OVERSHOT / BACK UP"
	return "EASE TO MINT STROBE / BRACE"

# Project the live approach onto the craft/vest pair. Nothing here adds
# forces or changes the existing physical window for pickup.
func outer_approach() -> Dictionary:
	if not is_instance_valid(run) or (not run.sea.outer_return and not stern_cleat): return {}
	var guide := helm()
	if guide.is_empty(): return {}
	var offset := _delta()
	var phase: String = guide.phase
	var fast := phase=="TOO FAST" or (not secured and _relative_velocity().length()>CLOSE_SPEED)
	return {"anchor":cleat(),"span":offset,"phase":phase,"load":float(guide.meter),"fast":fast}

func _draw_outer_approach(guide: Dictionary) -> void:
	var anchor := to_local(guide.anchor)
	var span: Vector2 = guide.span
	var phase: String = guide.phase
	var ink := Color("172631")
	var mint := Color("97ffd1")
	var amber := Color("ffc672")
	if phase=="TOW":
		var load: float = guide.load
		var color := mint.lerp(amber, smoothstep(.40,.90,load))
		draw_line(anchor,anchor+span,ink,5.0)
		draw_line(anchor,anchor+span,color,2.5)
		draw_circle(anchor,4.0,color)
		return
	if absf(span.x)>6.0:
		# The cue stays on-screen at the cleat even if the rider is astern
		# outside the camera. Three chevrons point to the actual vest side.
		var side := signf(span.x)
		var color := amber if guide.fast else mint
		var cursor := anchor+Vector2(side*11.0,-18.0)
		for i: int in range(3):
			var tip := cursor+Vector2(side*9.0*float(i),0)
			var a := tip+Vector2(-side*4.0,-4.0)
			var b := tip+Vector2(-side*4.0,4.0)
			draw_polyline(PackedVector2Array([a,tip,b]),ink,5.0)
			draw_polyline(PackedVector2Array([a,tip,b]),color,2.0)
	if phase in ["TOO FAST","PICKUP"]:
		var color := mint if phase=="PICKUP" else amber
		draw_arc(anchor,PICKUP_RADIUS,PI,TAU,36,ink,4.0)
		draw_arc(anchor,PICKUP_RADIUS,PI,TAU,36,color,1.5)

func _draw() -> void:
	if not is_instance_valid(run) or rider==null or not is_instance_valid(rider.vest) or rider.root_broken: return
	var body: Vector2 = to_local(rider.vest.global_position)
	var mint := Color("97ffd1")
	if secured:
		var anchor := to_local(cleat())
		draw_line(anchor,body,Color("172631"),3.0)
		draw_line(anchor,body,mint,2.0)
		draw_arc(body,7.0,0.10,TAU-0.25,22,Color("172631"),4.0)
		draw_arc(body,7.0,0.10,TAU-0.25,22,mint,1.6)
		draw_circle(anchor,3.0,mint)
	else:
		var glow := 0.5+0.5*sin(float(run.tick)*0.24)
		var marker := body+Vector2(0,-20)
		draw_line(marker+Vector2(-7,-5),marker,mint,2.0)
		draw_line(marker,marker+Vector2(7,-5),mint,2.0)
		draw_arc(body,11+4*glow,0,TAU,24,Color(mint,0.45+0.45*glow),1.0)
		var guide := helm()
		if guide.get("phase","")=="PICKUP":
			draw_arc(body,17,-PI/2,-PI/2+TAU*maxf(.08,float(guide.meter)),24,mint,2.2)
	var approach := outer_approach()
	if not approach.is_empty(): _draw_outer_approach(approach)
