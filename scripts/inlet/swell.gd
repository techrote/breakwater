extends RefCounted

# Local arcade sea. Down-positive world coordinates. The renderer and every
# contact query the same travelling crests. No native Water cell is modified.
const LEVEL := 236.0
const LENGTHS := [
	2820.0, 3400.0, 3840.0, 3250.0, 3680.0, 2580.0,
	2900.0, 3070.0, 3360.0, 3210.0, 3500.0, 3180.0,
	3650.0, 3800.0, 4100.0, 3930.0, 4220.0, 4380.0
]
const NAMES := [
	"PALM CUT", "SUNSET RIP", "SQUALL LINE", "FOWL PLAY", "DOCK 51", "STILL REACH",
	"RUST NARROWS", "CINDER FERRY", "GLASS SOUND", "GULL WORKS", "ECHO LOCK", "LOST MOORING",
	"SALT CIRCUIT", "ION BASIN", "BLACK CAPE", "FUME BANK", "NULL CHANNEL", "LAST SIGNAL"
]
const THEMES := [0, 1, 2, 3, 4, 0, 1, 1, 4, 3, 4, 2, 0, 4, 2, 3, 4, 2]
const BRIEFS := [
	"SHELTERED CHANNEL", "CROSS SWELLS", "HEAVY SETS", "LASERS / ACID", "TRACTOR FIELD", "LONG LOW SWELL / CLEAR RUN",
	"SHARK PATROLS / TWO BARS", "CROSS SEAS / ONE ACID PASS", "LONG CRESTS / TRACTOR FIELDS",
	"ACID GULLS / THREE PASSES", "TRACTOR FIELDS / SHARK",
	"CROSSED SETS / NO CONTACTS", "LASERS / ACID IN ALTERNATION",
	"FOUR TRACTOR FIELDS", "OPEN SEA / SHARK PATROLS", "ACID GULLS / SHORT SETS",
	"TRACTOR / LASER / ACID", "FINAL RUN / FIVE CONTACTS"
]
const LIMITS := [90, 90, 90, 95, 105, 80, 90, 95, 100, 100, 105, 95, 115, 120, 125, 125, 130, 135]
const PAR := [21.0, 26.0, 33.0, 33.0, 39.0, 23.0, 28.0, 29.0, 33.0, 34.0, 37.0, 31.0, 40.0, 44.0, 43.0, 44.0, 48.0, 52.0]
const AMPLITUDE := [14.5, 21.0, 26.0, 16.0, 19.0, 10.0, 13.0, 15.0, 15.0, 14.0, 16.5, 17.8, 15.8, 16.0, 20.5, 18.2, 17.0, 19.5]
# Expansion-only authored ocean rows, keyed by route - 5:
# primary spacing, travel rate, phase, cross sea weight, set phase, swell-bar centre, width.
const OPEN_WATER := [
	[0.0180, 1.36, 0.30, 0.19, 0.00, 0.57, 0.19], # Still Reach: low rolling swell
	[0.0245, 1.81, 1.25, 0.31, 1.30, 0.48, 0.10], # Rust Narrows: compact bars
	[0.0215, 1.79, 2.04, 0.41, 2.70, 0.68, 0.12], # Cinder Ferry: late crossing swell
	[0.0175, 1.47, 3.50, 0.26, 3.40, 0.56, 0.09], # Glass Sound: stretched crests
	[0.0240, 1.89, 4.70, 0.30, 0.85, 0.41, 0.11], # Gull Works: shallow short sets
	[0.0251, 2.05, 5.17, 0.32, 4.10, 0.69, 0.08], # Echo Lock: exposed closing reach
	[0.0220, 1.96, 0.75, 0.45, 5.60, 0.54, 0.13], # Lost Mooring: crossed crests
	[0.0237, 1.83, 2.32, 0.33, 1.85, 0.59, 0.09], # Salt Circuit: staggered sets
	[0.0212, 2.00, 6.01, 0.24, 5.10, 0.52, 0.10], # Ion Basin: open rolling basin
	[0.0218, 2.06, 3.03, 0.36, 2.12, 0.73, 0.12], # Black Cape: stormward point
	[0.0250, 2.10, 4.43, 0.30, 4.50, 0.39, 0.11], # Fume Bank: compressed midcourse
	[0.0230, 2.07, 2.62, 0.40, 3.36, 0.57, 0.08], # Null Channel: two opposed trains
	[0.0238, 2.18, 5.40, 0.37, 0.35, 0.68, 0.11]  # Last Signal: exposed open-water finish
]
const STEP := 3
const RANGE := 1120
var route := 0
var finish := 0.0
var theme := 0
var time := 0.0
var _start := 0
var _height := PackedFloat32Array()
var _motion := PackedFloat32Array()

func _init(which: int) -> void:
	route = which
	finish = LENGTHS[which]
	theme = THEMES[which]
	_height.resize(RANGE / STEP + 3)
	_motion.resize(_height.size())

# Different wave groups leave recovery intervals between the two bars.
func energy(x: float) -> float:
	var u := x / finish
	if route >= 5:
		return _open_water_energy(x,u)
	var entry := smoothstep(180.0, 590.0, x)
	var fade := 1.0 - smoothstep(0.87, 1.02, u)
	var sets := 0.70 + 0.28 * sin(u * 21.0 + 2.3) + 0.14 * sin(u * 41.0)
	sets += 0.65 * smoothstep(0.63, 0.74, u) * (1.0 - smoothstep(0.76, 0.84, u))
	if route == 3:
		sets *= 0.80 + 0.18 * sin(u*29.0)
	elif route == 4:
		sets *= 0.83 + 0.18 * cos(u*27.0)
	return 0.075 + maxf(0.30,sets) * entry * fade

func _open_water_energy(x: float, u: float) -> float:
	var p: Array = OPEN_WATER[route-5]
	var centre: float = p[5]
	var width: float = p[6]
	var phase: float = p[4]
	var entry := smoothstep(180.0, 590.0, x)
	var fade := 1.0 - smoothstep(0.88, 1.015, u)
	# Two travelling set envelopes and a local bar. Compact natural recovery
	# gaps get preserved even at the upper end of the difficulty curve.
	var sets := 0.59 + 0.24 * sin(u * (18.0 + float(route%4)*2.1) + phase)
	sets += 0.12 * sin(u * 43.0 - phase * 0.85)
	var bar := 1.0 - smoothstep(width * 0.28, width, absf(u-centre))
	var lull := 1.0 - smoothstep(0.014, 0.072, absf(u-centre+width+0.08))
	sets = (sets + 0.29 * bar) * (1.0 - 0.29 * lull)
	return 0.075 + clampf(sets, 0.18, 1.13) * entry * fade

func sample(x: float, t: float) -> float:
	if route >= 5:
		var p: Array = OPEN_WATER[route-5]
		var phase: float = p[2]
		var cross_weight: float = p[3]
		var primary := x * float(p[0]) + t * float(p[1]) + phase
		var cross := x * 0.037 - t * (1.75 + 0.068 * float(route%5)) - 0.43 * phase
		var undertow := x * 0.0105 - t * 1.24 + 0.62 * phase
		return LEVEL - energy(x) * float(AMPLITUDE[route]) * (
			sin(primary) - 0.12 * cos(2.0 * primary) + cross_weight * sin(cross)
			+ 0.19 * cos(undertow) + 0.04 * sin(3.0 * cross))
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
