extends SceneTree
## Contract tests only. The native Fowl playthrough lives in a separate fixture.
const Ledger := preload("res://scripts/heroic_ledger.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	_main.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func receipt(id: int, tick: int, boost: int, wet := 0.02) -> Dictionary:
	return {"id":id,"tick":tick,"ignition_tick":boost,"air_time":0.135,"wet":wet}

func frame(tick: int, x: float, modify := {}) -> Dictionary:
	var fields := {"tick":tick,"stern_supported":true,"upright":true,"braced":true,"wet":0.22,"x":x,"vx":30.0}
	fields.merge(modify,true)
	return fields

func recover(ledger: Ledger, first: int, count: int, spacing := 2.0, start := 0.0) -> void:
	for j in range(count): ledger.step(frame(first+j,start+float(j)*spacing))

func _main() -> void:
	var ledger := Ledger.new()
	check(ledger.snapshot()=={"base":0,"multiplier":1,"total":0,"swats":0,"failures":0,"lab_tainted":false,"finished":false,"pending":false,"recovery_ticks":0},"Fresh ledger")
	ledger.step(frame(20,0,{"bow_swat":receipt(1,19,15)}))
	ledger.step(frame(21,0,{"bow_swat":receipt(1,21,-1)}))
	ledger.step(frame(25,0,{"bow_swat":receipt(1,25,25)}))
	ledger.step(frame(100,0,{"bow_swat":receipt(1,100,9)}))
	ledger.step(frame(101,0,{"bow_swat":receipt(1,101,95,0.06)}))
	check(ledger.snapshot().swats==0,"Stale, unboosted, same-tick, expired and wet contacts are not swats")
	ledger.step(frame(102,0,{"bow_swat":receipt(1,102,94)}))
	check(ledger.snapshot().swats==1 and ledger.snapshot().pending and ledger.snapshot().base==0,"Native swat starts pending, no premature score")
	ledger.step(frame(102,8,{"bow_swat":receipt(2,102,94),"loss_ids":[3],"lab":true}))
	check(ledger.snapshot().swats==1 and ledger.snapshot().failures==0 and not ledger.snapshot().lab_tainted,"Duplicate frame cannot affect scoring or taint")
	recover(ledger,103,11)
	check(ledger.snapshot().recovery_ticks==11 and ledger.snapshot().base==0,"11 supported ticks is insufficient")
	var progress := ledger.recovery_progress()
	check(is_equal_approx(progress.x,11.0/12.0) and progress.y==1.0,
		"Landing gauges report time and distance independently")
	ledger.step(frame(114,22,{"braced":false}))
	check(ledger.snapshot().recovery_ticks==0 and ledger.snapshot().pending,"Missing brace clears uninterrupted run")
	check(ledger.recovery_progress()==Vector2.ZERO,"Missing brace clears both visible gauges")
	recover(ledger,115,12,0.5)
	check(ledger.snapshot().base==0,"12 ticks but insufficient forward distance")
	check(ledger.recovery_progress().x==1.0 and is_equal_approx(ledger.recovery_progress().y,5.5/12.0),
		"Slow approach can fill the brace gauge without filling the glide")
	ledger.step(frame(128,13))
	check(ledger.snapshot().recovery_ticks==1 and ledger.snapshot().base==0,"Missing accepted tick clears uninterrupted run")
	recover(ledger,129,12,2.0,15.0)
	check(ledger.snapshot().base==100 and ledger.snapshot().total==100 and not ledger.snapshot().pending,"Only supported advance earns base")
	ledger.step(frame(141,24,{"bow_swat":receipt(1,141,139)}))
	check(ledger.snapshot().swats==1,"Repeat swat for same ID cannot score twice")
	ledger.finish(true,true)
	check(ledger.snapshot().total==200 and ledger.snapshot().multiplier==2 and ledger.snapshot().finished,"Safe all-crew HOME doubles")
	ledger.step(frame(142,25,{"loss_ids":[0],"lab":true}))
	ledger.finish(false,false)
	check(ledger.snapshot().total==200 and ledger.snapshot().failures==0,"Finish idempotent; no late events")
	ledger.reset()
	ledger.step(frame(12,0,{"bow_swat":receipt(1,12,10)}))
	recover(ledger,13,12)
	ledger.step(frame(25,25,{"loss_ids":[0,0,1,-1,"fake"]}))
	ledger.step(frame(26,27,{"loss_ids":[0]}))
	ledger.finish(true,true)
	check(ledger.snapshot().swats==1 and ledger.snapshot().failures==2 and ledger.snapshot().total==100 and ledger.snapshot().multiplier==1,"Distinct losses after banking preserve base, never bonus, and block the multiplier")
	ledger.reset()
	ledger.step(frame(12,0,{"bow_swat":receipt(1,12,10)}))
	ledger.step(frame(13,2,{"loss_ids":[0]}))
	recover(ledger,14,12)
	check(ledger.snapshot().swats==1 and ledger.snapshot().failures==1 and not ledger.snapshot().pending and ledger.snapshot().base==0,"Loss before banking cancels pending recovery")
	ledger.reset()
	ledger.step(frame(12,0,{"bow_swat":receipt(1,12,10)}))
	for tick in range(13,193): ledger.step(frame(tick,0,{"stern_supported":false}))
	check(ledger.snapshot().pending,"Recovery stays eligible through exactly 180 ticks")
	recover(ledger,193,12)
	check(ledger.snapshot().base==0 and not ledger.snapshot().pending,"Late supported glide cannot bank expired contact")
	ledger.reset()
	ledger.step(frame(12,0,{"bow_swat":receipt(1,12,10)}))
	ledger.finish(true,true)
	check(ledger.snapshot().total==0 and not ledger.snapshot().pending,"Finish before recovery pays nothing")
	ledger.reset()
	ledger.step(frame(12,0,{"bow_swat":receipt(1,12,10)}))
	recover(ledger,13,12)
	ledger.finish(false,true)
	check(ledger.snapshot().total==100 and ledger.snapshot().multiplier==1,"Non-HOME shows risk base only")
	ledger.reset()
	ledger.step(frame(12,0,{"bow_swat":receipt(1,12,10)}))
	recover(ledger,13,12)
	ledger.step(frame(25,25,{"lab":true}))
	ledger.step(frame(26,27))
	ledger.finish(true,true)
	check(ledger.snapshot().lab_tainted and ledger.snapshot().total==0 and ledger.snapshot().base==0,"Late Lab use taints permanently")
	ledger.reset()
	ledger.finish(true,true)
	check(ledger.snapshot().total==0 and ledger.snapshot().multiplier==1 and not ledger.snapshot().lab_tainted,"Blank safe arrival is no bonus")
	print("HEROIC_LEDGER ", checks-failures,"/",checks," checks passed")
	quit(int(failures>0))
