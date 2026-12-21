extends SceneTree

const Game := preload("res://breakwater.tscn")
const DT := 1.0 / 60.0
const TARGET_ROUTE := 5
const TARGET_BOAT := 2
const SLOT := "user://inlet-times.cfg"
var failures := 0
var checks := 0

func _initialize() -> void:
	run_test.call_deferred()

func expect(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(note)

func seeded_records(mode: int) -> PackedByteArray:
	var cfg:=ConfigFile.new()
	var key:="%d_%d_%d"%[TARGET_ROUTE,TARGET_BOAT,mode]
	cfg.set_value("solo_rides_v1",key,99.0)
	cfg.set_value("solo_splits_v1",key,[600,1200,1800])
	cfg.set_value("course_clearances_v1",str(TARGET_ROUTE),1)
	expect(cfg.save(SLOT)==OK,"scratch record seed could not be saved")
	return FileAccess.get_file_as_bytes(SLOT)

func configure_game(game: Node) -> void:
	game.set_physics_process(false)
	game.muted=true
	game.sound.set_muted(true)

func drive_native(game: Node, observe: bool) -> Dictionary:
	var round: Node=game.run
	var hull: RigidBody2D=round.hull
	var mark_events: Array[Dictionary]=[]
	var depth_peak := -INF
	var count := 0
	await physics_frame
	# A measured deterministic control tape sampled at the ordinary Crossing
	# input boundary; the Game observer is the production survey path.
	for i in 45:
		round.step(0.60,1.0,false,true,false,false)
		if observe: game._step_dive_survey()
		await physics_frame
	for i in 95:
		var steer:=clampf(-hull.rotation*2.0-hull.angular_velocity*0.4,-1.0,1.0) if i>=8 else 0.0
		round.step(0.0,steer,true,true,i<24,true)
		if observe:
			game._step_dive_survey()
			var survey: Variant=game.dive_survey
			depth_peak=maxf(depth_peak,float(survey.full_depth))
			if int(survey.mark_count)>count:
				count=int(survey.mark_count)
				mark_events.append({"count":count,"tick":round.tick,"x":hull.position.x,
					"depth":survey.full_depth,"pose":rad_to_deg(hull.rotation)})
			if not round.done.is_empty():
				break
		await physics_frame
	return {"marks":mark_events,"depth_peak":depth_peak if observe else null,"tick":round.tick,
		"done":round.done,"x":hull.position.x,"y":hull.position.y,"vx":hull.linear_velocity.x,
		"supported":hull.get("stern_supported")}

func run_test() -> void:
	var seed := seeded_records(3)
	var game := Game.instantiate()
	root.add_child(game)
	configure_game(game)
	game.route=9
	game.boat=0
	game.mode=3
	var before_flags: Array=[game.sandbox_torque,game.sandbox_recharge,game.sandbox_duration,game.sandbox_dive]
	game._key(KEY_O)
	configure_game(game)
	expect(bool(game.dive_survey_run) and not game.menu and game.route==TARGET_ROUTE and game.boat==TARGET_BOAT,
		"dock O must launch the special Still Reach/Rescue Runner survey")
	if not bool(game.dive_survey_run):
		game.queue_free()
		print("UNDERKEEL SURVEY CHECKS ",checks," FAILURES ",failures)
		quit(1)
		return
	expect(game._reference_splits.is_empty(),"Survey must not load ranked split comparisons")
	var survey: Variant=game.dive_survey
	var hull: Variant=game.run.hull
	expect(hull.sandbox_duration and hull.sandbox_dive and not hull.helm.sandbox_torque and not hull.sandbox_recharge,
		"survey must set only the long/dive runtime options")
	expect([game.sandbox_torque,game.sandbox_recharge,game.sandbox_duration,game.sandbox_dive]==before_flags,
		"survey must not mutate dock Lab preferences")
	var driven: Dictionary=await drive_native(game,true)
	expect(driven.marks.size()==2 and survey.mark_count==2,"actual native drive must cross both survey marks")
	if driven.marks.size()==2:
		expect(driven.marks[0].tick<driven.marks[1].tick and driven.marks[0].x<driven.marks[1].x,
			"marks must cross in physical forward order")
	expect(survey.completed and game.run.done=="SURVEY COMPLETE" and driven.supported,
		"Game must finish only after native upright supported recovery")
	expect(not game._eligible_for_best(),"genuine survey completion must be unranked")
	game._end()
	expect(FileAccess.get_file_as_bytes(SLOT)==seed and game.best()==99.0 and game.clearance(TARGET_ROUTE)==1,
		"real survey completion changed solo statistics")
	survey=game.dive_survey
	game._key(KEY_N)
	expect(game.dive_survey_run and game.dive_survey==survey and game.route==TARGET_ROUTE,
		"Survey results must not follow the ranked next-course shortcut")
	game._key(KEY_ENTER)
	configure_game(game)
	expect(game.dive_survey_run and game.dive_survey!=survey and game.dive_survey.mark_count==0
		and game.dive_survey.recovery_ticks==0 and game.run.tick==0,"results Enter must retry a fresh special survey")
	survey=game.dive_survey
	game._key(KEY_R)
	configure_game(game)
	expect(game.dive_survey_run and game.dive_survey!=survey and game.dive_survey.mark_count==0 and game.run.tick==0,
		"R must make a fresh survey and reset counters before motion")
	# Deliberate adversarial HOME mimics a scoring-worthy leak, not the observed objective result.
	game.run.done="HOME"
	game.run.tick=1
	game.run.stars=3
	game.run.split_ticks.assign([1,2,3])
	expect(not game._eligible_for_best(),"record boundary admitted a forged survey HOME")
	game._end()
	expect(FileAccess.get_file_as_bytes(SLOT)==seed and game.best()==99.0
		and game.clearance(TARGET_ROUTE)==1,"forced HOME changed PB, splits or medal")
	game._key(KEY_TAB)
	configure_game(game)
	expect(game.menu and not game.dive_survey_run and game.route==9 and game.boat==0,
		"results Tab must restore the prior dock selection")
	game._key(KEY_O)
	configure_game(game)
	game._key(KEY_ESCAPE)
	configure_game(game)
	expect(game.menu and not game.dive_survey_run,"Esc must exit active Survey to dock")
	expect(game.route==9 and game.boat==0,"dock selection was not restored")
	game.route=TARGET_ROUTE
	game.boat=TARGET_BOAT
	game._key(KEY_ENTER)
	configure_game(game)
	expect(not game.dive_survey_run and not game.run.hull.sandbox_duration and not game.run.hull.sandbox_dive,
		"ordinary Still Reach inherited survey or experimental controls")
	expect(game._reference_splits==[600,1200,1800],"ordinary run lost its ranked reference splits")
	var stock: Dictionary=await drive_native(game,false)
	expect(not game.dive_survey_run and stock.done!="SURVEY COMPLETE","ordinary matched native control accidentally enters survey")
	game.run.done="HOME"
	expect(game._eligible_for_best(),"ordinary clean run no longer eligible")
	print("UNDERKEEL SURVEY CHECKS ",checks," FAILURES ",failures,
		" SURVEY ",JSON.stringify(driven)," STOCK ",JSON.stringify(stock))
	game.queue_free()
	await process_frame
	quit(int(failures>0))