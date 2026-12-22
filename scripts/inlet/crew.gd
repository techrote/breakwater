extends Node2D

# Local arcade passengers, in the same live Rapier space as the boat.
# No per-frame writes to body transforms, no link to World cells or boat saves.
const G := 300.0
const INK := Color("#112033")
const FOAM := Color("#fff6cf")
const ORANGE := Color("#ff672f")
const PINK := Color("#ff387a")
const GOLD := Color("#ffcc32")
const MINT := Color("#3fe2c9")
const DENIM := Color("#305382")
const VIOLET := Color("#503267")
const RIDER_LAYERS := [4, 8, 128, 256]
const STOCK_CREW_MASK := 4 | 8
const HEAVY_CREW_MASK := STOCK_CREW_MASK | 128 | 256
const ROBOT_DEBRIS_LAYER := 1024

# All art uses the undeformed part's rest frame. RigidBody2D then moves
# it with the solver. The far limbs share a palette, not their angles.
class Part extends RigidBody2D:
	var costume: int
	var kind: String
	var axis: Vector2
	var far: bool
	var startled := false
	var detached := false

	func _box(x: float, y: float, w: float, h: float, color: Color) -> void:
		draw_rect(Rect2(x, y, w, h), color)

	func _draw() -> void:
		var helmet := Color("b6c6cf") if costume == 0 else Color("a6a9ca")
		var vest: Color = [Color("526a90"),Color("3d8582"),Color("765c9d"),Color("6a778e")][costume]
		var shell := Color("7e8fa6") if costume == 0 else Color("8296a0")
		var trousers := Color("344862") if costume == 0 else Color("3c5064")
		var visor_light: Color = [Color("a0f7d5"),Color("efbf72"),Color("d2abff"),Color("8cd9ff")][costume]
		var soot := Color("101927")
		if far:
			shell = shell.darkened(0.32)
			trousers = trousers.darkened(0.30)
		if kind == "face":
			# A single uninterrupted visor and a panel seam read as a machine
			# without losing the original silhouette at the default zoom.
			_box(-5,-5,9,10,soot)
			_box(-4,-6,7,3,helmet.darkened(0.25))
			_box(-4,-5,8,3,helmet)
			_box(-4,-4,2,6,helmet.darkened(0.21))
			_box(4,-2,2,4,soot)
			_box(-1,-3,6,4,soot)
			_box(0,-2,4,1,visor_light)
			_box(1,-1,3,1,visor_light.darkened(0.50))
			_box(-1,1,5,2,shell.darkened(0.22))
			_box(-5,0,2,3,shell)
			_box(-4,1,1,1,visor_light.darkened(0.25))
			_box(1,2,3,1,Color("f9d67b") if startled else visor_light.darkened(0.48))
			_box(-5,-1,1,2,helmet)
		elif kind == "vest":
			_box(-5,-6,10,12,soot)
			_box(-4,-5,8,9,vest)
			_box(-4,-5,8,1,vest.lightened(0.24))
			_box(-4,-3,2,7,vest.darkened(0.20))
			_box(-2,-3,4,2,vest.darkened(0.35))
			_box(-4,0,8,2,soot)
			_box(0,0,2,2,helmet)
			_box(2,-5,1,5,soot)
			_box(-4,4,8,2,trousers)
			_box(2,-3,1,1,visor_light)
		else:
			var a := -0.5 * axis
			var b := 0.5 * axis
			var leg := kind == "thigh" or kind == "calf"
			var wide := 5.3 if leg else 4.2
			var fabric := trousers if leg else shell
			draw_line(a,b,soot,wide)
			draw_circle(b,wide*0.5,soot)
			draw_line(a,b,fabric,wide-1.6)
			draw_circle(a,wide*0.35,fabric)
			draw_circle(b,wide*0.35,fabric)
			draw_circle(a,maxf(.8,wide*.19),soot)
			if not far: draw_circle(b,.72,visor_light)
			if detached:
				draw_circle(a,1.05,Color("b1efd0"))
				draw_line(a,a-axis.normalized()*2.0,Color("596880"),1.0)
			if kind == "calf":
				draw_rect(Rect2(b.x-1.7,b.y-1.2,6.0,3.2),soot)
				draw_rect(Rect2(b.x-0.9,b.y-1.2,4.0,1.0),shell)
			elif kind == "hand" and not far:
				draw_circle(b + Vector2(-0.5,-1.6),1.0,shell.lightened(0.18))
				draw_circle(b - axis*0.40,1.4,soot)


