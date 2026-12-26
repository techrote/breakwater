extends SceneTree
const Game := preload("res://breakwater.tscn")
var checks := 0
var errors := 0
func _initialize() -> void: go.call_deferred()
func btn(code: JoyButton, on: bool) -> void:
	var e:=InputEventJoypadButton.new()
	e.device=7;e.button_index=code;e.pressed=on
	Input.parse_input_event(e);Input.flush_buffered_events()
func tap(code: JoyButton) -> void: btn(code,true);btn(code,false)
func axis(code: JoyAxis, value: float) -> void:
	var e:=InputEventJoypadMotion.new()
	e.device=7;e.axis=code;e.axis_value=value
	Input.parse_input_event(e);Input.flush_buffered_events()
func check(ok: bool, why: String) -> void:
	checks+=1
	if not ok: errors+=1;push_error(why)
func dive(g: Node, deep: bool) -> void:
	var r: Node=g.run
	var b: Node=r.hull
	var brace: JoyButton=g._pad_shoulder(false)
	var jet: JoyButton=g._pad_shoulder(true)
	btn(JOY_BUTTON_LEFT_STICK,true);axis(JOY_AXIS_TRIGGER_RIGHT,1);axis(JOY_AXIS_LEFT_X,1)
	for i in 140:
		if r.tick>=42 or not r.done.is_empty(): break
		await physics_frame
	check(r.tick==42 and r.done=="","Native precision approach on pad")
	axis(JOY_AXIS_LEFT_X,0);axis(JOY_AXIS_TRIGGER_RIGHT,0);btn(JOY_BUTTON_LEFT_STICK,false)
	btn(brace,true);btn(JOY_BUTTON_Y,true);btn(jet,true)
	var second := -1
	var saw_dive := false
	for i in 360:
		if not r.done.is_empty(): break
		saw_dive = saw_dive or b.stern_boost_diving
		if r.tick>=42+(15 if deep else 24) and (second<0 or r.tick>=second+48):
			btn(jet,false);btn(JOY_BUTTON_Y,false)
		if deep and g.dive_survey_leg==1 and b.stern_boost_ready and b.position.x>=350.0 and second<0:
			second=r.tick
			btn(JOY_BUTTON_Y,true);btn(jet,true)
		await physics_frame
	btn(jet,false);btn(JOY_BUTTON_Y,false);btn(brace,false)
	print("PAD SURVEY ",deep," result=",r.done," marks=",g.dive_survey.mark_count," crew=",r.crew.aboard()," burns=",b.stern_boost_count," t=",r.tick)
	check(saw_dive and r.done=="SURVEY COMPLETE" and b.stern_boost_count==(2 if deep else 1) and r.crew.aboard()==2,"Actual powered dives restore both crew and pass")
	check(not g._eligible_for_best(),"Unranked objective")
func go() -> void:
	if "--isolated-survey-pad" not in OS.get_cmdline_user_args() or FileAccess.file_exists("user://inlet-times.cfg"):
		quit(2);return
	var g:=Game.instantiate()
	root.add_child(g)
	await physics_frame
	var dock:=Vector2i(g.route,g.boat)
	tap(JOY_BUTTON_Y)
	tap(JOY_BUTTON_B)
	check(g.menu and not g.show_help and not g.dive_survey_run,"Back closes guide before it can start a survey")
	tap(JOY_BUTTON_B)
	check(not g.menu and g.dive_survey_run and not g.deep_survey_run,"Dock pad launches Underkeel")
	if not g.dive_survey_run: quit(1);return
	btn(JOY_BUTTON_Y,true);tap(JOY_BUTTON_START);tap(JOY_BUTTON_START)
	check(not g._pad_survey_dive,"A pause requires a fresh dive press")
	btn(JOY_BUTTON_Y,false)
	check(g.hud.survey_control_text().contains("TOP+RB"),"HUD names the actual pad buttons")
	await dive(g,false)
	for i in 90:
		if g._finish_wait<=0.0: break
		await physics_frame
	tap(JOY_BUTTON_DPAD_RIGHT)
	check(g.deep_survey_run and g.run.tick==0 and g.run.crew.aboard()==2,"Pad result starts fresh Deep Survey")
	if g.deep_survey_run: await dive(g,true)
	tap(JOY_BUTTON_B)
	check(g.menu and Vector2i(g.route,g.boat)==dock,"Pad returns to original dock")
	check(not FileAccess.file_exists("user://inlet-times.cfg"),"Campaign records untouched")
	print("PAD SURVEY CHECKS ",checks," failures ",errors)
	g.queue_free();await process_frame
	quit(int(errors>0))
