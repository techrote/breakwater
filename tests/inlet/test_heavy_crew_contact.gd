extends SceneTree
# Schematic native-shape sweeps over actual Crew-created detached passengers.
# Repositioned frozen fixtures test custody/filtering, not full-route strikes.
const Crew := preload("res://scripts/inlet/crew.gd")
const Hull := preload("res://scripts/inlet/hull.gd")
const Contact := preload("res://scripts/inlet/outboard_contact.gd")
const DT := 1.0 / 60.0
var checks := 0
var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		push_error(label)

func _water(_x: float) -> float:
	return 500.0

func _rows(crew: Node) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(crew.total()):
		var r = crew._riders[i]
		for p: RigidBody2D in r.parts:
			out.append({"body":p,"part":p.get("kind"),"passenger":i,"released":r.seat==null})
	return out

func _observe(d, rows: Array[Dictionary], a: Vector2, b: Vector2) -> Array[Dictionary]:
	var space := root.world_2d.direct_space_state
	d.observe(space,a,true,rows,1,DT)
	return d.observe(space,b,true,rows,2,DT)

func _run() -> void:
	var hull := Hull.new()
	hull.setup(3)
	hull.freeze = true
	hull.position = Vector2(-750,0)
	root.add_child(hull)
	var crew := Crew.new()
	root.add_child(crew)
	var seats: Array[Vector2] = [Vector2(-60,-13),Vector2(-20,-13),Vector2(20,-13),Vector2(60,-13)]
	crew.setup(hull,seats,_water,true)
	_expect(crew.total()==4 and crew.aboard()==4,"four actual seat joint owners")
	if crew.total()!=4:
		quit(1)
		return

	# Detach actual seat joints before posing the fixture. Put all other parts
	# outside the swept area; individual overlapping signatures can't fake a hit.
	crew.release_all()
	_expect(crew.aboard()==0 and crew.overboard()==4,"four actual seats released")
	var expected_layers := [4,8,128,256]
	var expected_masks := [395,391,271,143]
	for i: int in 4:
		var r = crew._riders[i]
		for j: int in r.parts.size():
			var p: RigidBody2D = r.parts[j]
			p.freeze = true
			p.global_position = Vector2(500+i*500+j*25,300)
		_expect(r.vest.collision_layer==expected_layers[i] and r.face.collision_layer==expected_layers[i]
			and r.vest.collision_mask==expected_masks[i],"native rider layer/mask "+str(i))
		r.vest.global_position = Vector2(i*40,0)
		r.face.global_position = Vector2(i*40+16,0)
	for _i: int in 4:
		await physics_frame

	var rows := _rows(crew)
	var wide := Contact.new(4)
	var all := _observe(wide,rows,Vector2(-16,0),Vector2(155,0))
	_expect(all.size()==4,"simultaneous native sweep reports 4 distinct riders, not 8 part hits")
	if all.size()==4:
		for i: int in 4:
			_expect(all[i].passenger==i and all[i].part=="vest" and absf(all[i].point.x-i*40)<=5.0,
				"custody and earliest native part for rider "+str(i))
	_expect(wide.observe(root.world_2d.direct_space_state,Vector2(-16,0),true,rows,3,DT).is_empty(),
		"return sweep cannot re-emit a contacted rider")
	var legacy := _observe(Contact.new(),rows,Vector2(-16,0),Vector2(155,0))
	_expect(legacy.size()==2,"default detector remains bounded at two even on a four-rider fixture")
	_expect(_observe(Contact.new(4),rows,Vector2(-16,25),Vector2(155,25)).is_empty(),
		"parallel pass outside native collider bounds stays clear")

	# Select the additional riders alone, so success cannot be explained by a
	# stock layer hitting or by another row carrying an extra rider's index.
	var extra: Array[Dictionary] = []
	for row: Dictionary in rows:
		if row.passenger>=2:
			extra.append(row)
	var bits := _observe(Contact.new(4),extra,Vector2(65,0),Vector2(155,0))
	_expect(bits.size()==2 and bits[0].passenger==2 and bits[1].passenger==3,
		"native extra-only layer 128 and 256 independently permit released hits")
	crew.dispose()
	crew.queue_free()
	hull.queue_free()
	await process_frame
	print("HEAVY CREW CONTACT CHECKS ",checks," FAILURES ",fails)
	quit(int(fails>0))