extends SceneTree
## Real Game, fresh isolated profile, raw keyboard routes only.
## No pose changes, injected outcomes, or direct ledger writes.
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var checks := 0
var failures := 0
var pressed := {}
var g: Node
var record_seed: PackedByteArray

func _initialize() -> void:
	main.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func key(k: Key, down: bool) -> void:
	if bool(pressed.get(k,false)) == down: return
	pressed[k] = down
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(k: Key) -> void:
	key(k,true)
	key(k,false)

func finish_arm_release() -> void:
	for k: Key in [KEY_W,KEY_SPACE,KEY_A,KEY_D,KEY_SHIFT,KEY_CTRL]: key(k,false)

func trial(kind: String) -> void:
	g = Game.instantiate()
	root.add_child(g)
	await physics_frame
	tap(KEY_F5)
	check(g.heroic_run and g.intercept_run and g.intercept_job==null and not g.menu,
		"F5 opens separate Heroic ledger, not F4's early finish contract")
	check(g.route==3 and g.boat==2 and g.run.crew.aboard()==2 and g.run.tick==0
		and not g._ranked_origin() and not g.sandbox_run and not g.practice_run and not g.demo_run
		and g._reference_splits.is_empty(), "Heroic starts stock Rescue from regular Fowl dock without campaign records")
	var h: RigidBody2D = g.run.hull
	var start := h.position
	check(absf(start.x-138.0)<1.0 and not h.get("sandbox_dive")
		and not h.get("sandbox_recharge") and not h.get("sandbox_duration")
		and not h.get("helm").sandbox_torque, "Normal hull, normal rocket and normal start")
	var fired := false
	var swat := {}
	var bank_tick := -1
	var live_recovery := false
	var target := RID()
	var duty := 0.0
	for _i: int in range(3000):
		var x := h.position.x
		var prev_tick: int = g.run.tick
		for row: Dictionary in g.run.hazards.targets():
			if int(row.id)==1 and not target.is_valid(): target = row.body.get_rid()
		var risky := kind!="conservative"
		var steer := -1 if risky and x>=1160.0 and x<1330.0 else 0
		var boost := risky and not fired and x>=1250.0
		var brace := (kind!="failed" or x<1450.0) and (kind!="late-loss" or x<1800.0)
		var gas := 1.0
		if not risky:
			gas = g.run.hazards.care_throttle(x)
			var u: float = (-.20-h.rotation)*3.0-h.angular_velocity*.45
			steer = -1 if u<-.09 else 1 if u>.09 else 0
		if gas>=.48:
			duty+=(gas-.48)/.52
			var full := duty>=.99999
			if full: duty-=1.0
			key(KEY_CTRL,not full)
			key(KEY_W,true)
		else:
			duty+=gas/.48
			var powered := duty>=.99999
			if powered: duty-=1.0
			key(KEY_CTRL,true)
			key(KEY_W,powered)
		key(KEY_SPACE,brace)
		key(KEY_A,steer<0)
		key(KEY_D,steer>0)
		key(KEY_SHIFT,boost)
		fired=fired or boost
		await physics_frame
		if int(g.run.tick)<=prev_tick: continue
		var receipt: Dictionary = g.run.hazards.last_bow_swat
		if swat.is_empty() and not receipt.is_empty() and int(receipt.get("tick",-1))==int(g.run.tick):
			swat={"tick":g.run.tick,"id":receipt.id,"same_rid":receipt.rid==target,"x":h.position.x,
				"wet":h.get("wet"),"air":h.get("air_time"),"stern_supported":h.get("stern_supported")}
		var result: Dictionary = g.heroic_ledger.snapshot()
		if bool(result.pending) and g.heroic_ledger.recovery_progress().x>0.0:
			live_recovery = true
			if int(result.recovery_ticks)==1:
				check(g.hud.heroic_recovery_line(g.heroic_ledger.recovery_progress()).begins_with("HOLD BRACE"),
					"Actual swat recovery exposes a real HUD cue")
		if int(result.base)>0 and bank_tick<0: bank_tick=int(g.run.tick)
		if not g.run.done.is_empty(): break
	finish_arm_release()
	var score: Dictionary = g.heroic_ledger.snapshot()
	var crew: int = g.run.crew.aboard()
	check(bool(score.finished) and not bool(score.lab_tainted) and not bool(score.pending),
		"Exhibition finishes and settles any unbanked evidence")
	check(int(g.salvage.throw_count)==0 and not g._ranked_origin() and not g._eligible_for_best()
		and FileAccess.get_file_as_bytes(SLOT)==record_seed, "Native test launches no salvage and cannot write campaign records")
	if kind=="heroic":
		check(g.run.done=="HOME" and crew==2 and int(h.get("stern_boost_count"))==1 and h.position.x>=g.run.sea.finish,
			"Raw W+Space, A1160–1330, Shift1250 brings both through native full-length finish")
		check(not swat.is_empty() and bool(swat.get("same_rid",false)) and int(swat.get("id",-1))==1
			and float(swat.get("air",0))>0.0 and float(swat.get("wet",1.0))<.055 and not bool(swat.get("stern_supported",true)),
			"The same live gull is hit by the actual dry airborne bow")
		check(live_recovery and bank_tick>int(swat.get("tick",99999)) and bank_tick<int(g.run.tick)
			and int(score.base)==100 and int(score.multiplier)==2 and int(score.total)==200,
			"After real contact the stunt banks only at stable recovery, then doubles at safe HOME")
	elif kind=="conservative":
		check(g.run.done=="HOME" and crew==2 and int(h.get("stern_boost_count"))==0
			and int(score.base)==0 and int(score.total)==0 and int(score.multiplier)==1,
			"Conservative HOME cannot collect a stunt award")
	elif kind=="late-loss":
		check(g.run.done=="HOME" and crew<2 and int(score.failures)>=1 and bank_tick>0
			and int(score.multiplier)==1 and int(score.total)==100,
			"Already-banked physical stunt survives a late loss, but HOME missing crew cannot double")
	else:
		check(not swat.is_empty() and crew<2 and int(score.failures)>=1
			and int(score.multiplier)==1 and int(score.total)==0,
			"Unbraced missed recovery preserves real hit and rider-loss IDs, but cannot pay or double")
	print("HEROIC GAME ARM ",JSON.stringify({"kind":kind,"finish":g.run.done,"crew":crew,"loss":g.run.loss_cause,
		"ticks":g.run.tick,"x":h.position.x,"ignition":g._heroic_ignition,"swat":swat,"bank_tick":bank_tick,"score":score}))
	g.queue_free()
	await process_frame
	await physics_frame

