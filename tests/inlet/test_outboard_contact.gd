extends SceneTree
const Contact := preload("res://scripts/inlet/outboard_contact.gd")
var fails := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func expect(test: bool, label: String) -> void:
	checks += 1
	if not test:
		fails += 1
		push_error(label)

func _hit(p: RigidBody2D, a: Vector2, b: Vector2, powered: bool, released: bool) -> Array[Dictionary]:
	var d := Contact.new()
	var rows: Array[Dictionary] = [{"body":p,"part":"vest","passenger":0,"released":released}]
	var space := p.get_world_2d().direct_space_state
	d.observe(space,a,powered,rows,1,1.0/60.0)
	var events := d.observe(space,b,powered,rows,2,1.0/60.0)
	expect(d.observe(space,a,powered,rows,3,1.0/60.0).is_empty(),"repeat must not produce a new event")
	return events

func _run() -> void:
	var p:=RigidBody2D.new()
	p.freeze=true
	p.collision_layer=4
	p.collision_mask=0
	var node:=CollisionShape2D.new()
	var shape:=RectangleShape2D.new()
	shape.size=Vector2(7,10)
	node.shape=shape
	p.add_child(node)
	root.add_child(p)
	for i in 3: await physics_frame
	var events:=_hit(p,Vector2(-24,0),Vector2(24,0),true,true)
	expect(events.size()==1,"a true swept contact against native rider shape must hit")
	if events.size()==1:
		expect(events[0].passenger==0 and events[0].part=="vest" and absf(events[0].point.x)<=5.0,"actual collider contact point/custody")
	expect(_hit(p,Vector2(-24,12),Vector2(24,12),true,true).is_empty(),"native shape near miss stays clear")
	expect(_hit(p,Vector2(-24,0),Vector2(24,0),false,true).is_empty(),"unpowered stroke refused")
	expect(_hit(p,Vector2(-24,0),Vector2(24,0),true,false).is_empty(),"seated rider refused")
	expect(_hit(p,Vector2(-0.2,0),Vector2(0.2,0),true,true).is_empty(),"low closing speed refused even in overlap")
	p.queue_free()
	await process_frame
	print("OUTBOARD CONTACT CHECKS ",checks," FAILURES ",fails)
	quit(int(fails>0))
