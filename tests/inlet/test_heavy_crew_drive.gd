extends SceneTree
const Crossing := preload("res://scripts/inlet/crossing.gd")
var round: Crossing
var arm:=0
var failed:=0
var high_sea:=0.0
var start_us:=0
const ARMS := [[3,true,true,false],[3,true,false,false],[3,true,true,true],[3,true,false,true]]
func _initialize() -> void: next.call_deferred()
func next() -> void:
	if arm==ARMS.size():
		print("HEAVY CREW DRIVING FAILURES ",failed)
		quit(int(failed>0));return
	round=Crossing.new()
	root.add_child(round)
	round.prepare(2,ARMS[arm][0],0,ARMS[arm][1],ARMS[arm][3])
	high_sea=0.0
	start_us=Time.get_ticks_usec()
func _physics_process(_dt: float) -> bool:
	if not is_instance_valid(round):return false
	var b:=round.hull
	var careful: bool=ARMS[arm][2]
	var gas:=1.0
	var trim:=clampf((-.10-b.rotation)*2.0-b.angular_velocity*.40,-1,1) if careful else 0.0
	round.step(gas,trim,careful)
	high_sea=maxf(high_sea,absf(round.sea.height(b.position.x)-236))
	if round.done.is_empty():return false
	var n:=round.crew.aboard()
	var capacity:=round.crew.total()
	var ok:=true
	if arm==0 or arm==2: ok=round.done=="HOME" and n==capacity and round.worst>1.0 and round.hull.stern_boost_count==0
	if arm==1 or arm==3: ok=n<capacity and round.first_loss_tick>=0 and round.hull.stern_boost_count==0
	if not ok:
		failed+=1
		push_error("Outer Bar safe or greedy witness fell outside its expected outcome")
	print("HEAVY CREW DRIVE ",JSON.stringify({"arm":arm,"craft":b.craft,"braced":careful,"home":round.done,"retained":n,"capacity":capacity,"x":b.position.x,"first_loss_cause":round.loss_cause,"ticks":round.tick,"first_loss":round.first_loss_tick,"slam":round.worst,"air":round.max_air,"peak_wave_on_path":high_sea,"peak_pitch":round.peak,"wall_s":(Time.get_ticks_usec()-start_us)/1000000.0}))
	round.queue_free()
	round=null
	arm+=1
	next.call_deferred()
	return false
