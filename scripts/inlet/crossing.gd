extends Node2D
const Sea := preload("res://scripts/inlet/swell.gd")
const Hull := preload("res://scripts/inlet/hull.gd")
const Crew := preload("res://scripts/inlet/crew.gd")
const Hazards := preload("res://scripts/inlet/hazards.gd")
const OutboardContact := preload("res://scripts/inlet/outboard_contact.gd")
signal outboard_strike(event: Dictionary)
signal robot_cable_snap(event: Dictionary)
var outboard_strikes: Array[Dictionary] = []
var outboard_contacts: Array[Dictionary] = []
var robot_breakaways: Array[Dictionary] = []
var _outboards: Array[OutboardContact] = []
var _struck_riders: Dictionary = {}
var hazards: Hazards
var sea: Sea
var hull: Hull
var crew: Crew
var tick := 0
var done := ""
# Optional jobs only; normal courses use the existing open finish.
var home_gate := Callable()
var max_air := 0.0
var airtime := 0.0
var impacts := 0
var peak := 0.0
var worst := 0.0
var fastest := 0.0
var braced := false
var launched := false
var toast := ""
var toast_time := 0.0
var distance := 0.0
var split := 0
var stars := 0
var loss_cause := ""
var first_loss_tick := -1
var split_ticks: Array[int] = []
var split_delta_text := ""
var splash := PackedVector2Array()
var _over := 0.0
var _was_aboard := 2
const START := 138.0
const PAR := Sea.PAR

func prepare(route: int, craft: int, practice_start := 0, outer_bar := false, heavy_crew := false, lee_tow := false) -> void:
	# This special course is opt-in; campaign and Survey keep stock craft/sea.
	if craft < 0 or craft > (3 if outer_bar else 2):
		craft = 0
	sea = Sea.new(route,outer_bar,lee_tow,heavy_crew)
	var spawn := lerpf(START,sea.finish,clampi(practice_start,0,3)*0.25)
	distance = (spawn-START)/(sea.finish-START)
	split = clampi(practice_start,0,3)
	sea.update(0.0,spawn)
	hull = Hull.new()
	hull.setup(craft)
	hull.helm.rescue_pitch_curve = craft == 3 or (craft == 2 and not ("--classic-helm" in OS.get_cmdline_user_args()))
	hull.position = Vector2(spawn,(sea.height(spawn) if practice_start>0 else Sea.LEVEL)-3.0)
	add_child(hull)
	crew = Crew.new()
	add_child(crew)
	var four := outer_bar and craft==3 and heavy_crew
	if four:
		hull.seats.assign([Vector2(-54,-13),Vector2(-21,-13),Vector2(12,-13),Vector2(45,-13)])
		hull.collision_mask |= Crew.HEAVY_CREW_MASK
	crew.setup(hull,hull.seats,sea.height,four)
	_outboards.clear()
	_struck_riders.clear()
	for ignored in hull.outboard_housings():
		_outboards.append(OutboardContact.new(crew.total()))
	_was_aboard = crew.total()
	if not Hazards.SCHEDULE[route].is_empty():
		hazards = Hazards.new()
		hazards.setup(sea)
		if practice_start>0: hazards.prime_before(spawn)
		add_child(hazards)

func say(s: String, duration := 1.5) -> void:
	toast = s
	toast_time = duration

func _loss_if_changed(before: int, reason: String) -> void:
	if first_loss_tick<0 and crew.aboard()<before:
		first_loss_tick = tick
		loss_cause = reason

func _finish(reason: String) -> void:
	done = reason
	if reason == "HOME":
		stars = 1 + int(crew.aboard() == crew.total()) + int(tick <= float(PAR[sea.route])*60.0)

