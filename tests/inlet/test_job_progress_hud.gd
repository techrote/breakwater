extends SceneTree
const Hud := preload("res://scripts/inlet/hud.gd")
const Intercept := preload("res://scripts/inlet/intercept_job.gd")

class DrawProbe extends Hud:
	var bars: Array[Rect2i] = []
	var route_ticks := 0
	func _bar(x: int,y: int,w: int,h: int,_c: Color) -> void:
		bars.append(Rect2i(x,y,w,h))
	func _route_ticks(_route: int,_x: int,_y: int,_w: int,_scale: int) -> void:
		route_ticks += 1

class Job extends Node:
	var cargo_run := false
	var intercept_run := false
	var heroic_run := false
	var fume_wing_run := false
	var dive_survey_run := false
	var cargo_job := {"berth_right": 950.0}
	var route := 0
	var survey := 0.0
	func dive_survey_progress() -> float: return survey

class Crossing extends Node:
	var distance := 0.6
	var done := ""

var failures := 0
func _initialize() -> void: verify.call_deferred()
func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func expect(hud: DrawProbe, run: Crossing, boat: Node2D, progress: float, course: bool) -> void:
	hud.bars.clear()
	hud.route_ticks = 0
	hud._draw_route_progress(run,boat)
	var width := roundi(215*progress)
	check(hud.bars.has(Rect2i(239,14,int(215*progress) if course else width,3)),"Fill shows the selected progress source")
	check(hud.bars.has(Rect2i(234+width,8,9,1)),"Marker follows the same source, not unrelated campaign distance")
	check(hud.route_ticks==int(course),"Campaign landmarks are only shown for route progress")
	check(hud.bars.size()==(9 if course else 3),"No extra route marker in the job HUD")

func verify() -> void:
	var hud := DrawProbe.new()
	var job := Job.new()
	var run := Crossing.new()
	var boat := Node2D.new()
	hud.ui = job
	expect(hud,run,boat,0.6,true)
	job.cargo_run=true
	boat.position.x=138.0+0.25*(950.0-158.0)
	expect(hud,run,boat,0.25,false)
	run.done="CARGO DELIVERED"
	expect(hud,run,boat,1.0,false)
	job.cargo_run=false
	job.intercept_run=true
	run.done=""
	boat.position.x=lerpf(Intercept.START_X,Intercept.LIMIT_X,0.75)
	expect(hud,run,boat,0.75,false)
	run.done="INTERCEPT COMPLETE"
	expect(hud,run,boat,1.0,false)
	job.heroic_run=true
	expect(hud,run,boat,0.6,true)
	job.intercept_run=false
	job.heroic_run=false
	job.dive_survey_run=true
	run.done=""
	for sample: float in [0.0,1.0/3.0,2.0/3.0,0.0,1.0]:
		job.survey=sample
		expect(hud,run,boat,sample,false)
	hud.free()
	job.free()
	run.free()
	boat.free()
	print("JOB PROGRESS CHECKS 44 failures ",failures)
	quit(int(failures>0))
