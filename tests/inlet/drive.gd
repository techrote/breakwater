extends SceneTree
const Run := preload("res://scripts/inlet/crossing.gd")
var stage: Run
var cases := []
var id := ""
var t := 0
var file: FileAccess
var mode := 3

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--helm="): mode = int(arg.get_slice("=",1))
	for r in 3:
		for m in 3:
			for k: String in (["full","care","lean","save"] if m==0 else ["full","care"]):
				cases.append([r,m,k])
	_next.call_deferred()

func _next() -> void:
	if cases.is_empty():
		quit()
		return
	var p: Array = cases.pop_front()
	id = "%d%d-%s"%p
	stage = Run.new()
	root.add_child(stage)
	stage.prepare(p[0],p[1])
	stage.hull.helm.mode = mode
	t = 0
	file = FileAccess.open("user://"+id+".csv",FileAccess.WRITE)
	file.store_line("tick,x,y,vx,vy,pitch,angular,wet,air,slam,grip,aboard,datum,authority,confidence,signal")

func _physics_process(_delta: float) -> bool:
	if not is_instance_valid(stage): return false
	var b := stage.hull
	t += 1
	var care := id.ends_with("care")
	var gas := 1.0
	var trim := 0.0
	if care:
		gas = 0.7
		trim = clampf((-0.10-b.rotation)*2.0 - b.angular_velocity*0.40,-1,1)
	# Matched high authority controls, with no pose edits. Try to save the
	# lift once the bow exceeds 30 degrees.
	if id.ends_with("lean"): trim = -1.0 if t >= 180 and t < 300 else 0.0
	if id.ends_with("save"):
		trim = -1.0 if t >= 180 and t < 245 else (1.0 if b.rotation < -0.53 else 0.0)
	stage.step(gas,trim,care)
	file.store_line("%d,%.4f,%.4f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%d,%.4f,%.4f,%.4f,%.4f"%[
		t,b.position.x,b.position.y,b.linear_velocity.x,b.linear_velocity.y,rad_to_deg(b.rotation),
		b.angular_velocity,b.wet,b.air_time,b.impact,b.grip,stage.crew.aboard(),b.helm.datum,b.helm.authority,b.helm.confidence,trim])
	if stage.done != "" or t >= 3500:
		print("DRIVE ",id," ",stage.done, " ",t," x %.1f pitch %.1f peak speed %.1f air %.2f slam %.2f aboard %d"%[
			b.position.x,stage.peak,stage.fastest,stage.max_air,stage.worst,stage.crew.aboard()])
		file.close()
		stage.queue_free()
		stage = null
		_next.call_deferred()
	return false