func main() -> void:
	if not OS.get_cmdline_user_args().has("--isolated-heroic-profile") or FileAccess.file_exists(SLOT):
		push_error("Heroic Game requires --isolated-heroic-profile and a fresh profile")
		quit(2)
		return
	var seed := ConfigFile.new()
	seed.set_value("solo_rides_v1","3_2_3",12345.0)
	seed.set_value("solo_splits_v1","3_2_3",[222,444,666])
	seed.set_value("course_clearances_v1","3",1)
	check(seed.save(SLOT)==OK,"Seed isolated campaign record without changing any live profile")
	record_seed=FileAccess.get_file_as_bytes(SLOT)
	await trial("heroic")
	await trial("conservative")
	await trial("failed")
	await trial("late-loss")
	g=Game.instantiate()
	root.add_child(g)
	await physics_frame
	tap(KEY_F4)
	check(g.intercept_run and not g.heroic_run and g.intercept_job!=null and g.heroic_ledger==null,
		"F4 remains a separate early-ending Intercept with no Heroic ledger")
	tap(KEY_ESCAPE)
	check(g.menu and not g.heroic_run and not g.intercept_run and g.heroic_ledger==null,
		"Return to dock drops Exhibition state")
	check(FileAccess.get_file_as_bytes(SLOT)==record_seed,"All arms preserve campaign record bytes")
	print("HEROIC GAME CHECKS ",checks," failures ",failures)
	quit(int(failures>0))
