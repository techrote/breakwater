extends SceneTree
const Scene := preload("res://breakwater.tscn")
var failures:=0
var checks:=0
var game: Node
func _initialize() -> void: play.call_deferred()
func tap(code: Key) -> void:
	for value in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=value
		Input.parse_input_event(event)
		Input.flush_buffered_events()
func expect(ok: bool, why: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(why)
func play() -> void:
	if "--isolated-deep-tap" not in OS.get_cmdline_user_args() or FileAccess.file_exists("user://inlet-times.cfg"):
		quit(2)
		return
	game=Scene.instantiate()
	root.add_child(game)
	await physics_frame
	tap(KEY_F6)
	var r: Node=game.run
	expect(not game.survey_tap_helm,"Tap helm off by default")
	tap(KEY_F7); tap(KEY_CTRL); tap(KEY_W); tap(KEY_D)
	expect(game.survey_tap_helm and game._helm_key(KEY_W) and game._helm_key(KEY_D) and game._helm_key(KEY_CTRL),"Tap holds on key-up")
	for i in 120:
		if r.tick>=42: break
		await physics_frame
	expect(r.tick==42 and absf(r.hull.position.x-151.633)<0.05,"Matched raw approach")
	tap(KEY_CTRL); tap(KEY_W); tap(KEY_D); tap(KEY_SPACE); tap(KEY_F8)
	var rejected:=false
	var second:=-1
	for i in 260:
		if not r.done.is_empty(): break
		if r.tick==97 and not rejected:
			tap(KEY_F8)
			expect(game._survey_dive_ticks==0 and r.hull.stern_boost_count==1,"Early tap rejected, not buffered")
			rejected=true
		if second<0 and game.dive_survey_leg==1 and r.hull.stern_boost_ready and r.hull.position.x>=350.0:
			second=r.tick
			expect(r.hull.stern_boost_count==1 and game._helm_key(KEY_SPACE),"Retained brace and no auto-fire")
			tap(KEY_F8)
		await physics_frame
	expect(rejected and second==109 and r.tick==160 and r.hull.stern_boost_count==2 and r.crew.aboard()==2 and r.done=="SURVEY COMPLETE" and not game._eligible_for_best(),"Matched native two-dive completion")
	tap(KEY_ENTER)
	expect(game.survey_tap_helm and game.run.tick==0 and game.run.hull.stern_boost_ready and game._survey_held.is_empty(),"Retry clears controls and replenishes charge")
	tap(KEY_W); tap(KEY_SPACE); tap(KEY_P)
	expect(game.frozen and game._survey_held.is_empty() and game._survey_dive_ticks==0,"Pause clears input")
	tap(KEY_P); tap(KEY_W); tap(KEY_F7)
	expect(not game.survey_tap_helm and game._survey_held.is_empty(),"Mode-off clears input")
	tap(KEY_ESCAPE); tap(KEY_ENTER); tap(KEY_F7); tap(KEY_F8)
	expect(not game.deep_survey_run and not game.survey_tap_helm and game._survey_dive_ticks==0 and game._ranked_origin(),"Campaign unchanged")
	print("DEEP TAP CHECKS ",checks," failures ",failures," second ",second," finish ",r.tick)
	game.queue_free()
	await process_frame
	quit(int(failures>0))
