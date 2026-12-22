extends SceneTree
const Game := preload("res://breakwater.tscn")
var g: Variant
var checks := 0
var fail := 0
func _initialize() -> void: main.call_deferred()
func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: fail+=1; push_error(message)
func press(b: JoyButton, down: bool) -> void:
	var e:=InputEventJoypadButton.new()
	e.device=7
	e.button_index=b
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func tap(b: JoyButton) -> void: press(b,true);press(b,false)
func main() -> void:
	g=Game.instantiate()
	root.add_child(g)
	await process_frame
	check(g.menu and not g.show_help,"first dock")
	tap(JOY_BUTTON_B)
	check(g.menu and not g._quitting,"plain dock B never quits")
	tap(JOY_BUTTON_Y)
	check(g.show_help,"Y opens guide")
	press(JOY_BUTTON_B,true)
	check(g.menu and not g.show_help and not g._quitting,"B closes guide without quitting")
	press(JOY_BUTTON_B,true)
	check(g.menu and not g._quitting,"repeated held B remains safe")
	press(JOY_BUTTON_B,false)
	tap(JOY_BUTTON_A)
	check(not g.menu and not g.frozen and g.run.done=="","A starts normal race")
	var r: Node=g.run
	tap(JOY_BUTTON_B)
	check(not g.menu and g.run==r,"active B does not end race")
	tap(JOY_BUTTON_START)
	check(g.frozen and paused,"Start pauses")
	tap(JOY_BUTTON_B)
	check(g.menu and not g.frozen and not paused and g.run!=r and g.run.done=="" and not g._quitting,"paused B returns to active dock")
	tap(JOY_BUTTON_B)
	check(g.menu and not g._quitting,"immediate extra B still cannot quit")
	# A minimal synthetic result state exercises existing dispatch only.
	tap(JOY_BUTTON_A)
	g.run.done="CAPSIZED"
	tap(JOY_BUTTON_B)
	check(g.menu and not g._quitting,"results B retains Dock behavior")
	tap(JOY_BUTTON_Y);tap(JOY_BUTTON_Y)
	check(g.menu and not g.show_help,"Y still closes guide")
	print("PAD_BACK_CHECKS ",checks," failures ",fail)
	g.queue_free()
	await process_frame
	await process_frame
	quit(int(fail!=0))
