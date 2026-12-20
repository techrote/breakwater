extends Node2D
const Type := preload("res://scripts/inlet/letters.gd")
const Sea := preload("res://scripts/inlet/swell.gd")
const Hull := preload("res://scripts/inlet/hull.gd")
const Helm := preload("res://scripts/inlet/helm.gd")
const INK := Color("0e2036")
const DECK := Color("173654")
const NAVY := Color("234865")
const PAPER := Color("fff2cd")
const ICE := Color("b3e2dc")
const RED := Color("ff6645")
const LEMON := Color("ffda58")
const CYAN := Color("46e8cc")
const FOAM := Color("fffbee")
var ui: Node
var font := Type.new()
var targets := {}

func _bar(x: int,y: int,w: int,h: int,c: Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func _text(x: int,y: int,text: String,c:=PAPER,k:=1,bold:=false) -> void:
	font.stamp(self,x,y,text,c,k,bold)

func click(p: Vector2) -> int:
	for area: Rect2 in targets:
		if area.has_point(p): return targets[area]
	return 0

func _button(x: int,y: int,width: int,label: String,key: int,tint: Color,lit:=false) -> void:
	var area := Rect2(x,y,width,19)
	targets[area] = key
	var over := area.has_point(get_local_mouse_position())
	_bar(x,y+2,width,18,INK)
	_bar(x,y,width,18,(FOAM if over else tint) if lit or over else DECK)
	_bar(x,y,width,1,tint)
	_text(x+(width-label.length()*6+1)/2,y+6,label,INK if lit or over else tint)

func _ribbon(x: int,y: int,w: int,h: int,c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(x+5,y),Vector2(x+w,y),Vector2(x+w-5,y+h),Vector2(x,y+h)]),c)

func _dock() -> void:
	_ribbon(23,19,129,16,RED)
	_text(34,24,"PIXELBOATS  /  01",INK)
	for o: Vector2i in [Vector2i(0,5),Vector2i(0,3),Vector2i(0,0)]:
		_text(19+o.x,41+o.y,"BREAKWATER",INK if o.y==5 else (RED if o.y else PAPER),5,true)
	_ribbon(23,92,234,18,INK)
	_text(34,98,"TWO TOURISTS. ONE REFUND POLICY.",FOAM)
	_bar(0,259,640,101,INK)
	_bar(0,259,640,2,CYAN)
	for i in 3:
		var start := 16 + 124*i
		_button(start,271,118,str(i+1)+"  "+Sea.NAMES[i],KEY_1+i,CYAN if i==0 else (LEMON if i==1 else RED),ui.route==i)
	_button(396,271,136,"TAB  "+Hull.NAMES[ui.boat],KEY_TAB,PAPER)
	_button(538,271,86,"H "+Helm.NAMES[ui.mode],KEY_H,ICE)
	_text(16,301,["EASY","WILD","BRUTAL"][ui.route],CYAN if ui.route==0 else LEMON)
	_text(68,301,"FINISH  /  KEEP BOTH ABOARD  /  BEAT %dS"%int(ui.run.PAR[ui.route]),PAPER)
	var record: float = ui.best()
	_text(397,301,"BEST WITH BOTH    "+("%.2fS"%record if record>0 else "--"),ICE)
	_button(16,321,155,"ENTER   CAST OFF  >",KEY_ENTER,LEMON,true)
	_button(182,321,118,"F   FLOOR IT",KEY_F,RED)
	_button(307,321,118,"G   PLAY SAFE",KEY_G,CYAN)
	_text(436,324,"F / G   WATCH A RUN",PAPER)
	_text(436,335,"W / A / D   TAKE OVER",ICE)
	_button(555,320,69,"M "+("MUTE" if not ui.muted else "SOUND"),KEY_M,ICE)

func _time(tick: int) -> String:
	return "%02d.%02d"%[tick/60,tick%60*100/60]

