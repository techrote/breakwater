extends Node2D
const Hull := preload("res://scripts/inlet/hull.gd")
const X := 1260.0
const WIDTH := 32.0
const TOP := 139.0
const BOTTOM := 246.0
const BED := 392.0
const CALL_RANGE := 525.0
const LIFT_DELAY := 225
const LIFT_TICKS := 90
const OPEN_HOLD_TICKS := 270
const CLOSE_TICKS := 108
const PASS_MARGIN := 34.0
const TRAVEL := 151.0
const OPEN_DROP := -125.0
const LATE_PLUNGE_X := X-525.0
const STAND_OFF_X := X-275.0
var door: AnimatableBody2D
var floor_body: StaticBody2D
var ship: Hull
var crew: Node
var called_tick := -1
var current_tick := 0
var close_tick := -1
var cycles := 0
var transit_hold := false
var drop := 0.0
var through := ""
var door_hits := 0
var bed_hits := 0
var contact_ticks := 0
var wet_cross_ticks := 0
var fully_below_ticks := 0
var prior_wet := false
var recovered := false
var started_pass := false
var below_for_pass := true
var above_for_pass := true
var clearance := 0.0
var least_cross_depth := 1000.0
var launch_tick := -1
var air_tick := -1
var reentry_tick := -1
var plunge_tick := -1
var last_jet := 0
var jet_line_banked := false
var late_plunge := false
var surface_recovery_armed := false
var stand_off_ticks := 0

func setup(h: Hull, riders: Node) -> void:
	ship=h
	crew=riders
	door=AnimatableBody2D.new()
	door.collision_layer=2
	door.collision_mask=1
	add_child(door)
	var rect:=RectangleShape2D.new()
	rect.size=Vector2(WIDTH,BOTTOM-TOP)
	var shape:=CollisionShape2D.new()
	shape.shape=rect
	shape.position=Vector2(X,(TOP+BOTTOM)*0.5)
	door.add_child(shape)
	floor_body=StaticBody2D.new()
	floor_body.collision_layer=2
	floor_body.collision_mask=1
	add_child(floor_body)
	var bed_shape:=RectangleShape2D.new()
	bed_shape.size=Vector2(156,44)
	var bed:=CollisionShape2D.new()
	bed.shape=bed_shape
	bed.position=Vector2(X,BED+22.0)
	floor_body.add_child(bed)
	ship.contact_monitor=true
	ship.max_contacts_reported=12
	ship.body_entered.connect(_touch)

func _touch(body: Node) -> void:
	if body==door: door_hits+=1
	if body==floor_body: bed_hits+=1

func request() -> void:
	if called_tick<0 and absf(ship.position.x-X)<CALL_RANGE and not started_pass:
		called_tick=current_tick
		cycles+=1
		surface_recovery_armed=surface_recovery_armed or (late_plunge and ship.position.x<X and door_hits==0 and bed_hits==0)

func vessel_envelope() -> Rect2:
	var pts:=PackedVector2Array()
	for v: Vector2 in Hull.KEEL: pts.append(ship.to_global(v*Vector2(ship.beam,1)))
	# Include the drawn cabin and padded live ragdoll body envelopes, not just the keel.
	for v: Vector2 in [Vector2(-51,-47),Vector2(-34,-40),Vector2(17,-28),Vector2(30,-17),Vector2(-65,11)]:
		pts.append(ship.to_global(v*Vector2(ship.beam,1)))
	for rider in crew._riders:
		if rider.seat==null: continue
		for p: RigidBody2D in rider.parts:
			pts.append(p.global_position-Vector2(8,9))
			pts.append(p.global_position+Vector2(8,9))
	var box:=Rect2(pts[0],Vector2.ZERO)
	for q: Vector2 in pts: box=box.expand(q)
	return box

