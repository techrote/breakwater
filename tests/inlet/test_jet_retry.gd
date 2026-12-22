extends SceneTree

const Game := preload("res://breakwater.tscn")
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func expect(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(why)

func raw_key(key: Key, pressed: bool) -> void:
	var evt := InputEventKey.new()
	evt.keycode = key
	evt.physical_keycode = key
	evt.pressed = pressed
	Input.parse_input_event(evt)
	Input.flush_buffered_events()

func _run() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await physics_frame
	game._key(KEY_ENTER)
	await physics_frame
	expect(not game.menu and game.pilot == "" and not game.sandbox_run,"official manual stock start")
	expect(game.hud.jet_status_text() == "JET READY", "clean start should advertise a charged jet")
	raw_key(KEY_F,true)
	for i in 4: await physics_frame
	expect(game.run.hull.stern_boost_count == 0 and game.assist, "old F ignited boost or failed to toggle cruise")
	raw_key(KEY_F,false)
	expect(game.hud.jet_status_text() == "JET READY", "clean start should advertise a charged jet")
	raw_key(KEY_F,true)
	raw_key(KEY_F,false)
	await physics_frame
	expect(not game.assist, "old F repeat did not leave cruise")
	raw_key(KEY_SPACE,true)
	for i in 3: await physics_frame
	expect(game.run.braced and not game.precision_throttle and not game.assist
		and game.run.hull.stern_boost_count==0, "holding Space must brace, not cruise, boost or precision")
	raw_key(KEY_SPACE,false)
	raw_key(KEY_CTRL,true)
	raw_key(KEY_W,true)
	for i in 3: await physics_frame
	expect(game.precision_throttle and not game.run.braced and game.run.hull.stern_boost_count == 0,
		"Ctrl+W precision must not brace or boost")
	raw_key(KEY_W,false)
	raw_key(KEY_CTRL,false)
	await physics_frame
	var fx: bool = game.water_effects
	raw_key(KEY_V,true)
	for i in 3: await physics_frame
	expect(game.look_astern and game.water_effects==fx and not game.run.braced and not game.precision_throttle
		and game.run.hull.stern_boost_count == 0, "V must affect the camera only")
	raw_key(KEY_V,false)
	for i in 3: await physics_frame
	expect(not game.look_astern and game.water_effects==fx, "release V must stop looking astern without changing water FX")
	raw_key(KEY_SHIFT,true)
	expect(Input.is_key_pressed(KEY_SHIFT),"synthetic key did not reach the real raw Shift channel")
	for i in 4: await physics_frame
	var old_hull = game.run.hull
	expect(old_hull.stern_boost_count == 1 and not game.run.braced,"Shift must boost without bracing")
	game._key(KEY_R)
	var retry_hull = game.run.hull
	expect(old_hull != retry_hull and retry_hull.stern_boost_ready and retry_hull.stern_boost_count == 0,
		"real in-game Retry did not replace hull with a full charge")
	for i in 75: await physics_frame
	expect(Input.is_key_pressed(KEY_SHIFT) and retry_hull.stern_boost_ready
		and retry_hull.stern_boost_count == 0,"pre-Retry held Shift consumed new charge")
	raw_key(KEY_SHIFT,false)
	await physics_frame
	expect(not Input.is_key_pressed(KEY_SHIFT),"raw Shift release did not reach the Input channel")
	raw_key(KEY_SHIFT,true)
	for i in 4: await physics_frame
	expect(retry_hull.stern_boost_count == 1 and retry_hull.stern_boost_time > 0.0,
		"fresh raw Shift press did not fire after Retry")
	expect(game.hud.jet_status_text() == "JET BURNING", "HUD did not identify the active stock burn")
	for i in 18: await physics_frame
	expect(game.hud.jet_status_text().begins_with("JET 0."), "HUD did not show the actual recharge countdown")
	for i in 60: await physics_frame
	expect(game.hud.jet_status_text() == "RELEASE SHIFT" and retry_hull.stern_boost_count == 1,
		"held Shift after recharge must advertise release rather than repeat")
	raw_key(KEY_SHIFT,false)
	await physics_frame
	expect(game.hud.jet_status_text() == "JET READY", "releasing Shift must show ready immediately")
	raw_key(KEY_SHIFT,true)
	for i in 4: await physics_frame
	expect(game.hud.jet_status_text() == "JET BURNING" and retry_hull.stern_boost_count == 2,
		"fresh Shift must ignite again once the HUD advertises ready")
	raw_key(KEY_SHIFT,false)
	game.queue_free()
	await process_frame
	print("RAW CONTROLS AND RETRY CHECKS ",checks," FAILURES ",failures)
	quit(int(failures>0))
