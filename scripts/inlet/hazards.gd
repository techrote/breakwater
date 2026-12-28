extends Node2D
## Route marks wake bodies, not hit zones. This node owns the run-local actors.
const Actor := preload("res://scripts/inlet/enemy_actor.gd")
const Sea := preload("res://scripts/inlet/swell.gd")
const SHARK := 0
const GULL := 1
const CINDER_FERRY := 7
const FUME_BANK := 15
const NULL_CHANNEL := 16
const BEAM := 2
const TITLE := ["RAM SHARK", "ACID GULL", "TRACTOR CARRIER"]
const TINT := [Color("ff776f"), Color("d9ff65"), Color("d89eff")]
const WARM := [46, 51, 69]
const COMMITTED := [58, 43, 82]
const REST := [56, 72, 85]
const CAP := [200.0, 205.0, 165.0]
const WAKE_DISTANCE := 280.0
const MAX_ACTORS := 3
const MAX_DROPS := 5
const ENEMY_MASK := 16
const SCHEDULE := [
	[], [], [],
	[[610,SHARK], [1380,GULL], [2170,SHARK], [2740,GULL]],
	[[730,BEAM], [1630,BEAM], [2590,BEAM]],
	[], # Still Reach: a sheltered recovery route.
	[[870,SHARK], [1920,SHARK]],
	[[1320,GULL]],
	[[1130,BEAM], [2260,BEAM]],
	[[680,GULL], [1420,GULL], [2220,GULL]],
	[[790,BEAM], [1760,SHARK], [2620,BEAM]],
	[], # Lost Mooring: crossed swells, no external interference.
	[[670,SHARK], [1300,GULL], [2040,SHARK], [2820,GULL]],
	[[740,BEAM], [1420,BEAM], [2260,BEAM], [3060,BEAM]],
	[[960,SHARK], [2180,SHARK], [3270,SHARK]],
	[[730,GULL], [1460,GULL], [2190,GULL], [3060,GULL]],
	[[680,BEAM], [1540,SHARK], [2440,GULL], [3340,BEAM]],
	[[730,SHARK], [1530,GULL], [2350,BEAM], [3340,SHARK], [3900,BEAM]],
]
enum {APPROACH, WINDUP, COMMIT, RECOVER, DISABLED}
var sea: Sea
var marks: Array
var next := 0
var fired: Array[Vector2i] = []
var active := -1
var clock := 0
var warn_ticks := 0
var live_ticks := 0
var active_phase := APPROACH
var contacts := 0
var swats := 0
var captures := 0
var wrecks: Array[int] = []
var last_loss_source := ""
var event_kind := -1
var event_phase := -1
var dock_lock_entered := false
var _bodies: Dictionary = {}
var _drops: Array[AcidDrop] = []

class AcidDrop extends RigidBody2D:
	var born := 0
	var source := 0
	func configure(point: Vector2, flow: float, tick: int, id: int) -> void:
		position=point
		linear_velocity=Vector2(flow,35)
		gravity_scale=0.7
		mass=0.20
		continuous_cd=RigidBody2D.CCD_MODE_CAST_SHAPE
		collision_layer=32
		collision_mask=1
		contact_monitor=true
		max_contacts_reported=4
		var shape:=CircleShape2D.new()
		shape.radius=4.0
		var node:=CollisionShape2D.new()
		node.shape=shape
		add_child(node)
		born=tick
		source=id
	func _draw() -> void:
		draw_circle(Vector2.ZERO,5.5,Color("252633"))
		draw_circle(Vector2.ZERO,3.8,Color("e4ff65"))
		draw_circle(Vector2(-1,-2),1.4,Color("ffffce"))

func setup(ocean: Sea) -> void:
	sea=ocean
	marks=SCHEDULE[sea.route]
	z_index=7

func prime_before(x: float) -> void:
	while next<marks.size() and float(marks[next][0])<x: next+=1

func phase_label() -> String:
	return ["TRACKING","WINDUP","COMMITTED","RECOVERING","DISABLED"][active_phase]

