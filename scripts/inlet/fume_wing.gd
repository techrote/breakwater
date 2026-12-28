extends RefCounted
## Actual Fume Bank rescue, with a bonus for a native bow contact and settled landing.
const CrewSling := preload("res://scripts/inlet/crew_sling.gd")
const APPROACH := 1680.0
const LIFT := 1950.0
const SETTLE := 2170.0
const EXIT_OPEN := 2540.0
const EXIT_CLOSE := 2810.0
const TARGET := 2
const HOLD_TICKS := 12
const HOLD_TRAVEL := 12.0

var recovery: CrewSling
var target := RID()
var swat_tick := -1
var stable_ticks := 0
var stable_origin := 0.0
var bank_tick := -1
var crossed_approach := false
var last_tick := -1
var jet_count := 0
var exit_tick := -1
var exit_airborne := false
var exit_bank_tick := -1
var exit_stable := 0
var exit_origin := 0.0

func step(run: Node) -> void:
	if not run.launched or run.tick<=last_tick: return
	last_tick = run.tick
	if recovery!=null:
		recovery.watch_overboard()
		if run.done.is_empty(): recovery.step()
		elif recovery.rider!=null: recovery.finish()
	var hull: RigidBody2D = run.hull
	_step_jet_exit(run,hull)
	crossed_approach = crossed_approach or hull.position.x>=LIFT
	if not target.is_valid():
		for row: Dictionary in run.hazards.targets():
			if int(row.id)==TARGET:
				target = row.body.get_rid()
				break
	var hit: Dictionary = run.hazards.last_bow_swat
	if swat_tick<0 and not hit.is_empty() and int(hit.id)==TARGET and int(hit.tick)==run.tick and target.is_valid() and hit.rid==target \
			and float(hull.get("air_time"))>=0.04 and float(hull.get("wet"))<0.12 and not hull.get("stern_supported"):
		swat_tick = run.tick
	if bank_tick>=0 or swat_tick<0 or run.tick<=swat_tick or run.tick-swat_tick>180 or run.crew.aboard()!=run.crew.total(): return
	var stable: bool = run.braced and hull.get("stern_supported") and float(hull.get("wet"))>=0.12 \
		and absf(wrapf(hull.rotation,-PI,PI))<0.45 and hull.linear_velocity.x>=15.0
	if not stable:
		stable_ticks=0
		return
	if stable_ticks==0: stable_origin=hull.position.x
	stable_ticks+=1
	if stable_ticks>=HOLD_TICKS and hull.position.x-stable_origin>=HOLD_TRAVEL:
		bank_tick=run.tick

func _step_jet_exit(run: Node, hull: RigidBody2D) -> void:
	var fired: bool = int(hull.get("stern_boost_count"))>jet_count
	jet_count = int(hull.get("stern_boost_count"))
	if bank_tick<0 or exit_bank_tick>=0 or run.crew.aboard()!=run.crew.total(): return
	if fired and exit_tick<0 and run.braced and hull.position.x>=EXIT_OPEN and hull.position.x<=EXIT_CLOSE:
		exit_tick = run.tick
	if exit_tick<0: return
	if not hull.get("stern_supported") and float(hull.get("air_time"))>=0.08 and float(hull.get("wet"))<0.12:
		exit_airborne = true
	if not exit_airborne: return
	var stable: bool = run.braced and hull.get("stern_supported") and float(hull.get("wet"))>=0.12 \
		and absf(wrapf(hull.rotation,-PI,PI))<0.45 and hull.linear_velocity.x>=15.0
	if not stable:
		exit_stable=0
		return
	if exit_stable==0: exit_origin=hull.position.x
	exit_stable+=1
	if exit_stable>=HOLD_TICKS and hull.position.x-exit_origin>=HOLD_TRAVEL:
		exit_bank_tick=run.tick

func status(run: Node, brace: String, jet := "SHIFT") -> String:
	var x: float = run.hull.position.x
	if run.crew.aboard()<run.crew.total():
		if recovery==null or recovery.rider==null or recovery.rider.root_broken or run.crew.aboard()!=1:
			return "CREW LOST / RESCUE MISSED"
		if recovery.secured: return "IN SLING / EASE HOME"
		if not recovery.rider.splashed: return "RIDER OVERBOARD / EASE OFF"
		if recovery.dwell>0: return "HOLD "+brace+" / SECURING"
		return recovery.cue()
	if exit_bank_tick>=0: return "EXIT BANKED / TAKE BOTH HOME"
	if exit_tick>=0: return "JET EXIT / LAND BRACED "+brace
	if bank_tick>=0:
		if x<EXIT_OPEN: return "BRACE "+brace+" / JET AT MINT"
		if x>EXIT_CLOSE: return "STUNT BANKED / TAKE BOTH HOME"
		if not run.hull.stern_boost_ready: return "JET NOT READY / TAKE BOTH HOME"
		return "MINT WINDOW / BRACE + "+jet
	if swat_tick>=0 and run.tick-swat_tick<=180:
		return "BOW HIT / LAND BRACED "+brace
	if x>=SETTLE: return "SAFE RESCUE / BRACE "+brace
	if crossed_approach: return "CREST / BRACE ON CONTACT" if not run.braced else "SAFE LINE / HOLD "+brace
	if x>=APPROACH:
		return "STUNT / STAY LOOSE INTO CREST" if not run.braced else "SAFE LINE / HOLD "+brace
	return "SAFE: HOLD "+brace+" / STUNT: LOOSE"

func result(run: Node) -> String:
	if run.done!="HOME": return "RESCUE MISSED"
	if recovery!=null and recovery.outcome=="RIDER BROUGHT HOME": return "SLING RESCUE"
	if run.crew.aboard()!=run.crew.total(): return "RESCUE MISSED"
	if bank_tick>=0: return "STUNT AND RESCUE"
	return "SAFE RESCUE"