func _observe_jet(tick: int, braced: bool) -> void:
	var fired := ship.stern_boost_count>last_jet
	last_jet=ship.stern_boost_count
	if called_tick>=0 or door_hits>0 or bed_hits>0 or crew.aboard()!=2: return
	if fired and not ship.stern_boost_diving and launch_tick<0 and ship.position.x<X-720 and braced:
		launch_tick=tick
	if launch_tick>=0 and air_tick<0 and tick>launch_tick and ship.air_time>=0.08 and ship.wet<0.12 and not ship.stern_supported:
		air_tick=tick
	if air_tick>=0 and reentry_tick<0 and tick>air_tick and ship.wet>=0.12 and braced:
		reentry_tick=tick
	if fired and ship.stern_boost_diving and not started_pass and braced and ship.position.x>=LATE_PLUNGE_X:
		late_plunge=true
	if fired and ship.stern_boost_diving and reentry_tick>=0 and tick>reentry_tick and not started_pass and braced:
		plunge_tick=tick
	if plunge_tick>=0 and through=="SUBMERGED" and recovered:
		jet_line_banked=true

func step(sea: RefCounted,tick: int, braced := false) -> void:
	current_tick=tick
	var box:=vessel_envelope()
	if called_tick>=0:
		var elapsed := tick-called_tick
		if close_tick<0:
			drop=clampf(float(elapsed-LIFT_DELAY)/LIFT_TICKS,0.0,1.0)*-TRAVEL
			var overlaps_approach := box.end.x>=X-WIDTH/2.0-PASS_MARGIN and box.position.x<=X+WIDTH/2.0+PASS_MARGIN
			if elapsed>=LIFT_DELAY+LIFT_TICKS+OPEN_HOLD_TICKS and through.is_empty():
				transit_hold=overlaps_approach or started_pass
				if not transit_hold: close_tick=tick
		else:
			drop=lerpf(-TRAVEL,0.0,clampf(float(tick-close_tick)/CLOSE_TICKS,0.0,1.0))
			if tick-close_tick>=CLOSE_TICKS:
				called_tick=-1
				close_tick=-1
		door.position.y=drop
	if surface_recovery_armed and drop>=OPEN_DROP and ship.position.x>=STAND_OFF_X-185.0 and box.end.x<=X-WIDTH/2.0-60.0 and absf(ship.linear_velocity.x)<=22.0 and crew.aboard()==2:
		stand_off_ticks+=1
	var water: float=sea.height(ship.position.x)
	# Sea changes across the length of the boat: use the deepest surface in the full envelope.
	for i in range(0,8):
		water=maxf(water,sea.height(lerpf(box.position.x,box.end.x,i/7.0)))
	clearance=box.position.y-water
	if clearance>=12.0 and crew.aboard()==2:
		fully_below_ticks+=1
		prior_wet=true
	if ship.get_colliding_bodies().has(door): contact_ticks+=1
	if box.end.x>X-WIDTH/2 and box.position.x<X+WIDTH/2 and through.is_empty():
		started_pass=true
		least_cross_depth=minf(least_cross_depth,clearance)
		var safe_under: bool=clearance>=12.0 and box.position.y>=BOTTOM+drop+6.0 and crew.aboard()==2
		below_for_pass=below_for_pass and safe_under and drop>-12.0
		above_for_pass=above_for_pass and box.end.y<TOP+drop-2.0
		if safe_under: wet_cross_ticks+=1
	elif box.position.x>X+WIDTH/2 and started_pass and through.is_empty():
		through="SUBMERGED" if below_for_pass and wet_cross_ticks>=16 else ("OVER TOP" if above_for_pass else ("SURFACE LOCK" if drop<-125.0 else ("CONTACT PASS" if door_hits>0 else "SHALLOW UNDERPASS")))
	elif box.end.x<X-WIDTH/2 and through.is_empty():
		started_pass=false
		below_for_pass=true
		above_for_pass=true
		wet_cross_ticks=0
	if not through.is_empty() and prior_wet and clearance<0.0 and ship.wet>0.10 and absf(ship.rotation)<0.40: recovered=true
	_observe_jet(tick,braced)
	queue_redraw()

