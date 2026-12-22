extends SceneTree
var g: Variant
var out := OS.get_environment("BW_INSPECT_OUT")
var visual := false
func _initialize() -> void: run.call_deferred()
func guard(ok: bool, label: String) -> bool:
	if not ok:
		printerr("INSPECT_FAIL "+label)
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
func pad_y() -> void:
	for down in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.device=0
		e.button_index=JOY_BUTTON_Y
		e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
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
func state() -> Array:
	var r: Variant=g.run
	return [r.done,r.tick,r.crew.aboard(),r.first_loss_tick,r.loss_cause,g.best(),g.cleared_count(),g._active_us,r.hull.position,r.hull.rotation,r.hull.linear_velocity,paused,g._finish_wait,FileAccess.file_exists(g.SLOT)]
func run() -> void:
	visual=DisplayServer.get_name()!="headless"
	root.size=Vector2i(640,360)
	g=load("res://breakwater.tscn").instantiate()
	root.add_child(g)
	await process_frame
	tap(KEY_3)
	tap(KEY_F)
	key(KEY_W,true)
	if not guard(g.demo_run and g.pilot=="" and not FileAccess.file_exists(g.SLOT),"ordinary demo takeover start"):return
	tap(KEY_I)
	if not guard(not g.result_inspect,"ignore I while racing"):return
	var until:=Time.get_ticks_msec()+65000
	while g.run.done=="" and Time.get_ticks_msec()<until: await physics_frame
	key(KEY_W,false)
	if not guard(g.run.done=="CAPSIZED" and g.run.crew.aboard()==0 and g.run.first_loss_tick>=0,"native capsize"):return
	tap(KEY_I)
	if not guard(not g.result_inspect,"ignore I during finish animation"):return
	while g._finish_wait>0.0 and Time.get_ticks_msec()<until: await process_frame
	var frozen_state:=state()
	if not guard(paused and g._finish_wait==0.0 and await snap("01-capsize-results"),"native finish and full card"):return
	var card: Rect2i=g.hud._score_rect(g.run.hull.get_global_transform_with_canvas().origin.x)
	var retry:=Vector2(card.position+Vector2i(11,80))
	if visual and not guard(g.hud.click(Vector2(560,333))==KEY_I and g.hud.click(retry)==KEY_ENTER,"full-card click targets"):return
	tap(KEY_I)
	if not guard(g.result_inspect and await snap("02-capsize-inspect") and state()==frozen_state,"inspect does not modify terminal state"):return
	if visual:
		if not guard(g.hud.click(retry)==0 and g.hud.click(Vector2(560,333))==KEY_I,"card hidden but restore clickable"):return
		mouse(Vector2(560,333))
	else: tap(KEY_I)
	if not guard(not g.result_inspect and await snap("03-capsize-restored") and state()==frozen_state,"restore unchanged terminal state"):return
	if visual and not guard(g.hud.click(retry)==KEY_ENTER,"restore retry target"):return
	pad_y()
	if not guard(g.result_inspect and g.pad_prompt and state()==frozen_state,"controller Y opens once"):return
	pad_y()
	if not guard(not g.result_inspect and state()==frozen_state,"controller Y restores once"):return
	print("INSPECT_STATE ",str(frozen_state)," renderer=",RenderingServer.get_video_adapter_name())
	tap(KEY_I)
	tap(KEY_ENTER)
	if not guard(not paused and not g.result_inspect and g.run.done=="" and not g.demo_run,"Retry resets inspect state"):return
	tap(KEY_ESCAPE)
	tap(KEY_I)
	if not guard(g.menu and g.show_help and not g.result_inspect,"Dock I still opens field guide"):return
	print("INSPECT_PASS")
	g.queue_free()
	await process_frame
	quit(0)
