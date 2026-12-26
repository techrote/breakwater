extends RefCounted
## Unranked exhibition scoring. The caller supplies accepted native game frames.
## A real bow receipt is necessary but never sufficient: land under control.
const SWAT_POINTS := 100
const BURN_TO_SWAT_TICKS := 90
const SWAT_TO_RECOVERY_TICKS := 180
const RECOVERY_TICKS := 12
const RECOVERY_DISTANCE := 12.0
const MIN_FORWARD_SPEED := 15.0
const MIN_SUPPORT_WET := 0.12
const MAX_AIRBORNE_WET := 0.055

var _base := 0
var _multiplier := 1
var _lab_tainted := false
var _finished := false
var _last_tick := -1
var _pending_tick := -1
var _recovery_ticks := 0
var _recovery_travel := 0.0
var _recovery_x := 0.0
var _swat_ids: Dictionary = {}
var _loss_ids: Dictionary = {}

func reset() -> void:
	_base = 0
	_multiplier = 1
	_lab_tainted = false
	_finished = false
	_last_tick = -1
	_pending_tick = -1
	_recovery_x = 0.0
	_recovery_ticks = 0
	_recovery_travel = 0.0
	_swat_ids.clear()
	_loss_ids.clear()

func _record_swat(event: Dictionary, tick: int) -> void:
	if event.is_empty() or _pending_tick>=0: return
	var id: int = int(event.get("id",-1))
	var event_tick: int = int(event.get("tick",-1))
	var boost_tick: int = int(event.get("ignition_tick",-1))
	var airtime: float = float(event.get("air_time",0.0))
	var wetness: float = float(event.get("wet",1.0))
	if id<0 or _swat_ids.has(id) or event_tick!=tick or boost_tick<0 or tick<=boost_tick: return
	if tick-boost_tick>BURN_TO_SWAT_TICKS or not is_finite(airtime) or not is_finite(wetness): return
	if airtime<=0.0 or wetness<0.0 or wetness>=MAX_AIRBORNE_WET: return
	_swat_ids[id] = true
	_pending_tick = tick
	_recovery_ticks = 0
	_recovery_travel = 0.0

func step(frame: Dictionary) -> void:
	if _finished: return
	var tick: int = int(frame.get("tick",-1))
	if tick <= _last_tick: return
	if _last_tick>=0 and tick!=_last_tick+1:
		_recovery_ticks = 0
		_recovery_travel = 0.0
	_last_tick = tick
	_lab_tainted = _lab_tainted or bool(frame.get("lab",false))
	var losses: Variant = frame.get("loss_ids",[])
	var crew_loss := false
	if losses is Array or losses is PackedInt32Array or losses is PackedInt64Array:
		for id: Variant in losses:
			if id is int and id>=0 and not _loss_ids.has(id):
				_loss_ids[id] = true
				crew_loss = true
	if crew_loss or (_pending_tick>=0 and tick-_pending_tick>SWAT_TO_RECOVERY_TICKS):
		_pending_tick = -1
		_recovery_ticks = 0
		_recovery_travel = 0.0
	if crew_loss: return
	var swat: Variant = frame.get("bow_swat",{})
	if swat is Dictionary: _record_swat(swat,tick)
	if _pending_tick<0 or tick<=_pending_tick: return
	var x := float(frame.get("x",NAN))
	var vx := float(frame.get("vx",NAN))
	var wet := float(frame.get("wet",0.0))
	var steady := bool(frame.get("stern_supported",false)) and bool(frame.get("upright",false)) \
		and bool(frame.get("braced",false)) and is_finite(x) and is_finite(vx) and is_finite(wet) \
		and wet>=MIN_SUPPORT_WET and vx>=MIN_FORWARD_SPEED
	if not steady:
		_recovery_ticks = 0
		_recovery_travel = 0.0
		return
	if _recovery_ticks==0: _recovery_x = x
	_recovery_ticks += 1
	_recovery_travel = x-_recovery_x
	if _recovery_ticks<RECOVERY_TICKS or _recovery_travel<RECOVERY_DISTANCE: return
	_base += SWAT_POINTS
	_pending_tick = -1
	_recovery_ticks = 0
	_recovery_travel = 0.0

func finish(home: bool, all_crew: bool) -> void:
	if _finished: return
	_finished = true
	_pending_tick = -1
	_recovery_ticks = 0
	_recovery_travel = 0.0
	if home and all_crew and _loss_ids.is_empty() and not _lab_tainted and _base>0:
		_multiplier = 2

## Advance is measured from the first consecutive supported tick, not the swat.
func recovery_progress() -> Vector2:
	if _pending_tick<0: return Vector2.ZERO
	return Vector2(clampf(float(_recovery_ticks)/RECOVERY_TICKS,0.0,1.0),
		clampf(_recovery_travel/RECOVERY_DISTANCE,0.0,1.0))

func snapshot() -> Dictionary:
	var score := 0 if _lab_tainted else _base
	return {"base":score,"multiplier":_multiplier,"total":score*_multiplier,
		"swats":_swat_ids.size(),"failures":_loss_ids.size(),"lab_tainted":_lab_tainted,
		"finished":_finished,"pending":_pending_tick>=0,"recovery_ticks":_recovery_ticks}
