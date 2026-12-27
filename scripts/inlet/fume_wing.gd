extends RefCounted
## Actual Fume Bank rescue, with a bonus for a native bow contact and settled landing.
const LIFT := 1950.0
const SETTLE := 2170.0
const TARGET := 2
const HOLD_TICKS := 12
const HOLD_TRAVEL := 12.0

var target := RID()
var swat_tick := -1
var stable_ticks := 0
var stable_origin := 0.0
var bank_tick := -1
var crossed_approach := false
var last_tick := -1

func step(run: Node) -> void:
	if not run.launched or run.tick<=last_tick: return
	last_tick = run.tick
	var hull: RigidBody2D = run.hull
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

func status(run: Node, brace: String) -> String:
	if bank_tick>=0: return "STUNT BANKED / BRING BOTH HOME"
	if swat_tick>=0 and run.tick-swat_tick<=180 and run.crew.aboard()==run.crew.total():
		return "BOW HIT / LAND BRACED "+brace
	if run.hull.position.x>=SETTLE: return "SAFE LINE / BRACE "+brace
	if crossed_approach: return "RIDE THE CREST / BRACE ON HIT"
	return "SAFE LINE: BRACE / STUNT: RIDE LOOSE"

func result(run: Node) -> String:
	if run.done!="HOME" or run.crew.aboard()!=run.crew.total(): return "RESCUE MISSED"
	if bank_tick>=0: return "STUNT AND RESCUE"
	return "SAFE RESCUE"