class Rider:
	var parts: Array[Part] = []
	var pins: Array[PinJoint2D] = []
	var parents: Dictionary = {}
	var root_broken := false
	var seat: PinJoint2D
	var is_bow := false
	var is_exposed_front := false
	var vest: Part
	var face: Part
	var shock := 0.0
	var splashed := false

var _hull: RigidBody2D
var _water: Callable
var _riders: Array[Rider] = []
var _braced := false
var _weightless := 0.0
var _spray := PackedVector2Array()
var _gravity_scale := 1.0
var _crew_layers := STOCK_CREW_MASK

func _part(r: Rider, seat: Vector2, kind: String, a: Vector2, b: Vector2,
		width: float, kg: float, far := false) -> Part:
	var p := Part.new()
	p.costume = _riders.size()
	p.kind = kind
	p.far = far
	p.axis = b-a
	var label: String = ["Stern","Aft","Fore","Bow"][p.costume] if _crew_layers==HEAVY_CREW_MASK else ("Stern" if p.costume == 0 else "Bow")
	p.name = label + ("Far" if far else "") + kind
	p.mass = kg
	p.inertia = kg * (p.axis.length_squared() + width * width) / 12.0
	p.gravity_scale = _gravity_scale
	# Small limbs use an inertia floor (a 4.36-pixel gyration radius)
	# so a loaded elbow cannot spin freely under a modest hand impulse.
	p.inertia = maxf(p.inertia, kg * 19.0)
	p.angular_damp = 2.8
	p.linear_damp = 0.0
	p.linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	p.collision_layer = RIDER_LAYERS[p.costume]
	p.collision_mask = 3 | (_crew_layers & ~p.collision_layer)
	p.can_sleep = false

	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(p.axis.length(),width)
	collision.rotation = p.axis.angle()
	collision.shape = shape
	p.add_child(collision)
	var rel := seat + 0.5*(a+b)
	p.transform = global_transform.affine_inverse() * _hull.global_transform * Transform2D(0.0,rel)
	var offset := rel.rotated(_hull.global_rotation)
	p.linear_velocity = _hull.linear_velocity + _hull.angular_velocity * Vector2(-offset.y,offset.x)
	p.angular_velocity = _hull.angular_velocity
	add_child(p)
	r.parts.append(p)
	return p

func _pin(r: Rider, parent: RigidBody2D, child: Part, point: Vector2) -> PinJoint2D:
	var pin := PinJoint2D.new()
	pin.position = to_local(_hull.to_global(point))
	# Springs below provide compliance without hard angular stops.
	add_child(pin)
	pin.node_a = pin.get_path_to(parent)
	pin.node_b = pin.get_path_to(child)
	r.pins.append(pin)
	r.parents[child.get_instance_id()] = pin
	return pin

func _seat(at: Vector2) -> Rider:
	var r := Rider.new()
	r.is_bow = at.x > 0.0 if _crew_layers==HEAVY_CREW_MASK else _riders.size()==1
	r.vest = _part(r,at,"vest",Vector2.ZERO,Vector2(0,-11),7.5,0.42)
	r.face = _part(r,at,"face",Vector2(0,-11),Vector2(0,-19),7.8,0.14)
	r.seat = _pin(r,_hull,r.vest,at)
	_pin(r,r.vest,r.face,at+Vector2(0,-11))
	for far: bool in [true,false]:
		var knee := Vector2(6,-3) if far else Vector2(5,-4)
		var ankle := knee + (Vector2(4,6) if far else Vector2(2,7))
		var thigh := _part(r,at,"thigh",Vector2.ZERO,knee,3.6,0.082,far)
		var calf := _part(r,at,"calf",knee,ankle,3.1,0.055,far)
		_pin(r,r.vest,thigh,at)
		_pin(r,thigh,calf,at+knee)
		var shoulder := Vector2(1,-8.5) if far else Vector2(-2,-8.5)
		var elbow := shoulder + (Vector2(4,3) if far else Vector2(1,5))
		var wrist := elbow + (Vector2(5,-3) if far else Vector2(5,-2))
		var sleeve := _part(r,at,"sleeve",shoulder,elbow,2.9,0.042,far)
		var hand := _part(r,at,"hand",elbow,wrist,2.5,0.034,far)
		_pin(r,r.vest,sleeve,at+shoulder)
		_pin(r,sleeve,hand,at+elbow)
	# Paint farther limbs behind the jacket without crossing the hull's z layer.
	move_child(r.vest, get_child_count()-6)
	move_child(r.face, get_child_count()-1)
	return r

