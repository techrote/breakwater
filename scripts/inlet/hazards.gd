extends Node2D
## A run-local hazard lane. Crossing a marker consumes it even if the boat
## backs up afterwards. Warnings and effects use simulation ticks, not wall time.
const SHARK := 0
const GULL := 1
const BEAM := 2
const SCHEDULE := [
	[], [], [],
	[[610,SHARK], [1380,GULL], [2170,SHARK], [2740,GULL]],
	[[730,BEAM], [1630,BEAM], [2590,BEAM]],
	[], # Still Reach: a sheltered recovery route.
	[[870,SHARK], [1920,SHARK]],
	[[1320,GULL]],
	[[1130,BEAM], [2260,BEAM]],
	[[680,GULL], [1420,GULL], [2220,GULL]],
	[[790,BEAM], [1760,SHARK], [2620,BEAM]],
	[], # Lost Mooring: crossed swells, no external interference.
	[[670,SHARK], [1300,GULL], [2040,SHARK], [2820,GULL]],
	[[740,BEAM], [1420,BEAM], [2260,BEAM], [3060,BEAM]],
	[[960,SHARK], [2180,SHARK], [3270,SHARK]],
	[[730,GULL], [1460,GULL], [2190,GULL], [3060,GULL]],
	[[680,BEAM], [1540,SHARK], [2440,GULL], [3340,BEAM]],
	[[730,SHARK], [1530,GULL], [2350,BEAM], [3340,SHARK], [3900,BEAM]],
]
const WARN := 66
const LIVE := 42
const LEAD := 165.0
const WIDTH := [125.0, 100.0, 146.0]
const TITLE := ["LASER SHARK", "ACID GULLS", "TRACTOR BEAM"]
const TINT := [Color("ff5b74"), Color("d9ff65"), Color("d89eff")]
const INK := Color("181831")
const Sea := preload("res://scripts/inlet/swell.gd")

var sea: Sea
var marks: Array
var next := 0
var fired: Array[Vector2i] = []
var active := -1
var started := 0
var clock := 0
var left := 0.0
var right := 0.0
var contacts := 0
var exposure := 0.0
var hit := false
var hp := 0
var hit_flash := 0
var warn_ticks := WARN
var live_ticks := LIVE
var now := 0
var wrecks: Array[Vector3] = []

func setup(ocean: Sea) -> void:
	sea = ocean
	marks = SCHEDULE[sea.route]
	z_index = 7

# Practice starts at a chart marker without retroactively firing old encounters.
func prime_before(x: float) -> void:
	while next < marks.size() and float(marks[next][0]) < x:
		next += 1

static func risk(speed: float, held: bool) -> float:
	return smoothstep(78.0, 153.0, absf(speed)) * (0.31 if held else 1.0)

func advance(x: float, tick: int) -> String:
	now = tick
	hit_flash = maxi(0,hit_flash-1)
	var warning := ""
	while next < marks.size() and x >= float(marks[next][0]):
		fired.append(Vector2i(next,tick))
		active = int(marks[next][1])
		warn_ticks = WARN
		live_ticks = LIVE
		if sea.route >= 5:
			# Shoal hazards pulse briefly; beam fields take longer to charge
			# and hold on station. The final sector gives less grace time.
			warn_ticks = int([69,75,85][active]) - (9 if sea.route>=12 else 0)
			live_ticks = int([38,29,51][active])
		started = tick
		left = float(marks[next][0])+LEAD
		right = left + float(WIDTH[active])
		next += 1
		hit = false
		hp = 1 if active == GULL else 2
		warning = TITLE[active] + " - EASE / BRACE"
	clock = tick - started
	if clock >= warn_ticks + live_ticks:
		active = -1
	queue_redraw()
	return warning

func care_throttle(x: float) -> float:
	return 0.26 if active >= 0 and x < right else 0.70

func affects(pos: Vector2) -> bool:
	if active < 0 or clock < warn_ticks or pos.x < left or pos.x >= right:
		return false
	var height := sea.height(pos.x)
	if active == SHARK:
		return pos.y >= height-24.0
	if active == GULL:
		return pos.y >= height-77.0 and pos.y <= height+22.0
	return pos.y >= height-130.0 and pos.y <= height+20.0

func step(b: RigidBody2D, crew: Node, tick: int, brace: bool) -> String:
	var warning := advance(b.position.x,tick)
	if not affects(b.position):
		return warning
	var load := risk(b.linear_velocity.x,brace)
	if load <= 0.0:
		return warning
	if not hit:
		hit = true
		contacts += 1
		crew.impact(0.34 + load * [0.98,0.82,0.91][active])
	exposure += load
	var profile := sin(PI * clampf(float(clock-warn_ticks+1)/live_ticks,0.0,1.0))
	match active:
		SHARK:
			b.apply_central_force(b.mass * Vector2(-92.0,-54.0) * load * profile)
			b.apply_torque(-b.inertia * load * 0.9 * profile)
		GULL:
			b.apply_central_force(b.mass * Vector2(-78.0,26.0) * load * profile)
		BEAM:
			b.apply_central_force(b.mass * Vector2(-32.0,-190.0) * load * profile)
			b.apply_torque(b.inertia * load * 1.9 * profile)
	return warning

