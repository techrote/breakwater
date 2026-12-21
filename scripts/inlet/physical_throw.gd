extends Node2D
## Fictional salvage chunks. Native collider contacts alone may disable actors.
const LIVE_LIMIT := 8
const LIFETIME := 100
const COOL_TICKS := 10
const SALVAGE_LAYER := 64
const ENEMY_LAYER := 16
const HIT_SPEED := 105.0

class Salvage extends RigidBody2D:
	var age := 0
	var last_velocity := Vector2.ZERO
	func _draw() -> void:
		var verts := PackedVector2Array([Vector2(-6,-1),Vector2(-2,-5),Vector2(5,-3),Vector2(6,3),Vector2(-3,5)])
		draw_colored_polygon(verts,Color("242b36"))
		draw_polyline(PackedVector2Array([verts[0],verts[1],verts[2],verts[3]]),Color("a6b8b1"),1.5)
		draw_line(Vector2(-2,0),Vector2(4,1),Color("8fe2d2"),1.0)

var throw_count := 0
var hit_count := 0
var contact_count := 0
var _cooldown := 0
var _active: Array[Salvage] = []
var _target_velocity := {}

func can_throw() -> bool:
	return _cooldown<=0 and _active.size()<LIVE_LIMIT


func throw_forward(hull: RigidBody2D) -> bool:
	return _spawn(hull,Vector2(1.0,-0.28).normalized().rotated(hull.global_rotation))

func throw_towards(hull: RigidBody2D, aim_world: Vector2) -> bool:
	var socket := hull.to_global(Vector2(12,-14))
	var offset := aim_world-socket
	if not offset.is_finite() or offset.length_squared()<1.0:
		return throw_forward(hull)
	return _spawn(hull,offset.normalized())

func throw_at(hull: RigidBody2D, aim_world: Vector2) -> bool:
	return throw_towards(hull,aim_world)

func _spawn(hull: RigidBody2D, direction: Vector2) -> bool:
	if not can_throw():
		return false
	var item := Salvage.new()
	item.collision_layer=SALVAGE_LAYER
	item.collision_mask=ENEMY_LAYER
	item.contact_monitor=true
	item.max_contacts_reported=6
	item.continuous_cd=RigidBody2D.CCD_MODE_CAST_SHAPE
	item.can_sleep=false
	item.mass=0.18
	item.gravity_scale=0.65
	var shape:=CircleShape2D.new()
	shape.radius=5.0
	var collider:=CollisionShape2D.new()
	collider.shape=shape
	item.add_child(collider)
	var origin := hull.to_global(Vector2(12,-14))
	item.position=to_local(origin+direction*12.0)
	item.rotation=direction.angle()-global_rotation
	item.linear_velocity=hull.linear_velocity+direction*420.0
	item.last_velocity=item.linear_velocity
	item.angular_velocity=5.8*(-1.0 if direction.x<0.0 else 1.0)
	add_child(item)
	_active.append(item)
	throw_count+=1
	_cooldown=COOL_TICKS
	return true

func _retire(i: int) -> void:
	var item := _active[i]
	item.set_deferred("collision_layer",0)
	item.set_deferred("collision_mask",0)
	item.queue_free()
	_active.remove_at(i)

# Read only contacts already delivered by the last native frame. Do not tick
# the salvage clock or treat the just-created click body as an observed hit.
func harvest_contacts(hazards: Node, skip_new := false) -> void:
	for i in range(_active.size()-1,-1,-1):
		var item:=_active[i]
		if skip_new and item.age==0: continue
		for other: Node2D in item.get_colliding_bodies():
			if not other is RigidBody2D or (other.collision_layer & ENEMY_LAYER)==0:
				continue
			contact_count+=1
			var target_velocity: Vector2=_target_velocity.get(other.get_rid(),other.linear_velocity)
			if (item.last_velocity-target_velocity).length()>=HIT_SPEED:
				if is_instance_valid(hazards) and hazards.disable_by_salvage(other):
					hit_count+=1
			_retire(i)
			break

func step(hazards: Node, harvest := true) -> void:
	if harvest: harvest_contacts(hazards)
	_cooldown=maxi(0,_cooldown-1)
	var next_velocities := {}
	if is_instance_valid(hazards) and hazards.has_method("targets"):
		for target: Dictionary in hazards.targets():
			var body: RigidBody2D=target.body
			next_velocities[body.get_rid()]=body.linear_velocity
	for i in range(_active.size()-1,-1,-1):
		var item:=_active[i]
		item.age+=1
		if item.age>=LIFETIME:
			_retire(i)
		else:
			item.last_velocity=item.linear_velocity
	_target_velocity=next_velocities