func step(gas: float, trim: float, brace: bool, moving_action := false, stern_boost := false, stern_dive := false) -> void:
	outboard_strikes.clear()
	if done != "": return
	const DT := 1.0/60.0
	var b := hull
	if launched or moving_action or absf(gas) + absf(trim) > 0.0:
		launched = true
		tick += 1
	sea.update(tick * DT,b.position.x)
	braced = brace
	toast_time = maxf(0.0,toast_time-DT)
	if b.position.x < START-35 and gas < 0.0: gas = 0.0
	if b.position.x < START-45:
		b.apply_central_force(Vector2.RIGHT*b.mass*clampf((START-45-b.position.x)*12.0 - b.linear_velocity.x*5.0,0,380))
	var boost_count := b.stern_boost_count
	b.sail(sea,DT,gas,trim,brace,stern_boost,stern_dive)
	if not launched and b.stern_boost_count != boost_count:
		launched = true
		tick += 1
	crew.tick(DT,brace)
	for event in crew.take_tear_events():
		event["tick"] = tick
		robot_cable_snap.emit(event.duplicate())
	crew.float_time(b.air_time)
	var before := crew.aboard()
	if launched: _observe_outboard(DT)
	splash = crew.splash_positions()
	if not launched: return
	distance = clampf((b.position.x-START) / (sea.finish-START),0,1)
	var hazard_notice := ""
	if hazards != null:
		before = crew.aboard()
		hazard_notice = hazards.step(b,crew,tick,brace)
		if not hazards.last_loss_source.is_empty():
			_loss_if_changed(before,hazards.last_loss_source)
	var deg := absf(wrapf(rad_to_deg(b.rotation),-180.0,180.0))
	peak = maxf(peak,deg)
	fastest = maxf(fastest,b.linear_velocity.x)
	max_air = maxf(b.air_time,max_air)
	if b.air_time>0: airtime += DT
	var before_landing := crew.aboard()
	if b.landing_force > 0.28:
		crew.impact(b.landing_force,b.landing_airtime)
		_loss_if_changed(before_landing,"HARD LANDING")
	if b.impact > 0.28:
		impacts += 1
		worst = maxf(b.impact,worst)
		if before_landing == crew.aboard() and toast_time <= 0.0:
			if b.last_air > 0.28 and b.impact < 1.03: say("CLEAN LANDING",1.0)
			elif b.impact >= 1.0 and brace: say("STRAPS HELD",0.75)
	if deg >= 112.0:
		_over += DT
		if _over > 0.24:
			before = crew.aboard()
			crew.release_all()
			_loss_if_changed(before,"HULL INVERSION")
	else:
		_over = 0.0
	if crew.aboard() < _was_aboard:
		say("CREW OVERBOARD" if crew.aboard()>0 else "NO CREW HELD",1.8)
		_was_aboard = crew.aboard()
	while split < 3 and distance > 0.25*float(split+1):
		split += 1
		split_ticks.append(tick)
		if toast_time<=0.0: say(["OUTER BAR","HALFWAY","LAST SET"][split-1],0.85)
	if not hazard_notice.is_empty() and crew.aboard()==before: say(hazard_notice,0.85)
	if _over > 1.2 or b.position.y > 420:
		_finish("CAPSIZED")
	elif b.position.x >= sea.finish and deg < 65.0 and b.wet > 0.08 and (not home_gate.is_valid() or bool(home_gate.call())):
		_finish("HOME")
	elif tick >= 60*Sea.LIMITS[sea.route]:
		_finish("TOWED")

func _exit_tree() -> void:
	if is_instance_valid(crew): crew.dispose()

func _observe_outboard(dt: float) -> void:
	var rows: Array[Dictionary] = []
	for i in crew._riders.size():
		var rider = crew._riders[i]
		for part_index in rider.parts.size():
			var part: Crew.Part = rider.parts[part_index]
			if part.detached: continue
			rows.append({"passenger":i,"body":part,"part":part.kind,"part_index":part_index,"released":rider.seat==null})
	var candidates: Dictionary = {}
	var throttle := absf(hull.pilot.throttle)
	var housings := hull.outboard_housings()
	for i in housings.size():
		var point := hull.outboard_rotor_world(housings[i])
		var running := throttle >= 0.09 and point.y >= sea.height(point.x)+0.65
		var spin := (52.0+88.0*throttle) if running else 0.0
		for event in _outboards[i].observe(get_world_2d().direct_space_state,point,running,rows,tick,dt,spin):
			var rider := int(event.rider)
			if _struck_riders.has(rider): continue
			event["rotor"] = i
			if not candidates.has(rider) or float(event.fraction) < float(candidates[rider].fraction):
				candidates[rider] = event
	var ids := candidates.keys()
	ids.sort()
	for rider in ids:
		_struck_riders[rider] = true
		var event: Dictionary = candidates[rider]
		outboard_strikes.append(event)
		outboard_contacts.append(event.duplicate())
		var housing: int = housings[int(event.rotor)]
		var rotor := hull.outboard_rotor_world.bind(housing)
		var breakaway := crew.shatter_robot(rider,int(event.part_index),Vector2(event.point),float(event.relative_speed),rotor,tick)
		if not breakaway.is_empty():
			breakaway["tick"] = tick
			robot_breakaways.append(breakaway)
		outboard_strike.emit(event.duplicate())
