extends SceneTree

const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var g: Node
var checks := 0
var errors := 0
var visual := false
func _initialize() -> void: run.call_deferred()
func check(ok: bool, description: String) -> void:
	checks+=1
	if not ok:
		errors+=1
		push_error(description)
func key(code: Key) -> void:
	for down: bool in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=code
		e.keycode=code
		e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
func pad(code: JoyButton, down: bool) -> void:
	var e:=InputEventJoypadButton.new()
	e.device=7
	e.button_index=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func tap(code: JoyButton) -> void: pad(code,true);pad(code,false)
func throttle(value: float) -> void:
	var e:=InputEventJoypadMotion.new()
	e.device=7
	e.axis=JOY_AXIS_TRIGGER_RIGHT
	e.axis_value=value
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func shot(name: String) -> void:
	if not visual: return
	for i in 3: await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OS.get_environment("BREAKWATER_PROOF").path_join(name+".png"))==OK,"Captured "+name)
func run() -> void:
	visual=not OS.get_environment("BREAKWATER_PROOF").is_empty()
	if "--isolated-rescue-practice" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	var cfg:=ConfigFile.new()
	cfg.set_value("solo_rides_v1","15_2_3",91.0)
	cfg.set_value("course_clearances_v1","15",3)
	check(cfg.save(SLOT)==OK,"Seeded a scratch ranked record")
	var seed:=FileAccess.get_file_as_bytes(SLOT)
	g=Game.instantiate()
	root.add_child(g)
	await physics_frame
	for i in 3: tap(JOY_BUTTON_DPAD_LEFT)
	for i in 2: tap(JOY_BUTTON_X)
	tap(JOY_BUTTON_A)
	check(g.route==15 and g.boat==2 and g._ranked_origin(),"Controller launches normal Fume Bank")
	throttle(1.0)
	for i in 3000:
		if not g.run.done.is_empty(): break
		await physics_frame
	throttle(0.0)
	while g._finish_wait>0.0: await process_frame
	check(g.run.done=="HOME" and g.run.crew.aboard()==1 and g.run.first_loss_tick>=0,"Physical ordinary arrival with one crew")
	check(g.rescue_practice_offer() and g.next_dock_available(),"Both continue and practice remain available")
	check(g.rescue_practice_leg()==2 and g.run.split_ticks[1]<g.run.first_loss_tick and g.run.split_ticks[2]>g.run.first_loss_tick,"Practice starts before first loss, not at last crossed split")
	var expected_x:=lerpf(g.run.START,g.run.sea.finish,.5)
	var terminal:Node=g.run
	print("RESCUE PRACTICE HOME ",[g.run.tick,g.run.first_loss_tick,g.run.split_ticks,g.rescue_practice_leg()])
	await shot("partial-home")
	if visual:
		var card:Rect2i=g.hud._score_rect(g.run.hull.get_global_transform_with_canvas().origin.x)
		check(g.hud.click(Vector2(card.position+Vector2i(248,85)))==KEY_N,"Next Dock visible hit target")
		check(g.hud.click(Vector2(card.position+Vector2i(120,119)))==KEY_B,"Practice takes its own visible hit target")
	tap(JOY_BUTTON_Y)
	tap(JOY_BUTTON_X)
	check(g.run==terminal and g.result_inspect,"Inspect blocks practice shortcut")
	tap(JOY_BUTTON_Y)
	if visual: tap(JOY_BUTTON_X)
	else: key(KEY_B)
	check(g.practice_run and not g._ranked_origin() and g.route==15 and g.boat==2 and g.run.split==2 and g.run.tick==0 and g.run.crew.aboard()==2 and absf(g.run.hull.position.x-expected_x)<0.1,"Fresh two-crew unranked launch at actual halfway")
	await shot("practice-launch")
	pad(JOY_BUTTON_LEFT_SHOULDER,true)
	throttle(1.0)
	for i in 1000:
		if g.run.split>=3 or not g.run.done.is_empty(): break
		await physics_frame
	throttle(0.0)
	pad(JOY_BUTTON_LEFT_SHOULDER,false)
	check(g.run.split==3 and g.run.crew.aboard()==2 and g.hud.practice_goal_text()=="CHECKPOINT: BOTH HELD","Drove the coached sector to the next mark with both crew")
	check(not g.rescue_practice_offer() and not g.next_dock_available() and FileAccess.get_file_as_bytes(SLOT)==seed,"No nested recovery, ranking or record writes")
	print("RESCUE PRACTICE HELD ",[g.run.tick,g.run.split,g.run.crew.aboard()])
	key(KEY_ESCAPE)
	check(g.menu and g.route==15 and g.boat==2 and not g.practice_run,"Escape restores original dock and mode")
	tap(JOY_BUTTON_A)
	check(g._ranked_origin() and g.run.split==0 and g.run.crew.aboard()==2,"Ordinary start still launches from the beginning")
	print("RESCUE PRACTICE CHECKS ",checks-errors,"/",checks)
	g.queue_free()
	await process_frame
	quit(int(errors>0))
