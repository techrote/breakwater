extends SceneTree
var g: Variant
var out := OS.get_environment("BW_INSPECT_OUT")
var visual := false
func _initialize() -> void: run.call_deferred()
func guard(ok: bool, label: String) -> bool:
	if not ok:
		printerr("PRACTICE_FAIL "+label)
		quit(1)
	return ok
func key(k: Key, pressed: bool) -> void:
	var event:=InputEventKey.new()
	event.physical_keycode=k
	event.keycode=k
	event.pressed=pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
func tap(k: Key) -> void: key(k,true);key(k,false)
func mouse(at: Vector2) -> void:
	var e:=InputEventMouseButton.new()
	e.position=at
	e.global_position=at
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	Input.parse_input_event(e)
	e=e.duplicate()
	e.pressed=false
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func snap(tag:String) -> bool:
	if not visual: return true
	for i in 3: await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	return img!=null and img.get_size()==Vector2i(640,360) and img.save_png(out.path_join(tag+".png"))==OK
func terminal() -> bool:
	var until:=Time.get_ticks_msec()+48000
	while g.run.done=="" and Time.get_ticks_msec()<until: await physics_frame
	key(KEY_W,false)
	while g._finish_wait>0.0 and Time.get_ticks_msec()<until: await process_frame
	return not g.run.done.is_empty() and g._finish_wait==0.0 and paused
func run() -> void:
	visual=DisplayServer.get_name()!="headless"
	root.size=Vector2i(640,360)
	g=load("res://breakwater.tscn").instantiate()
	root.add_child(g)
	await process_frame
	tap(KEY_3)
	tap(KEY_ENTER)
	key(KEY_W,true)
	if not guard(not g.demo_run and not g.practice_run and g.route==2,"normal campaign start"):return
	var saved_run: Node=g.run
	tap(KEY_B)
	if not guard(g.run==saved_run and not g.practice_run,"B during run ignored"):return
	if not guard(await terminal() and g.run.done=="CAPSIZED" and g.run.first_loss_tick>=0 and g.opening_practice_offer(),"actual ranked-origin capsize and offer"):return
	var leg: int=g.opening_practice_leg()
	var expected := 0
	for at: int in g.run.split_ticks:
		if at < g.run.first_loss_tick: expected += 1
	var x: float=lerpf(g.run.START,g.run.sea.finish,leg*0.25)
	var old_crew: int=g.run.crew.aboard()
	var old_tick: int=g.run.tick
	var first_loss: int=g.run.first_loss_tick
	var terminal_leg: int=g.run.split
	var old_cause: String=g.run.loss_cause
	var record: String=g.records.encode_to_text()
	if not guard(expected<g.run.split and leg==expected and old_crew<2 and not FileAccess.file_exists(g.SLOT) and await snap("01-terminal-offer"),"drill starts before first loss, not later capsize"):return
	if visual:
		var card: Rect2i=g.hud._score_rect(g.run.hull.get_global_transform_with_canvas().origin.x)
		var at:=Vector2(card.position+Vector2i(212,82))
		if not guard(g.hud.click(at)==KEY_B,"practice click target"):return
		mouse(at)
	else: tap(KEY_B)
	if not guard(g.run!=saved_run and g.run.done=="" and g.practice_run and g.run.split==leg and absf(g.run.hull.position.x-x)<0.1 and g.run.crew.aboard()==2 and not paused and await snap("02-unranked-leg"),"authored native quarter-start with same route and full crew"):return
	if not guard(g.hud.practice_goal_text()=="NEXT MARK: BOTH CREW","fresh practice goal"):return
	var recover := OS.get_environment("BW_BRACED_PRACTICE") == "1"
	key(KEY_W,true)
	key(KEY_SPACE,recover)
	if not guard(await terminal() and not g.opening_practice_offer() and g.records.encode_to_text()==record and not FileAccess.file_exists(g.SLOT),"practice completes native attempt with no records/nested offer"):return
	key(KEY_SPACE,false)
	var goal: String = g.hud.practice_goal_text()
	var expected_goal := "CHECKPOINT: BOTH HELD" if recover else "CHECKPOINT: CREW LOST"
	if not guard(goal==expected_goal and not g.run.split_ticks.is_empty(),"goal follows the actual mark: "+goal):return
	if recover and not guard(g.run.first_loss_tick>g.run.split_ticks[0] and g.run.done=="HOME","both reached the mark, run continued home"):return
	var practice_end: String=g.run.done
	var practice_crew: int=g.run.crew.aboard()
	var practice_tick: int=g.run.tick
	if not guard(await snap("03-practice-result"),"native practice result"):return
	tap(KEY_ESCAPE)
	if not guard(g.menu and not g.practice_run and g.route==2,"dock returns to same course without practice latch"):return
	tap(KEY_ENTER)
	if not guard(not g.practice_run and g.run.split==0 and absf(g.run.hull.position.x-g.run.START)<0.1,"new campaign starts from normal launch"):return
	print("PRACTICE_PASS ",JSON.stringify({"origin":"campaign","route":2,"actual_result":"CAPSIZED","tick":old_tick,"cause":old_cause,"crew":old_crew,"first_loss_tick":first_loss,"terminal_leg":terminal_leg,"zero_based_leg":leg,"start_x":x,"practice_crew":practice_crew,"checkpoint":goal,"practice_result":practice_end,"practice_tick":practice_tick,"no_records":true,"renderer":RenderingServer.get_video_adapter_name()}))
	g.queue_free()
	await process_frame
	quit(0)
