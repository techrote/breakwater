extends SceneTree
const Crossing := preload("res://scripts/inlet/crossing.gd")
var round: Crossing
var arm:=0
var failed:=0
var high_sea:=0.0
var start_us:=0
const ARMS := [[3,true,true],[3,true,false],[2,true,true],[2,false,true]]
func _initialize() -> void: next.call_deferred()
func next() -> void:
	if arm==ARMS.size():
		print("OUTER BAR DRIVING FAILURES ",failed)
		quit(int(failed>0));return
	round=Crossing.new()
	root.add_child(round)
	round.prepare(2,ARMS[arm][0],0,ARMS[arm][1])
	high_sea=0.0
	start_us=Time.get_ticks_usec()
func _physics_process(_dt: float) -> bool:
	if not is_instance_valid(round):return false
	var b:=round.hull
	var careful: bool=ARMS[arm][2]
	var gas:=1.0 if arm<2 else .70
	var trim:=clampf((-.10-b.rotation)*2.0-b.angular_velocity*.40,-1,1) if careful else 0.0
	round.step(gas,trim,careful)
	high_sea=maxf(high_sea,absf(round.sea.height(b.position.x)-236))
	if round.done.is_empty():return false
	var n:=round.crew.aboard()
	var ok:=true
	if arm==0: ok=round.done=="HOME" and n==2 and round.worst>1.0 and round.hull.stern_boost_count==0
	if arm==1: ok=n<2 and round.first_loss_tick>=0 and round.hull.stern_boost_count==0
	if not ok:
		failed+=1
		push_error("Outer Bar safe or greedy witness fell outside its expected outcome")
	print("OUTER BAR DRIVE ",JSON.stringify({"arm":arm,"craft":b.craft,"braced":careful,"home":round.done,"retained":n,"ticks":round.tick,"first_loss":round.first_loss_tick,"slam":round.worst,"air":round.max_air,"peak_wave_on_path":high_sea,"peak_pitch":round.peak,"wall_s":(Time.get_ticks_usec()-start_us)/1000000.0}))
	round.queue_free()
	round=null
	arm+=1
	next.call_deferred()
	return false
