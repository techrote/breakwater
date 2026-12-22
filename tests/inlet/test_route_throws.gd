extends SceneTree
## Normal Fowl Play starts. Drives production native mechanics with a fixed
## test pilot, not GUI input. Input dispatch is checked in test_ordnance.gd.
const Run := preload("res://scripts/inlet/crossing.gd")
const Throw := preload("res://scripts/inlet/physical_throw.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	for mode: String in ["no_throw","forward","aimed","bad_aim"]:
		var s := Run.new()
		root.add_child(s)
		s.prepare(3,0)
		var o := Throw.new()
		s.add_child(o)
		var live_ticks := 0
		var fired := false
		var target: RigidBody2D
		var shot_tick := -1
		var hit_tick := -1
		var aim := Vector2.ZERO
		for i in 290:
			await physics_frame
			var b := s.hull
			var h := s.hazards
			var ts := h.targets()
			if not ts.is_empty():
				live_ticks += 1
				if live_ticks == 9:
					target = ts[0].body
					shot_tick = i
					aim = target.position + target.linear_velocity*0.18 - Vector2(0.,110. if mode=="aimed" else 12.)
					if mode=="forward":
						fired=o.throw_forward(b)
					elif mode!="no_throw":
						fired=o.throw_towards(b,aim)
			var trim := clampf((-.10-b.rotation)*2.-b.angular_velocity*.40,-1.,1.)
			o.harvest_contacts(h, true)
			s.step(minf(.60,h.care_throttle(b.position.x)),trim,true)
			o.step(h, false)
			if o.hit_count > 0 and hit_tick < 0: hit_tick=s.tick
		var expected := mode in ["forward","aimed"]
		if (shot_tick<0 or fired!=(mode!="no_throw") or o.throw_count!=int(mode!="no_throw")
				or o.hit_count!=int(expected) or o.contact_count!=int(expected)
				or h_wreck(s)!=int(expected) or s.crew.aboard()!=2
				or (not expected and not is_instance_valid(target))):
			failures+=1
			push_error("Natural Fowl Play throw case failed: "+mode)
		print("FOWL_ROUTE ",mode," shot_tick=",shot_tick," arc_impact_tick=",hit_tick," aim=",aim,
			" contacts=",o.contact_count," hits=",o.hit_count," wrecks=",s.hazards.wrecks,
			" crew=",s.crew.aboard())
		s.queue_free()
		await process_frame
	print("FOWL_ROUTE failures=",failures)
	quit(int(failures>0))

func h_wreck(s: Run) -> int:
	return s.hazards.wrecks.count(0)