func surface_recovery() -> bool:
	return surface_recovery_armed and stand_off_ticks>=18 and through=="SURFACE LOCK" and door_hits==0 and bed_hits==0

func instruction(call_button := "E", trim := "W+D", jet := "SHIFT", dive_jet := "G+SHIFT", brake := "S") -> String:
	if not through.is_empty():
		if prior_wet and not recovered:
			return "STERN CLEAR / EASE POWER OR LIFT BOW"
		if jet_line_banked: return "JET DIVE BANKED / TAKE BOTH HOME"
		if surface_recovery(): return "SURFACE RECOVERY / TAKE BOTH HOME"
		return "WATERLINE REACHED / KEEP BOTH HOME" if recovered else through+" / KEEP BOTH HOME"
	if close_tick>=0: return "LOCK CLOSING / HOLD OFF"
	if transit_hold: return "LOCK HELD / CLEAR THE GATE"
	if drop < OPEN_DROP:
		var green := maxi(0, called_tick+LIFT_DELAY+LIFT_TICKS+OPEN_HOLD_TICKS-current_tick)
		return "GATE OPEN %.1fS / CROSS"%[ceilf(green/6.0)/10.0]
	if cycles>0 and called_tick<0 and absf(ship.position.x-X)<CALL_RANGE:
		return "WINDOW MISSED / "+call_button+" RECALL LOCK"
	if called_tick >= 0:
		var remaining: int = maxi(0,LIFT_DELAY+floori(-OPEN_DROP/TRAVEL*LIFT_TICKS)+1-(current_tick-called_tick))
		if surface_recovery_armed and ship.linear_velocity.x>32.0: return "%s BRAKE AT RED / BRACE"%brake
		return "%s %.1fS / HOLD OFF"%["LOCK LIFTING" if drop < 0.0 else "LOCK CALLED",ceilf(remaining/6.0)/10.0]
	if started_pass and clearance > 0.0: return "UNDER GATE / HOLD YOUR LINE"
	var x := ship.position.x
	if launch_tick>=0 and plunge_tick<0 and x<X-500.0:
		if reentry_tick<0: return "JET HOP / LAND BRACED" if air_tick>=0 else "LIFT / HOLD BRACE"
		if not ship.stern_boost_ready: return "TRIM DOWN / WAIT FOR JET"
		return "BOW DOWN / "+dive_jet+" AT AMBER"
	if launch_tick<0 and last_jet==0 and x<X-820.0:
		return "OPTIONAL JET LINE / PRECISION + BRACE" if x<X-965.0 else jet+" AT MINT / KEEP BRACED"
	if late_plunge and x>=LATE_PLUNGE_X and x<X-120.0: return "LATE DIVE? / "+call_button+" LOCK + BRAKE" if absf(x-X)<CALL_RANGE else "LATE DIVE? / EASE POWER"
	if absf(x-X) < CALL_RANGE: return call_button+" CALL LOCK / OR HOLD DIVE LINE" if clearance < 12.0 else "STAY DEEP / KEEP YOUR LINE"
	if x >= X-780.0 and x <= X-700.0: return "DIVE HERE / "+trim+" AND BRACE"
	return "DIVE AT TRIANGLE / LOCK CALL AHEAD"

func result_hint(outcome: String, aboard: int) -> String:
	if outcome == "HOME": return ""
	if aboard < 2 and outcome == "CREW SHORT": return "BRACE / BRING BOTH CREW HOME"
	if door_hits > 0 and through.is_empty(): return "LOCK HIT / CALL EARLIER OR DIVE"
	if bed_hits > 0: return "BED HIT / EASE OFF AND LIFT"
	if prior_wet and not recovered: return "STERN CLEAR / EASE POWER AND LIFT"
	if through.is_empty() and called_tick>=0 and close_tick<0 and drop>=OPEN_DROP:
		return "LOCK STILL LIFTING / HOLD OFF"
	return ""

