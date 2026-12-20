extends SceneTree
const Game := preload("res://breakwater.tscn")
const Pulse := preload("res://scripts/inlet/ordnance.gd")
var failures := 0

func _initialize() -> void:
	_check.call_deferred()

func expect(ok: bool, why: String) -> void:
	if not ok:
		push_error(why)
		failures += 1

func _check() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	game._key(KEY_4)
	var cleared_before: int = game.cleared_count()
	var best_before: float = game.best()
	var marks_before: int = game.clearance(3)
	game._key(KEY_BRACKETLEFT)
	expect(game.practice_slot==3,"practice markers wrap")
	game._key(KEY_B)
	expect(game.practice_run and not game.menu and game.run.split==3,"75% practice did not begin")
	expect(is_equal_approx(game.run.distance,0.75),"practice start progress")
	expect(game.run.hazards.next==3 and game.run.hazards.fired.is_empty(),"past markers retrofired at practice start")
	game._key(KEY_Z)
	expect(game.careful_cruise and not game.assist,"slow cruise missing")
	game._key(KEY_SPACE)
	expect(not game.careful_cruise and game.assist,"cruise modes mixed")
	game._key(KEY_W)
	expect(not game.careful_cruise and not game.assist,"manual power did not cancel cruise")
	game._key(KEY_P)
	game._key(KEY_Z)
	expect(not game.careful_cruise,"paused cruise changed")
	game._key(KEY_P)
	game.run.done = "HOME"
	game.run.stars = 3
	game.run.tick = 99
	game._end()
	expect(not game._eligible_for_best() and game.cleared_count()==cleared_before and game.best()==best_before and game.clearance(3)==marks_before,"practice polluted completion")
	game._key(KEY_ENTER)
	expect(game.practice_run and game.run.split==3,"practice retry lost its marker")
	game._key(KEY_ESCAPE)
	game._key(KEY_ENTER)
	expect(not game.practice_run and game.run.split==0 and game.run.hazards.next==0,"official route inherited practice")
	game.run._loss_if_changed(2,"LONG AIRTIME")
	expect(game.run.first_loss_tick<0,"recorded a loss without a lost restraint")
	game.run.crew.release_all()
	game.run.tick = 17
	game.run._loss_if_changed(2,"HARD LANDING")
	game.run.tick = 28
	game.run._loss_if_changed(2,"HULL INVERSION")
	expect(game.run.first_loss_tick==17 and game.run.loss_cause=="HARD LANDING","first evidence was overwritten")
	var pulse := Pulse.new()
	root.add_child(pulse)
	for i in 60: pulse.step(Vector2.ZERO,Vector2(100,0),true,[],Callable())
	expect(pulse.locked and pulse.shot_count==5,"heat limit did not engage")
	for i in 48: pulse.step(Vector2.ZERO,Vector2(100,0),false,[],Callable())
	expect(not pulse.locked and pulse.heat<0.08,"pulse did not cool")
	pulse.queue_free()
	game.queue_free()
	await process_frame
	print("PRACTICE AND INPUT FAILURES ",failures)
	quit(int(failures>0))