func setup(hull: RigidBody2D, seats: Array[Vector2], water: Callable, heavy := false) -> void:
	if not _riders.is_empty(): dispose()
	_hull = hull
	_water = water
	_gravity_scale = G / maxf(0.01,float(ProjectSettings.get_setting("physics/2d/default_gravity",980.0)))
	var four := heavy and seats.size()==4
	_crew_layers = HEAVY_CREW_MASK if four else STOCK_CREW_MASK
	var front := 0
	for i in range(mini(4 if four else 2,seats.size())):
		_riders.append(_seat(seats[i]))
		if seats[i].x > seats[front].x: front = i
	if _riders.size() >= 3: _riders[front].is_exposed_front = true

func total() -> int:
	return _riders.size()

func aboard() -> int:
	var count := 0
	for r: Rider in _riders:
		if r.seat != null: count += 1
	return count

# Counts lost restraints. A loose rider can still bounce on the deck.
# splash_positions() confirms actual first water entries of loose riders.
func overboard() -> int:
	return _riders.size() - aboard()

func splash_positions() -> PackedVector2Array:
	var result := _spray
	_spray = PackedVector2Array()
	return result

func _release(r: Rider) -> void:
	if r.seat == null: return
	PhysicsServer2D.joint_clear(r.seat.get_rid())
	r.pins.erase(r.seat)
	r.seat.queue_free()
	r.seat = null
	r.shock = 1.0

# Airborne limbs loosen, but the seat never releases on time alone.
func float_time(seconds: float) -> void:
	_weightless = smoothstep(0.16,0.46,seconds) * (0.45 if _braced else 1.0)

func _unseat(r: Rider, recoil: float) -> void:
	if r.seat == null: return
	_release(r)
	# Outward-canted seats. The hull receives the opposite reaction.
	var normal := Vector2(0.22 if r.is_bow else -0.18,-1.0).normalized()
	var impulse := normal.rotated(_hull.global_rotation) * recoil
	r.vest.apply_central_impulse(impulse)
	_hull.apply_impulse(-impulse,r.vest.global_position-_hull.global_position)

func release_all() -> void:
	for r: Rider in _riders: _release(r)

# A single measured hull strike can throw the riders. This bounded arcade
# seat rebound also pushes back through the hull at the point of release.
func impact(severity: float, landing_airtime := 0.0) -> void:
	# Make a long flight slightly harder to recover, but only once real
	# landing load is present. Braced crews absorb more, as before.
	var air_penalty := smoothstep(0.26,1.0,landing_airtime) * (0.04 if _braced else 0.085)
	for r: Rider in _riders:
		if r.seat == null: continue
		var bow := r.is_bow
		r.shock = maxf(r.shock,minf(severity,1.0))
		var threshold := (1.22 if not bow else 1.02) + (0.48 if _braced else 0.0) - air_penalty
		if r.is_exposed_front: threshold -= (0.08 if _braced else 0.13)
		if severity < threshold: continue
		_unseat(r,minf(118.0,64.0 * severity))

# One confirmed prop strike releases all the original robot bodies.
func shatter_robot(rider_id: int, part_index: int, point: Vector2, speed: float) -> Dictionary:
	if rider_id < 0 or rider_id >= _riders.size(): return {}
	var r := _riders[rider_id]
	if r.seat != null or r.root_broken or part_index < 0 or part_index >= r.parts.size(): return {}
	r.root_broken = true
	var piece := r.parts[part_index]
	var receipt := {"rider":rider_id,"part_index":part_index,"part":piece.kind,
		"body_id":piece.get_instance_id(),"start_pose":piece.global_transform,
		"start_velocity":piece.linear_velocity,"pins_before":r.pins.size()}
	for pin in r.pins:
		PhysicsServer2D.joint_clear(pin.get_rid())
		pin.queue_free()
	r.pins.clear()
	r.parents.clear()
	var ids: Array[int] = []
	var kicks: Array[Vector2] = []
	var phase := (r.vest.global_position-point).angle()
	var power := clampf(320.0+speed*0.75,355.0,530.0)
	for i in r.parts.size():
		var body := r.parts[i]
		body.detached = true
		body.collision_layer = ROBOT_DEBRIS_LAYER
		body.collision_mask = 2
		body.angular_damp = 0.8
		var kick := Vector2.from_angle(phase+TAU*float(i)/float(r.parts.size())) * power * (0.78+0.11*float(i%4))
		body.apply_central_impulse(kick * body.mass)
		body.angular_velocity += (13.0 + float(i%4)*3.0) * (1.0 if i%2==0 else -1.0)
		body.self_modulate = Color(1.24,1.26,1.35)
		body.queue_redraw()
		ids.append(body.get_instance_id())
		kicks.append(kick)
	receipt["part_ids"] = ids
	receipt["kicks"] = kicks
	receipt["pins_after"] = r.pins.size()
	return receipt