func care_throttle(x: float) -> float:
	for row: Dictionary in _bodies.values():
		var unit: Actor=row.body
		if unit.kind!=GULL and unit.phase in [WINDUP,COMMIT] and unit.position.x>x-20.0 and unit.position.x<x+205.0:
			return 0.38
	return 0.70

func _place(index: int, tick: int) -> void:
	var slot: Array=marks[index]
	var x: float=float(slot[0])+float([70,90,122][int(slot[1])])
	var kind: int=int(slot[1])
	var y:=sea.height(x)+float([12,-78,-112][kind])
	var unit:=Actor.new()
	unit.setup_actor(kind,index,Vector2(x,y))
	add_child(unit)
	_bodies[index]={"body":unit,"home":Vector2(x,y),"phase_tick":tick,"aim":Vector2.ZERO,"impact":false,"touching":false,"payload":false,
		"beam":false,"gone":false,"max_x":x,"deleted_at":-1,"born":tick}
	fired.append(Vector2i(index,tick))

func _phase(row: Dictionary, mode: int, tick: int) -> void:
	var unit: Actor=row.body
	unit.phase=mode
	row.phase_tick=tick
	if mode in [WINDUP,COMMIT]:
		event_phase=mode
		event_kind=unit.kind

func _lose(crew: Node, amount: float, reason: String) -> void:
	var n: int=crew.aboard()
	crew.impact(amount)
	if crew.aboard()<n:
		last_loss_source=reason

func _disable(id: int, tick: int) -> bool:
	if not _bodies.has(id): return false
	var row: Dictionary=_bodies[id]
	if row.deleted_at>=0: return false
	var unit: Actor=row.body
	row.beam=false
	row.deleted_at=tick
	unit.disable_body()
	wrecks.append(id)
	return true

var _last_tick := 0
# Most recent accepted native bow contact; demolition and retirement do not write this.
var last_bow_swat: Dictionary = {}
# A bounded receipt of actual accepted salvage contact, never a click or near miss.
var last_dock_salvage: Dictionary = {}
var last_acid_contact: Dictionary = {}
var acid_drops_released := 0
var sampler_enabled := false
var sample_water_receipt: Dictionary = {}

func disable_by_salvage(body: RigidBody2D) -> bool:
	if not body is Actor: return false
	var id: int=body.entity_id
	if not _bodies.has(id) or _bodies[id].body!=body: return false
	var was_locked: bool=_bodies[id].beam
	if not _disable(id,_last_tick): return false
	if sea!=null and sea.route==4 and int(body.get("kind"))==BEAM:
		last_dock_salvage={"id":id,"tick":_last_tick,"rid":body.get_rid(),"was_locked":was_locked}
	return true

func damage(id: int, _point: Vector2) -> bool:
	if not _bodies.has(id): return false
	var row: Dictionary=_bodies[id]
	if row.deleted_at>=0: return false
	var unit: Actor=row.body
	unit.health-=1
	return unit.health<=0 and _disable(id,_last_tick)

func targets() -> Array:
	var list: Array=[]
	for id: int in _bodies:
		var row: Dictionary=_bodies[id]
		var unit: Actor=row.body
		if row.deleted_at>=0: continue
		list.append({"id":id,"body":unit,"rect":Rect2(unit.global_position-Vector2(11,8),Vector2(22,16))})
	list.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.body.global_position.x<b.body.global_position.x)
	return list

func _spawn_drop(unit: Actor, tick: int) -> void:
	if _drops.size()>=MAX_DROPS: return
	var drop:=AcidDrop.new()
	drop.configure(unit.position+Vector2(0,8),unit.linear_velocity.x*0.50,tick,unit.entity_id)
	add_child(drop)
	_drops.append(drop)
	acid_drops_released += 1

