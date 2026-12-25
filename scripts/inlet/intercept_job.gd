extends RefCounted
## An unranked contract over the unchanged native Fowl Play dock start.
const TARGET_ID := 1
const START_X := 138.0
const TRIM_X := 1160.0
const LEAD_X := 1250.0
const RELEASE_X := 1330.0
const LIMIT_X := 1850.0
const PLAN_TICKS := 1200
const BURN_TO_CONTACT := 90
const RECOVERY_TICKS := 12
const RECOVERY_DISTANCE := 12.0

var ignition_tick := -1
var swat_tick := -1
var recovery_ticks := 0
var recovery_distance := 0.0
var outcome := ""
var miss_reason := ""
var launch_hint := false
var _jet_ready := false
var _bow_trim_zone := false
var _trim_release := false
var target_rid := RID()
var encounter_seen := false
var _boosts := 0
var _recovery_x := 0.0
var _last_tick := -1
var _contact_read := -1

func _miss(reason: String) -> void:
	miss_reason = reason
	outcome = "INTERCEPT MISSED"

func step(run: Node) -> void:
	if not outcome.is_empty() or not run.launched or run.tick <= _last_tick: return
	_last_tick = run.tick
	var h: RigidBody2D = run.hull
	if run.crew.aboard()!=2:
		_miss("CREW LOST / "+str(run.loss_cause) if not run.loss_cause.is_empty() else "CREW LOST")
		return
	if not run.done.is_empty():
		_miss(str(run.done))
		return
	if h.position.x>=LIMIT_X or run.tick>=PLAN_TICKS:
		_miss("RETURN MARKER PASSED" if swat_tick>=0 else "GULL WINDOW MISSED")
		return
	if run.hull.stern_boost_count > _boosts:
		_boosts = run.hull.stern_boost_count
		ignition_tick = run.tick
	var live := false
	launch_hint = false
	_jet_ready = run.hull.stern_boost_ready
	_bow_trim_zone = h.position.x >= TRIM_X and h.position.x < RELEASE_X
	_trim_release = h.position.x >= RELEASE_X
	for row: Dictionary in run.hazards.targets():
		if int(row.id)!=TARGET_ID: continue
		var body: RigidBody2D = row.body
		if not target_rid.is_valid(): target_rid = body.get_rid()
		live = body.get_rid()==target_rid
		var nose := h.to_global(Vector2(48.0*float(h.get("beam")),-8.0))
		var delta := body.global_position-nose
		launch_hint = live and absf(h.position.x-LEAD_X)<=13.0 and delta.x>0.0 and delta.x<=132.0 and delta.y< -3.0
		encounter_seen = true
		break
	var receipt: Dictionary = run.hazards.last_bow_swat
	if not receipt.is_empty() and int(receipt.tick)>_contact_read:
		_contact_read = int(receipt.tick)
		if int(receipt.id)==TARGET_ID and target_rid.is_valid() and receipt.rid==target_rid:
			if ignition_tick>=0 and _contact_read>ignition_tick and _contact_read-ignition_tick<=BURN_TO_CONTACT:
				swat_tick = _contact_read
			else:
				_miss("BOW HIT WITHOUT RECENT JET")
				return
	if swat_tick<0:
		if encounter_seen and not live: _miss("GULL ESCAPED")
		return
	# Do not count the contact tick, treading water, or a bounce as a landing.
	var stable: bool = run.tick>swat_tick and run.hull.stern_supported and run.hull.wet>=0.12 \
		and absf(wrapf(h.rotation,-PI,PI))<0.45 and h.linear_velocity.x>=15.0
	if not stable:
		recovery_ticks = 0
		recovery_distance = 0.0
		return
	if recovery_ticks==0: _recovery_x = h.position.x
	recovery_ticks += 1
	recovery_distance = maxf(0.0,h.position.x-_recovery_x)
	if recovery_ticks>=RECOVERY_TICKS and recovery_distance>=RECOVERY_DISTANCE:
		outcome = "INTERCEPT COMPLETE"

func status_text(pitch := "A", jet := "SHIFT", release := "RELEASE A", hold := "HOLD A") -> String:
	if not outcome.is_empty(): return outcome
	if swat_tick>=0: return "CONTACT / LAND BRACED"
	if ignition_tick>=0 and _last_tick-ignition_tick<=BURN_TO_CONTACT:
		return (release if _trim_release else hold)+" / STAY BRACED"
	if launch_hint and _jet_ready: return "JET READY / "+jet
	if launch_hint: return "HOLD LINE / RECHARGE"
	if _bow_trim_zone: return pitch+" / BRING THE BOW UP"
	if encounter_seen: return "TRACK GULL / BRACE"
	return "BRACE / APPROACH TRIM BUOY"
