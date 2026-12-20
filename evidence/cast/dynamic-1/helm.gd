extends RefCounted

# Side-view steering is a gameplay concession. The neutral changes the
# available pilot moment only. It never attracts the hull to a target pose.
const NAMES := ["OPEN","LEVEL","WET LINE","BLEND"]
var mode := 3
var datum := 0.0
var line := 0.0
var confidence := 0.0
var authority := 1.0
var _filtered := 0.0
var _count := 0
var _lo := INF
var _hi := -INF
var _sum := Vector4.ZERO
var _xy := 0.0

func reset_contacts() -> void:
	_count = 0
	_lo = INF
	_hi = -INF
	_sum = Vector4.ZERO
	_xy = 0.0

func point(x: float, y: float, wet: float) -> void:
	if wet < 0.10: return
	_count += 1
	_sum += Vector4(1.0,x,y,x*x)*wet
	_xy += x*y*wet
	_lo = minf(x,_lo)
	_hi = maxf(x,_hi)

func input(command: float, angle: float, beam: float, dt: float) -> float:
	var den := _sum.x*_sum.w - _sum.y*_sum.y
	line = 0.0
	confidence = 0.0
	if _count>=3 and den>1.0:
		line = clampf(atan((_sum.x*_xy-_sum.y*_sum.z)/den),-0.68,0.68)
		confidence = smoothstep(18.0,72.0,(_hi-_lo)/beam)*smoothstep(2.0,6.0,_sum.x)
	# Keep a short memory of the departure slope, then revert toward
	# the horizon. One tip or a vertical hull cannot define the sea plane.
	var target := 0.65 * line * confidence
	_filtered = lerpf(_filtered,target,1.0-exp(-dt*lerpf(3.8,11.0,confidence)))
	datum = line if mode==2 else (_filtered if mode==3 else 0.0)
	var error := angle_difference(datum,angle)
	var steep := smoothstep(deg_to_rad(15),deg_to_rad(82),absf(error))
	var helping := error*command < 0
	authority = 1.0 if mode==0 else lerpf(1.0,0.60 if helping else 0.09,steep)
	return command * authority