func _sight(unit: Actor, b: RigidBody2D, socket: Vector2) -> bool:
	var space:=get_world_2d().direct_space_state
	var from:=unit.global_position+Vector2(0,8)
	var to:=socket+Vector2(0,8)
	var ray:=PhysicsRayQueryParameters2D.create(from,to,1, [unit.get_rid()])
	var hit:=space.intersect_ray(ray)
	return not hit.is_empty() and hit.collider==b

func _boat_bow(b: RigidBody2D) -> Vector2:
	return b.global_position+Vector2(48.0*float(b.get("beam")),-8).rotated(b.rotation)

func _contact(unit: Actor, b: RigidBody2D, crew: Node, row: Dictionary, tick: int, brace: bool) -> void:
	if not unit.get_colliding_bodies().has(b):
		row.touching=false
		return
	if row.touching: return
	row.touching=true
	var first: bool=not row.impact
	row.impact=true
	if first: contacts+=1
	var nose:=_boat_bow(b)
	# A swat is an actual collider contact ahead of the hull, not a field occupancy.
	if unit.kind==GULL and unit.global_position.distance_to(nose)<36.0 and b.linear_velocity.y<22.0:
		if _disable(unit.entity_id,tick):
			swats+=1
			last_bow_swat = {"id":unit.entity_id,"tick":tick,"rid":unit.get_rid()}
		return
	var closing: float=(b.linear_velocity-unit.linear_velocity).length()
	if first and unit.kind!=GULL and closing>64:
		_lose(crew,(0.30+clampf((closing-64.0)/164.0,0.0,0.85))*(0.39 if brace else 1.0),TITLE[unit.kind])

func _drive(row: Dictionary, b: RigidBody2D, crew: Node, tick: int, brace: bool) -> void:
	var unit: Actor=row.body
	if row.deleted_at>=0:
		if tick-int(row.deleted_at)>105: row.gone=true
		return
	var kind:=unit.kind
	var home: Vector2=row.home
	if tick-int(row.born)>640 or b.position.x>home.x+340.0:
		row.gone=true
		return
	_contact(unit,b,crew,row,tick,brace)
	if row.deleted_at>=0: return
	var age:=tick-int(row.phase_tick)
	var offset: Vector2=b.position-unit.position
	match unit.phase:
		APPROACH:
			var lead:=clampf(b.position.x+100.0+maxf(b.linear_velocity.x,0)*0.22,home.x-88.0,home.x+72.0)
			var y:=sea.height(lead)+float([12,-74,-105][kind])
			unit.steer(Vector2(lead,y),CAP[kind]*0.63)
			if absf(offset.x)<float([195,163,156][kind]) and offset.length()<245.0:
				row.aim=b.position+Vector2(clampf(b.linear_velocity.x*0.40,-35.0,84.0),0)
				_phase(row,WINDUP,tick)
		WINDUP:
			unit.phase_ratio=clampf(float(age)/WARM[kind],0,1)
			var anchor:=home.lerp(row.aim,0.48)
			anchor.y=sea.height(anchor.x)+float([9,-74,-105][kind])
			unit.steer(anchor,CAP[kind]*0.63)
			if age>=WARM[kind]: _phase(row,COMMIT,tick)
		COMMIT:
			unit.phase_ratio=clampf(float(age)/COMMITTED[kind],0,1)
			var goal: Vector2=row.aim
			match kind:
				SHARK:
					goal.x-=38.0
					goal.y=sea.height(goal.x)-4.0
					unit.steer(goal,200.0)
				GULL:
					goal.y=sea.height(goal.x)-22.0
					unit.steer(goal,205.0)
					if not row.payload and age>=11 and absf(unit.position.x-goal.x)<61.0:
						row.payload=true
						_spawn_drop(unit,tick)
				BEAM:
					goal.y=sea.height(goal.x)-99
					unit.steer(goal,145.0)
					var socket:=b.global_position+Vector2(-18,-4).rotated(b.rotation)
					var delta:=unit.global_position-socket
					var ray_clear:=delta.length()<156.0 and absf(delta.x)<74.0 and delta.y< -19.0 and _sight(unit,b,socket)
					if ray_clear:
						if not row.beam:
							row.beam=true
							contacts+=1
							captures+=1
							if sea.route==4:
								dock_lock_entered=true
								row.dock_had_lock=true
						var force:=delta.normalized()*minf(166.0,maxf(0.0,delta.length()-32.0)*2.9)
						b.apply_force(force*b.mass*(0.68 if brace else 1.0),socket-b.global_position)
						unit.apply_central_force(-force*minf(b.mass,unit.mass)*0.52)
					elif row.beam:
						row.beam=false
						_phase(row,RECOVER,tick)
			if unit.phase==COMMIT and age>=COMMITTED[kind]:
				row.beam=false
				_phase(row,RECOVER,tick)
		RECOVER:
			unit.phase_ratio=clampf(float(age)/REST[kind],0,1)
			var retreat:=home+Vector2(106,float([30,-50,-21][kind]))
			unit.steer(retreat,CAP[kind]*0.63)
			if age>=REST[kind]: row.gone=true

