extends SceneTree
const Run := preload("res://scripts/inlet/crossing.gd")
const DT := 1.0/60
var run: Run
var failures := 0
var stage := -1
var max_w := 0.0
var max_v := 0.0
var max_pin := 0.0
var splashes := 0
var first_loss := -1
var t := 0
var count := 0
var losses := 0
var detailed := false

func _initialize() -> void: _next.call_deferred()

func _next() -> void:
	stage+=1
	if stage >= 9:
		print("CHECKS ",count," failures ",failures," losses ",losses)
		quit(1 if failures>0 else 0)
		return
	run=Run.new()
	root.add_child(run)
	run.prepare(int(stage/3.0),stage%3)
	t=0
	max_w=0.0
	max_v=0.0
	max_pin=0.0
	splashes=0
	first_loss=-1
	detailed=false

func _physics_process(_delta:float)->bool:
	if not is_instance_valid(run):return false
	t+=1
	run.step(1.0,0.0,false)
	var c:=run.crew
	var b:=run.hull
	splashes+=run.splash.size()
	if first_loss<0 and c.aboard()<2:first_loss=t
	if splashes>c.overboard():
		failures+=1
	for r in c._riders:
		if r.seat:
			max_pin=maxf(max_pin,b.to_global(b.seats[r.vest.costume]).distance_to(r.vest.to_global(Vector2(0,5.5))))
		for p in r.parts:
			count+=1
			var w:=absf(p.angular_velocity)
			var v:=p.linear_velocity.length()
			max_w=maxf(max_w,w)
			max_v=maxf(max_v,v)
			if w>120 or v>700 or not p.global_transform.is_finite():
				if not detailed:print("HIGH ",stage," tick ",t," ",p.name," vel ",v," ang ",w," x ",p.global_position," loc ",b.to_local(p.global_position))
				detailed=true
				failures+=1
	if run.done!="" or t>=3500:
		print("%d %d %s tick %d first %d aboard %d splash %d max_w %.3f max_v %.3f max_pin %.3f"%[int(stage/3.0),stage%3,run.done,t,first_loss,c.aboard(),splashes,max_w,max_v,max_pin])
		losses+=c.overboard()
		run.queue_free()
		run=null
		_next.call_deferred()
	return false
