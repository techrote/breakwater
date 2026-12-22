extends SceneTree
const Game := preload("res://breakwater.tscn")
func _initialize() -> void:
	go.call_deferred()
func raw_key(key: Key, pressed: bool) -> void:
	var evt := InputEventKey.new()
	evt.keycode=key
	evt.physical_keycode=key
	evt.pressed=pressed
	Input.parse_input_event(evt)
	Input.flush_buffered_events()
func go() -> void:
	var g:=Game.instantiate()
	root.add_child(g)
	await physics_frame
	raw_key(KEY_O,true)
	raw_key(KEY_O,false)
	if not g.dive_survey_run:
		push_error("Survey key did not start")
		quit(2)
		return
	raw_key(KEY_CTRL,true)
	raw_key(KEY_W,true)
	raw_key(KEY_D,true)
	var t0:=int(g.run.tick)
	for _frame in 90:
		if int(g.run.tick)-t0>=42: break
		await physics_frame
	if int(g.run.tick)-t0<42:
		push_error("Survey approach did not advance")
		quit(3); return
	var launch: Vector2=g.run.hull.position
	var precision: bool=g.precision_throttle
	print("RAW SURVEY launch ",launch," precision ",g.precision_throttle," t ",g.run.tick)
	raw_key(KEY_D,false)
	raw_key(KEY_W,false)
	raw_key(KEY_CTRL,false)
	raw_key(KEY_SPACE,true)
	raw_key(KEY_G,true)
	raw_key(KEY_SHIFT,true)
	t0=int(g.run.tick)
	for _frame in 55:
		if int(g.run.tick)-t0>=24 or g.run.done!="": break
		await physics_frame
	raw_key(KEY_SHIFT,false)
	raw_key(KEY_G,false)
	for i in 135:
		await physics_frame
		if g.run.done!="": break
	raw_key(KEY_SPACE,false)
	var okay: bool = g.run.done=="SURVEY COMPLETE" and g.dive_survey.mark_count==2 		and g.run.hull.stern_boost_count==1 and g.run.crew.aboard()==2 and not g._eligible_for_best() and precision and launch.x>=149.0 and launch.x<=165.0
	print("RAW SURVEY_RESULT done=",g.run.done," marks=",g.dive_survey.mark_count," ending_x=",g.run.hull.position.x," tick=",g.run.tick," boost=",g.run.hull.stern_boost_count," crew=",g.run.crew.aboard()," eligible=",g._eligible_for_best())
	g.queue_free()
	await process_frame
	quit(int(not okay))