func step(b: RigidBody2D, crew: Node, tick: int, brace: bool) -> String:
	_last_tick=tick
	last_loss_source=""
	event_phase=-1
	event_kind=-1
	dock_lock_entered=false
	if _bodies.size()<MAX_ACTORS and next<marks.size() and b.position.x>=float(marks[next][0])-WAKE_DISTANCE:
		_place(next,tick)
		next+=1
	var near:=INF
	active=-1
	for id: int in _bodies.keys():
		var row: Dictionary=_bodies[id]
		var unit: Actor=row.body
		_drive(row,b,crew,tick,brace)
		if row.gone:
			unit.queue_free()
			_bodies.erase(id)
		elif row.deleted_at<0 and absf(unit.position.x-b.position.x)<near:
			near=absf(unit.position.x-b.position.x)
			active=unit.kind
			active_phase=unit.phase
			clock=tick-int(row.phase_tick)
			warn_ticks=WARM[unit.kind]
			live_ticks=COMMITTED[unit.kind]
	for i: int in range(_drops.size()-1,-1,-1):
		var drop:=_drops[i]
		var touching:=drop.get_colliding_bodies().has(b)
		if touching or tick-drop.born>=100 or drop.position.y>sea.height(drop.position.x)+19:
			if touching:
				contacts+=1
				# Cinder Ferry's single exposed pass is the introductory
				# direct-hit risk. Other gull courses keep their old severity.
				var before: int = crew.aboard()
				var severity := (1.12 if sea.route==CINDER_FERRY else 0.92)*(0.36 if brace else 1.0)
				_lose(crew,severity,"ACID DROP")
				last_acid_contact={"tick":tick,"source":drop.source,"rid":drop.get_rid(),"braced":brace,
					"before":before,"after":crew.aboard(),"severity":severity,"x":b.position.x}
			if sampler_enabled and not touching and drop.position.y>sea.height(drop.position.x)+19:
				sample_water_receipt={"tick":tick,"source":drop.source,"rid":drop.get_rid(),"x":drop.position.x}
			drop.queue_free()
			_drops.remove_at(i)
	queue_redraw()
	if event_phase==WINDUP: return TITLE[event_kind]+" / WINDUP"
	return ""