func _emitter_center() -> Vector2:
	var mid := (left+right)*0.5
	var y := sea.height(mid)
	match active:
		SHARK:
			return Vector2(lerpf(left-30.0,right+12.0,clampf(float(clock)/(warn_ticks+live_ticks),0,1))+7,y-5)
		GULL:
			return Vector2(mid,y-77)
		BEAM:
			return Vector2(mid,y-108)
	return Vector2.INF

func targets() -> Array:
	if active<0 or hp<=0: return []
	var center := _emitter_center()
	return [{"id": next-1, "rect": Rect2(center-Vector2(13,8),Vector2(26,16))}]

func damage(id: int, point: Vector2) -> bool:
	if active<0 or id!=next-1 or hp<=0: return false
	hp -= 1
	hit_flash = 9
	if hp>0: return false
	wrecks.append(Vector3(point.x,point.y,now))
	active = -1
	queue_redraw()
	return true

func _wrecks() -> void:
	for wreck in wrecks:
		var t := float(now)-wreck.z
		if t>240: continue
		for i in 5:
			var dx := float(i-2)*(5.0+t*0.16)
			var x := wreck.x+dx+t*0.16
			var y := minf(sea.height(x)+t*0.035,wreck.y+t*t*0.012+float(i)*2.2)
			_area(x,y,3+i%3,2,INK.lerp(Color("ad6b45"),maxf(0.0,1.0-t/180.0)))

func _area(x: float,y: float,w: float,h: float,c: Color) -> void:
	draw_rect(Rect2(roundf(x), roundf(y), w, h),c)

func _bird(x: float,y: float,bob: float,c: Color) -> void:
	draw_polyline(PackedVector2Array([Vector2(x-15,y+bob),Vector2(x-7,y-5),Vector2(x,y),Vector2(x+7,y-5),Vector2(x+15,y+bob)]),INK,4.0)
	draw_polyline(PackedVector2Array([Vector2(x-15,y+bob),Vector2(x-7,y-5),Vector2(x,y),Vector2(x+7,y-5),Vector2(x+15,y+bob)]),c,2.0)
	_area(x+3,y,4,2,Color("ffcb6a"))

func _draw() -> void:
	_wrecks()
	if active < 0:
		return
	var mid := (left+right)*0.5
	var y := sea.height(mid)
	var color: Color = TINT[active]
	var firing := clock >= warn_ticks
	# Both edges are marked. Slow outside the bracket; the timer is visible.
	for edge: float in [left,right]:
		_area(edge-1,y-40,3,45,INK)
		_area(edge,y-39,1,40,color)
		_area(edge-4,y-40,9,2,color)
	for x in range(int(left),int(right),8):
		_area(x,y+7,4,2,Color(color,0.75))
	_area(mid-21,y-49,42,7,INK)
	var fraction := 1.0 - float(clock)/warn_ticks if not firing else 1.0-float(clock-warn_ticks)/live_ticks
	_area(mid-19,y-47,38*clampf(fraction,0.0,1.0),3,color)
	var lumin := Color("fff6dc")
	match active:
		SHARK:
			var fin := Vector2(lerpf(left-30.0,right+12.0,clampf(float(clock)/(warn_ticks+live_ticks),0,1)),y+2)
			draw_colored_polygon(PackedVector2Array([fin+Vector2(-27,3),fin+Vector2(-9,-5),fin+Vector2(4,-18),fin+Vector2(11,-6),fin+Vector2(25,2),fin+Vector2(12,9),fin+Vector2(-9,10)]),INK)
			_area(fin.x+12,fin.y-2,4,2,color)
			_area(left,y-13,right-left,3 if firing else 1,Color(color,0.95 if firing else 0.42))
			if firing: _area(left,y-12,right-left,1,lumin)
		GULL:
			for i in 3:
				var x := mid+float(i-1)*28.0
				_bird(x,y-79.0-float(i%2)*12, sin(float(clock+i*9)*0.23)*8,color)
				if firing:
					var phase := fposmod(float(clock-warn_ticks+i*7),19.0)/19.0
					_area(x-1,lerpf(y-76,y,phase),3,6,color)
					_area(x-8,y-3,16,3,Color(color,0.72))
		BEAM:
			var top := y-104.0
			draw_colored_polygon(PackedVector2Array([Vector2(mid-14,top),Vector2(mid+14,top),Vector2(right,y),Vector2(left,y)]),Color(color,0.30 if firing else 0.09))
			draw_line(Vector2(mid-14,top),Vector2(left,y),color,1)
			draw_line(Vector2(mid+14,top),Vector2(right,y),color,1)
			draw_colored_polygon(PackedVector2Array([Vector2(mid-27,top-2),Vector2(mid-12,top-13),Vector2(mid+10,top-13),Vector2(mid+26,top-2),Vector2(mid+15,top+4),Vector2(mid-16,top+4)]),INK)
			_area(mid-11,top-12,19,5,color)
			for i in 4:
				_area(mid-19+i*11,top-1,5,2,lumin)
			if firing:
				for i in 5:
					var level := fposmod(float(i*17+(clock-warn_ticks)*4),84.0)
					var width := lerpf(14.0,(right-left)*0.45,level/84.0)
					_area(mid-width,top+level,width*2,1,Color(color,0.66))
	var mark := _emitter_center()
	_area(mark.x-4,mark.y-2,8,5,INK)
	_area(mark.x-3,mark.y-1,6,2,lumin if hit_flash>0 else color)
	if hp>1: _area(mark.x-1,mark.y+2,2,1,lumin)
