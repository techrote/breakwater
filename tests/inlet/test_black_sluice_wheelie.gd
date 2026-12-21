extends SceneTree
const Game := preload("res://breakwater.tscn")
func _initialize() -> void: go.call_deferred()
func key(code: Key,on: bool) -> void:
	var event:=InputEventKey.new()
	event.keycode=code; event.physical_keycode=code; event.pressed=on
	Input.parse_input_event(event);Input.flush_buffered_events()
func tap(code: Key) -> void: key(code,true);key(code,false)
func arm(g: Node, enabled: bool, airborne: bool, command: bool) -> Dictionary:
	tap(KEY_F9)
	var r: Node=g.run
	var h: Node=r.hull
	h.bow_recovery_trial=enabled
	# Matched wheelie launch or air control. No unseeded handling claim.
	r.sea.update(0.0,700.0)
	h.position=Vector2(700.0,r.sea.height(700.0)-(115.0 if airborne else 9.0))
	h.rotation=-0.83
	h.linear_velocity=Vector2(115,-12)
	h.angular_velocity=-0.5
	key(KEY_W,true)
	if command: key(KEY_D,true)
	var peak:=0.0
	var sum:=0.0
	var first:=0.0
	var aft:=0.0
	for i in 24:
		await physics_frame
		if i<9:
			sum+=h.applied_steering_torque
			peak=maxf(peak,h.nose_down_recovery)
			aft=maxf(aft,h.grip)
		if i==1: first=h.applied_steering_torque
	var row:={"fix":enabled,"air":airborne,"d":command,"torque":sum/9.0,"first":first,"recovery":peak,"grip":aft,"angle":h.rotation,"omega":h.angular_velocity,"crew":r.crew.aboard()}
	print("WHEELIE ",JSON.stringify(row))
	key(KEY_W,false)
	if command:key(KEY_D,false)
	tap(KEY_ESCAPE)
	await physics_frame
	return row
func go() -> void:
	if "--isolated-bow-control" not in OS.get_cmdline_user_args():
		quit(2)
		return
	var g:=Game.instantiate()
	root.add_child(g)
	await physics_frame
	var old:=await arm(g,false,false,true)
	var fix:=await arm(g,true,false,true)
	var air_old:=await arm(g,false,true,true)
	var air_fix:=await arm(g,true,true,true)
	var off:=await arm(g,true,false,false)
	var checks:=[old.grip>0.9,fix.grip>0.9,fix.torque>old.torque*1.15,fix.angle>old.angle,air_fix.torque==air_old.torque and air_fix.angle==air_old.angle and air_fix.recovery==0.0,off.torque==0.0 and off.recovery==0.0]
	print("WHEELIE CHECKS ",checks)
	g.queue_free()
	await process_frame
	quit(int(checks.has(false)))