## Dock 51's carrier cue follows the actual source, not nearest generic timer.
## Pure readback: control, native forces, targeting and records never read this.
func dock_51_readback() -> Dictionary:
	if sea==null or sea.route!=4: return {}
	var hull: Node = get_parent().get("hull")
	if not is_instance_valid(hull): return {}
	var selected: Dictionary = {}
	var best := INF
	for slot: int in _bodies:
		var row: Dictionary = _bodies[slot]
		var unit: Actor = row.body
		if not is_instance_valid(unit) or unit.kind!=BEAM or row.gone or row.deleted_at>=0: continue
		var rank := absf(unit.position.x-float(hull.position.x))
		if row.beam: rank-=100000.0
		if rank<best:
			best=rank
			selected=row
	if not selected.is_empty() and bool(selected.beam):
		var source: Actor=selected.body
		return {"state":"LOCK","id":source.entity_id,"lock":true,"left":0}
	if not last_dock_salvage.is_empty() and _last_tick-int(last_dock_salvage.tick)<=58:
		return {"state":"CUT" if last_dock_salvage.was_locked else "DISABLED","id":last_dock_salvage.id,"lock":false,"left":0}
	if selected.is_empty(): return {}
	var unit: Actor=selected.body
	var phase: int=unit.phase
	var passage := "RELEASE" if selected.get("dock_had_lock",false) else "CLEAR"
	var states := ["TRACK","WINDUP","SEARCH",passage,"DISABLED"]
	var left := maxi(0,WARM[BEAM]-(_last_tick-int(selected.phase_tick))) if phase==WINDUP else 0
	return {"state":states[phase],"id":unit.entity_id,"lock":false,"left":left}

func dock_51_indicator_text() -> String:
	var current := dock_51_readback()
	match current.get("state",""):
		"TRACK": return "CARRIER TRACKING / BRACE"
		"WINDUP":
			var tenth := ceili(int(current.left)/6.0)
			return "CARRIER WINDUP %d.%dS"%[tenth/10,tenth%10]
		"SEARCH": return "FIELD SEARCH / NO LOCK"
		"LOCK": return "TRACTOR LOCK / HOLD BRACE"
		"RELEASE": return "TRACTOR RELEASED"
		"CLEAR": return "FIELD PASSED / NO LOCK"
		"CUT": return "SALVAGE CUT THE LINK"
		"DISABLED": return "SALVAGE DISABLED CARRIER"
	return ""

func _draw() -> void:
	if sea==null: return
	for row: Dictionary in _bodies.values():
		var unit: Actor=row.body
		if unit.kind!=BEAM or unit.phase not in [WINDUP,COMMIT]: continue
		var source:=to_local(unit.global_position)+Vector2(0,7)
		var hull: Node=get_parent().get("hull")
		if not is_instance_valid(hull): continue
		var dest:=to_local(hull.global_position+Vector2(-18,-4).rotated(hull.rotation)) if row.beam else to_local(row.aim)
		var alpha:=0.76 if row.beam else 0.16+unit.phase_ratio*0.13
		# Unlinked carrier projects an explicitly broken sight guide. The
		# solid linked line exists only on a tick with native tractor force.
		if sea.route==4 and not row.beam:
			var gap:=dest-source
			var distance:=gap.length()
			if distance>0.0:
				var direction:=gap/distance
				for i: int in range(0,ceili(distance),13):
					draw_line(source+direction*float(i),source+direction*minf(distance,float(i+6)),Color(TINT[BEAM],alpha+0.10),1.0)
			continue
		draw_line(source,dest,Color(TINT[BEAM],alpha),5.0 if row.beam else 1.0,true)
		if row.beam:
			draw_line(source,dest,Color("ffeaff"),1.2,true)
			if sea.route==4:
				draw_circle(source,4.0,Color("e4baff"),false,1.4,true)
				draw_arc(dest,6.0,0.0,TAU,16,Color("ffeaff"),1.5,true)

## Cinder Ferry reports a live physical approach, a real loose drop, or a
## hull contact that Rapier reported. No prediction or radius award.
func cinder_acid_notice() -> String:
	if sea==null or sea.route!=CINDER_FERRY: return ""
	if not last_acid_contact.is_empty() and _last_tick-int(last_acid_contact.tick)<=45:
		if int(last_acid_contact.after)<int(last_acid_contact.before): return "ACID HIT / CREW LOST"
		return "ACID HIT / BRACE HELD" if last_acid_contact.braced else "ACID HIT"
	if not _drops.is_empty(): return "ACID DROP / KEEP BRACED"
	if active==GULL and active_phase==WINDUP: return "GULL DIVING / KEEP MOVING"
	return ""
