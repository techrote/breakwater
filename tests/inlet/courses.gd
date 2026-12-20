extends SceneTree
const Run := preload("res://scripts/inlet/crossing.gd")
const Sea := preload("res://scripts/inlet/swell.gd")
const Hazard := preload("res://scripts/inlet/hazards.gd")
const PAR := [33.0,39.0]
var failures := 0
var cap := 0.70
var careful_only := false
var cases: Array[Vector3i] = []
var stage: Run
var trial: Vector3i

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		push_error(why)

func _initialize() -> void:
	var start := 3
	var stop := Sea.NAMES.size()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--start="): start = clampi(arg.get_slice("=",1).to_int(),3,Sea.NAMES.size()-1)
		if arg.begins_with("--stop="): stop = clampi(arg.get_slice("=",1).to_int(),4,Sea.NAMES.size())
		if arg.begins_with("--cap="): cap = clampf(arg.get_slice("=",1).to_float(),0.50,0.70)
		if arg=="--care-only": careful_only = true
	if "--first-three" in OS.get_cmdline_user_args():
		start = 0
		stop = 3
		careful_only = true
	check(Sea.NAMES.size()==18 and Sea.NAMES.size()==Sea.LENGTHS.size(), "missing courses")
	check(Sea.THEMES.size()==18 and Sea.BRIEFS.size()==18, "missing course art or brief")
	check(Hazard.SCHEDULE.size()==18 and Sea.PAR.size()==18 and Sea.LIMITS.size()==18,"missing course rules")
	for r in range(start,stop):
		_check_lane(r)
		if r in [3,4]: check(Run.PAR[r]==PAR[r-3],"original expansion par preserved")
		check(Run.PAR[r]<Sea.LIMITS[r],"course par before deadline")
		for b in (3 if r in [3,4] else 1):
			for style in ([1] if careful_only else [0,1]):
				cases.append(Vector3i(r,b,style))
	_next.call_deferred()

func _check_lane(route: int) -> void:
	var s:=Sea.new(route)
	var last_x:=Run.START
	for marker: Array in Hazard.SCHEDULE[route]:
		var x:=float(marker[0])
		check(x>last_x+300 and x+300<s.finish,"actor spawn ordering or finish clearance")
		check(int(marker[1]) in [Hazard.SHARK,Hazard.GULL,Hazard.BEAM],"registered native enemy kind")
		last_x=x

func _next() -> void:
	if cases.is_empty():
		print("COURSE TEST FAILURES ",failures)
		quit(int(failures>0))
		return
	trial = cases.pop_front()
	stage = Run.new()
	root.add_child(stage)
	stage.prepare(trial.x,trial.y)

func _physics_process(_dt: float) -> bool:
	if not is_instance_valid(stage): return false
	var b := stage.hull
	var care := trial.z == 1
	var gas := cap if care else 1.0
	var trim := clampf((-0.10-b.rotation)*2.0-b.angular_velocity*0.40,-1,1) if care else 0.0
	var lane := stage.hazards
	if care and lane!=null: gas = minf(cap,lane.care_throttle(b.position.x))
	stage.step(gas,trim,care)
	if stage.done.is_empty(): return false
	var marker_count: int = lane.fired.size() if lane!=null else 0
	var contacts: int = lane.contacts if lane!=null else 0
	var swats: int = lane.swats if lane!=null else 0
	print("COURSE ",trial," ",stage.done," ticks ",stage.tick," held ",stage.crew.aboard(),
		" stars ",stage.stars," markers ",marker_count," contacts ",contacts,
		" swats ",swats," speed ",stage.fastest," x ",b.position.x)
	if trial.y == 0:
		if care:
			check(stage.done=="HOME" and stage.crew.aboard()==2,"careful Inlet Runner can finish with both on course %d"%trial.x)
			check(marker_count==Hazard.SCHEDULE[trial.x].size(),"safe line visits every marker")
			check(stage.stars>=2,"clean finish unlocks cleanliness star")
	stage.queue_free()
	stage = null
	_next.call_deferred()
	return false