func _draw() -> void:
	if not is_instance_valid(ui) or not is_instance_valid(ui.run):return
	targets.clear()
	if ui.menu:
		_dock()
		return
	var r = ui.run
	var b = r.hull
	var crew: int = r.crew.aboard()
	var phase: String = Sea.NAMES[ui.route]
	_bar(0,0,640,30,INK)
	_text(11,6,phase,CYAN)
	_text(11,18,Hull.NAMES[ui.boat],ICE)
	_text(126,6,_time(r.tick),PAPER,2)
	_text(196,9,"/"+str(int(r.PAR[ui.route]))+"S",LEMON)
	_bar(239,14,215,3,NAVY)
	_bar(239,14,int(215*r.distance),3,CYAN)
	for i in 5:
		_bar(238+roundi(i*53.7),12,3,7,PAPER if r.distance*4>=i else NAVY)
	_ribbon(232+roundi(215*r.distance),9,12,12,LEMON)
	_text(471,6,"%03d"%roundi(absf(b.linear_velocity.x)),FOAM,2)
	_text(510,13,"U/S",ICE)
	_text(555,6,str(crew)+"/2",PAPER if crew==2 else RED,2)
	_text(597,12,"HELD",PAPER)
	if ui.pilot!="":
		_ribbon(9,36,141,15,INK)
		_text(18,40,("DEMO / FLAT OUT" if ui.pilot=="full" else "DEMO / BRACED"),LEMON)
	if r.toast_time>0.0:
		var w: int = r.toast.length()*12+28
		_ribbon(320-w/2,54,w,25,INK)
		_text(335-w/2,59,r.toast,LEMON,2)
	_bar(0,324,640,36,INK)
	_text(10,331,"W/S  POWER    A/D  BOW    SHIFT  HOLD ON    SPACE  CRUISE    C  CAM    P  PAUSE    R  RETRY    ESC  DOCK",ICE)
	_text(10,346,("BRACED" if r.braced else "LOOSE"),LEMON if r.braced else PAPER)
	_text(80,346,("CRUISE" if ui.assist else "MOTOR"),CYAN)
	_bar(125,347,68,5,NAVY)
	_bar(125,347,int(absf(b.pilot.throttle)*68),5,CYAN if b.grip>0.1 else RED)
	_text(209,346,"BOW %+03d"%roundi(wrapf(-rad_to_deg(b.rotation),-180,180)),PAPER)
	_text(285,346,"AIR %.2fS"%r.max_air,LEMON)
	_text(385,346,"HELM "+Helm.NAMES[ui.mode]+"  %03d%%"%roundi(b.helm.authority*100),ICE)
	_text(531,346,"M  "+("SOUND OFF" if ui.muted else "SOUND ON"),ICE)
	if not r.launched and not ui.frozen:
		_ribbon(173,66,296,26,INK)
		_text(186,75,"HOLD W TO GO   /   SPACE FOR CRUISE",PAPER)
	if r.done!="" and ui._finish_wait<=0.0:
		_card()
	elif ui.frozen:
		_bar(168,92,304,146,INK)
		_bar(168,92,304,2,CYAN)
		_text(186,109,"HOLDING WATER",LEMON,2,true)
		_text(186,142,"A LIFTS THE BOW. D PUSHES IT DOWN.")
		_text(186,159,"BRACE BEFORE LANDING TO KEEP YOUR FARES.")
		_text(186,176,"W OR S CANCELS CRUISE. TAB AT THE DOCK.")
		_button(186,200,124,"P  RESUME",KEY_P,CYAN,true)
		_button(324,200,124,"ESC  DOCK",KEY_ESCAPE,ICE)

func _card() -> void:
	var r = ui.run
	var home: bool = r.done=="HOME"
	var n: int = r.crew.aboard()
	var phrase: String = ["GHOST CHARTER","HALF BOARD","PAID IN FULL"][n] if home else ("FREE SUBMARINE" if r.done=="CAPSIZED" else "TOW TRUCK")
	_bar(141,61,362,158,INK)
	_bar(137,57,362,158,PAPER)
	_bar(137,57,362,3,CYAN if home else RED)
	_text(156,71,("FINISH" if home else r.done)+"  /  "+Sea.NAMES[ui.route]+"  /  "+_time(r.tick)+"S",DECK)
	_text(156,90,phrase,INK,3,true)
	_text(156,122,"PASSENGERS HELD  %d/2     MAX AIR  %.2fS"%[n,r.max_air],DECK)
	for i in 3:
		var passed: bool = home and (i==0 or (i==1 and n==2) or (i==2 and r.tick<=r.PAR[ui.route]*60))
		_bar(156+108*i,142,100,18,INK if passed else Color("d0c4a7"))
		_text(165+108*i,148,("* " if passed else "- ")+["FINISH","BOTH HELD","TIME"][i],LEMON if passed else DECK)
	_button(155,178,147,"ENTER   DRIVE IT",KEY_ENTER,LEMON,true)
	_button(315,178,163,"TAB   BACK TO DOCK",KEY_TAB,ICE,true)
