extends RefCounted

# Local arcade sea. Down-positive world coordinates. The renderer and every
# contact query the same travelling crests. No native Water cell is modified.
const LEVEL := 236.0
const LENGTHS := [2820.0, 3400.0, 3840.0]
const NAMES := ["PALM CUT", "SUNSET RIP", "SQUALL LINE"]
const AMPLITUDE := [14.5, 21.0, 26.0]
const STEP := 3
const RANGE := 1120
var route := 0
var finish := 0.0
var time := 0.0
var _start := 0
var _height := PackedFloat32Array()
var _motion := PackedFloat32Array()

func _init(which: int) -> void:
	route = which
	finish = LENGTHS[which]
	_height.resize(RANGE / STEP + 3)
	_motion.resize(_height.size())

# Different wave groups leave recovery intervals between the two bars.
func energy(x: float) -> float:
	var u := x / finish
	var entry := smoothstep(180.0, 590.0, x)
	var fade := 1.0 - smoothstep(0.87, 1.02, u)
	var sets := 0.70 + 0.28 * sin(u * 21.0 + 2.3) + 0.14 * sin(u * 41.0)
	sets += 0.65 * smoothstep(0.63, 0.74, u) * (1.0 - smoothstep(0.76, 0.84, u))
	return 0.075 + maxf(0.30,sets) * entry * fade

func sample(x: float, t: float) -> float:
	var a := x * (0.023 + route * 0.0012) + t * (1.3 + route * 0.34) + route
	var b := x * 0.039 + t * 2.52 + 0.43 * route
	var c := x * 0.012 - t * 1.4
	return LEVEL - energy(x) * float(AMPLITUDE[route]) * (
		sin(a) - 0.15 * cos(2.0*a) + 0.36 * sin(b) + 0.21 * cos(c) + 0.06 * sin(3.0*b))

func update(t: float, x: float) -> void:
	time = t
	_start = floori((x - 450.0) / STEP) * STEP
	for i in _height.size():
		var at := float(_start + i*STEP)
		var y := sample(at,t)
		_height[i] = y
		_motion[i] = (sample(at,t + 1.0/60.0) - y) * 60.0

func height(x: float) -> float:
	var at := (x - _start) / STEP
	var i := floori(at)
	if i < 0 or i+1 >= _height.size(): return sample(x,time)
	return lerpf(_height[i],_height[i+1],at-i)

func velocity(x: float) -> float:
	var at := (x - _start) / STEP
	var i := floori(at)
	if i < 0 or i+1 >= _motion.size(): return (sample(x,time+1.0/60.0)-sample(x,time))*60.0
	return lerpf(_motion[i], _motion[i+1], at-i)
