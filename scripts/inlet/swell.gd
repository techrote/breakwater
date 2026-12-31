extends RefCounted

# Local arcade sea. Down-positive world coordinates. The renderer and every
# contact query the same travelling crests. No native Water cell is modified.
const LEVEL := 236.0
const MOORING_ROUTE := 11
const REEF_GATE := 1390.0
const REEF_LEE := 1800.0
const RETURN_LEE := 2210.0
const RETURN_SET := 2590.0
const RETURN_CLEAR := 3220.0
const HEAVY_LEE_IN := 2480.0
const HEAVY_LEE_OUT := 3170.0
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
	"AMBER REEF / BRACE OR SLOW", "LASERS / ACID IN ALTERNATION",
	"FOUR TRACTOR FIELDS", "OPEN SEA / SHARK PATROLS", "ACID GULLS / SHORT SETS",
	"TRACTOR / LASER / ACID", "FINAL RUN / FIVE CONTACTS"
]
const LIMITS := [90, 90, 90, 95, 105, 80, 90, 95, 100, 100, 105, 95, 115, 120, 125, 125, 130, 135]
const PAR := [21.0, 26.0, 33.0, 33.0, 39.0, 22.0, 26.0, 27.0, 30.0, 29.0, 32.0, 28.0, 34.0, 36.0, 40.0, 40.0, 43.0, 47.0]
const AMPLITUDE := [14.5, 21.0, 26.0, 16.0, 19.0, 10.0, 13.0, 15.0, 15.0, 14.0, 16.5, 17.8, 15.8, 16.0, 20.5, 18.2, 17.0, 19.5]
# Expansion-only authored ocean rows, keyed by route - 5:
# primary spacing, travel rate, phase, cross sea weight, set phase.
const OPEN_WATER := [
	[0.0180, 1.36, 0.30, 0.19, 0.00], # Still Reach: low rolling swell
	[0.0245, 1.81, 1.25, 0.31, 1.30], # Rust Narrows: compact bars
	[0.0215, 1.79, 2.04, 0.41, 2.70], # Cinder Ferry: late crossing swell
	[0.0175, 1.47, 3.50, 0.26, 3.40], # Glass Sound: stretched crests
	[0.0240, 1.89, 4.70, 0.30, 0.85], # Gull Works: shallow short sets
	[0.0251, 2.05, 5.17, 0.32, 4.10], # Echo Lock: exposed closing reach
	[0.0220, 1.96, 0.75, 0.45, 5.60], # Lost Mooring: crossed crests
	[0.0237, 1.83, 2.32, 0.33, 1.85], # Salt Circuit: staggered sets
	[0.0212, 2.00, 6.01, 0.24, 5.10], # Ion Basin: open rolling basin
	[0.0218, 2.06, 3.03, 0.36, 2.12], # Black Cape: stormward point
	[0.0250, 2.10, 4.43, 0.30, 4.50], # Fume Bank: compressed midcourse
	[0.0230, 2.07, 2.62, 0.40, 3.36], # Null Channel: two opposed trains
	[0.0238, 2.18, 5.40, 0.37, 0.35]  # Last Signal: exposed open-water finish
]
# Eight authored sectors per route, linearly indexed by u; smooth entry/exit
# at each station keeps the arrival timing clean and the visible face continuous.
# Each row represents one route, not one preset shared by a difficulty band.
const SWELL_STATIONS := [
	[0.20,0.29,0.42,0.37,0.31,0.25,0.29,0.22,0.10], # Still Reach: one broad low roll
	[0.19,0.31,0.88,0.50,0.22,0.77,0.48,0.27,0.09], # Rust Narrows: two pinches
	[0.18,0.31,0.38,0.35,0.23,0.48,0.91,0.63,0.10], # Cinder Ferry: incoming late cross
	[0.20,0.51,0.68,0.56,0.31,0.59,0.74,0.61,0.15], # Glass Sound: long paired crests
	[0.18,0.74,0.49,0.76,0.51,0.74,0.46,0.23,0.14], # Gull Works: foamy fast triplet
	[0.16,0.31,0.68,0.36,0.67,0.45,0.27,1.00,0.19], # Echo Lock: rough exit after calm lock
	[0.19,0.30,0.49,0.85,1.00,0.80,0.54,0.31,0.11], # Lost Mooring: wide crossed field
	[0.17,0.85,0.29,0.93,0.31,0.96,0.34,0.90,0.15], # Salt Circuit: shoal–shelter cycles
	[0.15,0.31,0.36,1.05,0.28,1.02,0.30,0.38,0.15], # Ion Basin: twin compact surge walls
	[0.22,0.35,0.41,0.49,0.22,0.32,0.72,1.13,0.30], # Black Cape: long exposed final rounding
	[0.13,0.77,0.47,0.95,0.50,0.99,0.53,0.88,0.16], # Fume Bank: increasingly short chop trains
	[0.15,0.67,1.06,0.72,0.19,0.68,1.10,0.76,0.19], # Null Channel: split storm belts
	[0.17,0.66,0.36,0.85,0.36,1.01,0.69,1.12,0.25]  # Last Signal: escalating three-belt run
]
const SEA_STYLE := [
	"INNER SHELTER","CROSS SWELLS","HEAVY BAR","LOW ROLL","BASIN SETS","LOW SLOW ROLL",
	"TWIN BAR PINCH","LATE CROSS SEAS","LONG TWIN SETS","CHOP TRIPLET","EXIT BAR","CROSSED FIELD",
	"SHOALS AND SHELTER","TWIN SURGES","OUTER ROUNDING","SHORT CHOP TRAINS","SPLIT STORM BELTS","RISING OUTER SETS"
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
var _amplitude_scale := 1.0
var _lee_tow := false
var outer_return := false
var heavy_leeward := false

func _init(which: int, outer_bar := false, lee_tow := false, heavy_crew := false) -> void:
	_lee_tow = lee_tow
	outer_return = which==2 and outer_bar and not heavy_crew
	heavy_leeward = which==2 and outer_bar and heavy_crew
	route = which
	_amplitude_scale = 1.35 if outer_bar else 1.0
	finish = LENGTHS[which]
	theme = THEMES[which]
	_height.resize(RANGE / STEP + 3)
	_motion.resize(_height.size())

# Different wave groups leave recovery intervals between the two bars.
func energy(x: float) -> float:
	if _lee_tow:
		# Spawn and sheltered berth use the stock phase at low energy.
		# Only the cargo route adds this moving, continuous exposed group.
		return 0.12 + 1.60 * smoothstep(370.0, 455.0, x) * (1.0 - smoothstep(570.0, 675.0, x))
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
	var stations: Array = SWELL_STATIONS[route-5]
	var at := clampf(u, 0.0, 1.0) * 8.0
	var i := mini(floori(at), 7)
	var local := smoothstep(0.0, 1.0, at - i)
	var swell := lerpf(stations[i], stations[i+1], local)
	var entry := smoothstep(170.0, 515.0, x)
	var fade := 1.0 - smoothstep(0.93, 1.018, u)
	# Small group modulations are subordinate to the authored stretches.
	# Calm stations cannot become harder than crests by a mere phase change.
	if route==MOORING_ROUTE:
		var refuge := smoothstep(1735.0,1825.0,x)*(1.0-smoothstep(1980.0,2080.0,x))
		swell = lerpf(swell,0.15,refuge)
	var pulse := 0.90 + 0.10 * sin(u * (24.0 + float(route%4)*2.25) + float(OPEN_WATER[route-5][4]))
	return 0.075 + swell * pulse * entry * fade

func sample(x: float, t: float) -> float:
	var amplitude := float(AMPLITUDE[route]) * _amplitude_scale
	if route >= 5:
		var p: Array = OPEN_WATER[route-5]
		var phase: float = p[2]
		var cross_weight: float = p[3]
		var primary := x * float(p[0]) + t * float(p[1]) + phase
		var cross := x * 0.037 - t * (1.75 + 0.068 * float(route%5)) - 0.43 * phase
		var undertow := x * 0.0105 - t * 1.24 + 0.62 * phase
		var reef := 0.0
		if route==MOORING_ROUTE:
			# Fixed exposed shoal shapes travelling crests. Both the renderer
			# and physical water contacts sample exactly this elevation.
			var exposed := smoothstep(1390.0,1490.0,x)*(1.0-smoothstep(1670.0,1795.0,x))
			var phase_front := x*0.030+t*2.1
			reef = exposed*(19.0*sin(phase_front)-4.5*cos(phase_front*2.0))
		return LEVEL - reef - energy(x) * amplitude * (
			sin(primary) - 0.12 * cos(2.0 * primary) + cross_weight * sin(cross)
			+ 0.19 * cos(undertow) + 0.04 * sin(3.0 * cross))
	var a := x * (0.023 + route * 0.0012) + t * (1.3 + route * 0.34) + route
	var b := x * 0.039 + t * 2.52 + 0.43 * route
	var c := x * 0.012 - t * 1.4
	var wash := energy(x) * amplitude
	var return_crest := 0.0
	if heavy_leeward:
		# The optional loaded transfer crosses behind a return-side breakwater.
		# Smooth ends keep a real entry and re-entry wave, not a collision gate.
		var shelter := smoothstep(HEAVY_LEE_IN, HEAVY_LEE_IN+200.0, x)*(1.0-smoothstep(HEAVY_LEE_OUT-190.0, HEAVY_LEE_OUT, x))
		wash *= 1.0-0.50*shelter
	if outer_return:
		var lee := smoothstep(2010.0, RETURN_LEE, x) * (1.0-smoothstep(2410.0, RETURN_SET, x))
		var set := smoothstep(RETURN_SET, 2750.0, x) * (1.0-smoothstep(2990.0, RETURN_CLEAR, x))
		wash *= 1.0-0.68*lee
		var phase := x*0.031+t*2.2
		return_crest = set*(13.0*sin(phase)-3.0*cos(2.0*phase))
	return LEVEL - return_crest - wash * (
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