func _spring(a: RigidBody2D, b: Part, stiffness: float, damping: float, goal := 0.0) -> void:
	if b.detached or (a is Part and a.detached): return
	var err := angle_difference(b.global_rotation,a.global_rotation + goal)
	var torque := stiffness*err + damping * (a.angular_velocity-b.angular_velocity)
	b.apply_torque(torque)
	a.apply_torque(-torque)

func _float_part(p: Part) -> void:
	var level := float(_water.call(p.global_position.x))
	var depth := p.global_position.y - level
	var wet := clampf((depth+3.0)/6.0,0.0,1.0)
	if wet > 0.0:
		var buoyancy := 0.78 if p.detached else (3.7 if p.kind == "vest" else 0.98)
		var drag := -p.linear_velocity * (2.6 if p.detached else 5.5)
		p.apply_central_force(drag * p.mass * wet)
		var collar := p.global_transform.y * -3.1 if p.kind == "vest" else Vector2.ZERO
		p.apply_force(Vector2.UP * (G * buoyancy * p.mass * wet),collar)
		p.apply_torque(-p.angular_velocity * p.inertia * 4.0 * wet)

func tick(delta: float, bracing: bool) -> void:
	_braced = bracing
	for r: Rider in _riders:
		r.shock = maxf(0.0,r.shock-delta*1.7)
		var held := r.seat != null
		if held:
			_spring(_hull,r.vest,8600.0 if bracing else 5300.0,700.0 if bracing else 490.0,
				0.13 if bracing else -0.08 - 0.27 * _weightless)
		_spring(r.vest,r.face,220.0,15.0)
		for i in range(2,10,4):
			var thigh: Part = r.parts[i]
			var calf: Part = r.parts[i+1]
			var arm: Part = r.parts[i+2]
			var hand: Part = r.parts[i+3]
			if held:
				_spring(r.vest,thigh,610.0,38.0,-0.10 - 0.48 * _weightless)
				_spring(thigh,calf,135.0,9.0,-0.72 * _weightless)
				_spring(r.vest,arm,180.0,14.0,(-0.17 if bracing else -0.45-r.shock) - 1.50 * _weightless)
				_spring(arm,hand,75.0,5.0,-0.16 * _weightless)
			else:
				# Small residual torques resist spinning without immobilising
				# the passenger when their seat lets go.
				_spring(r.vest,thigh,95.0,11.0,1.45)
				_spring(thigh,calf,54.0,5.0,-1.05)
				_spring(r.vest,arm,20.0,3.2,0.3)
				_spring(arm,hand,22.0,2.4,0.9)
		if not held:
			for p: Part in r.parts: _float_part(p)
			var pos := r.vest.global_position
			if not r.splashed and pos.y >= float(_water.call(pos.x))-1.0:
				r.splashed = true
				_spray.append(pos)
		var alarm := (held and _weightless > 0.5) or r.shock > 0.5 or (not held and not r.splashed)
		if r.face.startled != alarm:
			r.face.startled = alarm
			r.face.queue_redraw()

func dispose() -> void:
	for r: Rider in _riders:
		for pin: PinJoint2D in r.pins:
			if is_instance_valid(pin):
				PhysicsServer2D.joint_clear(pin.get_rid())
				pin.queue_free()
		for p: Part in r.parts:
			p.collision_layer = 0
			p.collision_mask = 0
			p.queue_free()
	_riders.clear()
	_spray.clear()
	_hull = null
	_water = Callable()
	_braced = false
	_weightless = 0.0