func _draw() -> void:
	var edge:=Color("576871")
	var deep:=Color("17282c")
	var approach:=X-735.0
	for cue in [[X-940.0,Color("91e2c6")],[X-640.0,Color("f6c174")]]:
		var mark: float=cue[0]
		var tint: Color=cue[1]
		draw_line(Vector2(mark,192),Vector2(mark,232),edge,4)
		draw_colored_polygon(PackedVector2Array([Vector2(mark-7,192),Vector2(mark+7,192),Vector2(mark,204)]),tint)
		draw_rect(Rect2(mark-4,212,8,3),tint)
	draw_line(Vector2(approach,226),Vector2(approach,252),Color("254452"),4)
	draw_rect(Rect2(approach-7,242,14,5),Color("2f6979"))
	draw_colored_polygon(PackedVector2Array([Vector2(approach-8,220),Vector2(approach+8,220),Vector2(approach,232)]),Color("a6dedf"))
	draw_rect(Rect2(X-78,BED,156,44),deep)
	draw_rect(Rect2(X-78,BED,156,5),edge)
	for i in range(7):
		var x:=X-72+i*23
		draw_line(Vector2(x,BED+9),Vector2(x-10,BED+26),Color("354950"),2)
	# Call and stand-off pylons bracket the surface approach, separate from the dive triangle.
	var radio_x := X-CALL_RANGE+12.0
	var signal_tint := Color("91e2c6") if drop<OPEN_DROP else (Color("f6c174") if called_tick>=0 else Color("7cdae8"))
	draw_line(Vector2(radio_x,192),Vector2(radio_x,238),edge,5.0)
	draw_rect(Rect2(radio_x-9,190,18,12),deep)
	draw_rect(Rect2(radio_x-9,190,18,12),signal_tint,false,2.0)
	draw_arc(Vector2(radio_x,192),12.0,PI*1.24,PI*1.76,8,signal_tint,2.0)
	var hold_x := STAND_OFF_X
	draw_line(Vector2(hold_x,202),Vector2(hold_x,242),edge,5.0)
	draw_rect(Rect2(hold_x-10,200,20,7),Color("8bdccc") if drop<OPEN_DROP and close_tick<0 else Color("dd6d4a"))
	# Background winch trellis and a readable fixed guide rail; only door and bed collide.
	var frame:=Color("233940")
	draw_rect(Rect2(X-68,83,136,13),frame)
	draw_rect(Rect2(X-58,73,116,9),edge)
	for i in range(5):
		var col:=X-54+i*24
		draw_line(Vector2(col,84),Vector2(col+16,107),edge,2)
	draw_rect(Rect2(X-27,71,54,31),deep)
	draw_rect(Rect2(X-24,74,48,2),edge)
	for i in range(4):
		draw_rect(Rect2(X-18+i*10,82,5,6),Color("497784"))
	var y:=TOP+drop
	draw_line(Vector2(X-10,65),Vector2(X-10,y),edge,2)
	draw_line(Vector2(X+10,65),Vector2(X+10,y),edge,2)
	draw_rect(Rect2(X-WIDTH/2,y,WIDTH,BOTTOM-TOP),deep)
	draw_rect(Rect2(X-WIDTH/2,y,WIDTH,BOTTOM-TOP),edge,false,3)
	for i in range(5):
		var row:=y+8+18*i
		draw_line(Vector2(X-11,row),Vector2(X+10,row+6),Color("3b4b51"),2)
	var lamp:=Color("f6c174") if close_tick>=0 else (Color("dd6d4a") if drop>OPEN_DROP else Color("8bdccc"))
	draw_rect(Rect2(X-11,y+12,5,7),lamp)
	draw_rect(Rect2(X+6,y+12,5,7),lamp)
	draw_line(Vector2(X-15,y+BOTTOM-TOP-4),Vector2(X+15,y+BOTTOM-TOP-4),Color("cc9a56"),3)
