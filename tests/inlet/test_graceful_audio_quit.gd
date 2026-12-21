extends SceneTree
const Game := preload("res://breakwater.tscn")
func _initialize() -> void:
	main.call_deferred()
func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func main() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	key(KEY_ENTER,true)
	key(KEY_ENTER,false)
	key(KEY_W,true)
	await create_timer(.7).timeout
	print("AB_ACTIVE drive=",game.sound._active," motor=",game.sound._motor.playing," wash=",game.sound._foam.playing," tick=",game.run.tick)
	assert(game.sound._active and game.sound._motor.playing and game.run.tick > 15)
	var opts := OS.get_cmdline_user_args()
	if "dock" in opts or "window" in opts:
		assert(not game.muted)
		if "dock" in opts:
			key(KEY_ESCAPE,true)
			key(KEY_ESCAPE,false)
			assert(game.menu and not game._quitting)
		if "window" in opts:
			root.close_requested.emit()
			root.close_requested.emit()
		else:
			key(KEY_ESCAPE,true)
			key(KEY_ESCAPE,false)
		assert(game._quitting and not game.sound._motor.playing and not game.sound._foam.playing)
		assert(not game.muted)
		print("QUALIFIED_SHUTDOWN ",opts," actual Game path")
		return
	if "mute" in opts: game.sound.set_muted(true)
	if "drain" in opts: await create_timer(.35).timeout
	print("AB_QUIT motor=",game.sound._motor.playing," wash=",game.sound._foam.playing)
	key(KEY_W,false)
	quit(0)
