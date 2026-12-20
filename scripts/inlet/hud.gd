extends Node2D
const Type := preload("res://scripts/inlet/letters.gd")
const Hazard := preload("res://scripts/inlet/hazards.gd")
const Sea := preload("res://scripts/inlet/swell.gd")
const Hull := preload("res://scripts/inlet/hull.gd")
const Helm := preload("res://scripts/inlet/helm.gd")
const INK := Color("101719")
const DECK := Color("222d30")
const NAVY := Color("425258")
const PAPER := Color("e3e7db")
const ICE := Color("acbbba")
const RED := Color("ed8b70")
const LEMON := Color("e3be70")
const CYAN := Color("a6d4bb")
const FOAM := Color("edf0e7")
const ACCENTS := [CYAN,LEMON,RED,Color("bfd08b"),Color("bbc2ea")]
var ui: Node
var font := Type.new()
var targets := {}
var ui_font: Font = ThemeDB.fallback_font
const DOCK_DEMO_LABELS := ["F/G  DEMO RUN","WASD TAKE OVER"]
const DOCK_DEMO_X := 436
const DOCK_MUTE_X := 555
const SCORE_SIZE := Vector2i(306,108)

func _bar(x: int,y: int,w: int,h: int,c: Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func _text(x: int,y: int,text: String,c:=PAPER,k:=1,bold:=false) -> void:
	# Single-pixel bitmap strokes can vanish when a small window downsamples.
	# The vector fallback stays inside the same logical text budget.
	if k==1 and (get_window().size.x < 640 or get_window().size.y < 360):
		var actual_width := ui_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
		draw_set_transform(Vector2(x,y),0.0,Vector2(minf(1.0,text.length()*6.0/maxf(1.0,actual_width)),1.0))
		draw_string(ui_font,Vector2(0,8),text,HORIZONTAL_ALIGNMENT_LEFT,-1,10,c)
		draw_set_transform(Vector2.ZERO)
	else:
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
	_bar(x,y,width,18,tint if over else DECK)
	_bar(x,y,width,1,tint if lit or over else NAVY)
	_bar(x,y+1,2,16,tint if lit else NAVY)
	_bar(x+width-4,y+14,3,1,INK if over else tint)
	_text(x+(width-label.length()*6+1)/2,y+6,label,INK if over else (FOAM if lit else tint))

func _ribbon(x: int,y: int,w: int,h: int,c: Color) -> void:
	_bar(x,y,w,h,c)
	_bar(x,y,5,1,LEMON)
	_bar(x+w-6,y+h-1,6,1,NAVY)

# Only the frame is weathered; telemetry sits on an opaque clean field.
func _panel(x: int,y: int,w: int,h: int,tint: Color) -> void:
	_bar(x+2,y+2,w,h,Color("0b1012"))
	_bar(x,y,w,h,INK)
	_bar(x,y,w,1,NAVY)
	_bar(x,y+h-1,w,1,NAVY)
	for offset in [0,w-1]:
		_bar(x+offset,y,1,h,NAVY)
		_bar(x+offset,y,1,5,tint)
		_bar(x+offset,y+h-5,1,5,tint)
	_bar(x,y,11,1,tint)
	_bar(x+w-11,y+h-1,11,1,tint)
	for i in 7:
		_bar(x+w-9-3*i,y+4,1+int(i%3==0),1,NAVY)

const PER_SECTOR := 6

func _course_tint(course: int) -> Color:
	return ACCENTS[Sea.THEMES[course]]

func _short_title(title: String, limit: int) -> String:
	return title if title.length()<=limit else title.left(limit-1).strip_edges()+"."

func _dock() -> void:
	var sector: int = ui.sector()
	var tint := _course_tint(ui.route)
	var course_total: int = Sea.NAMES.size()
	var sector_total := ceili(float(course_total)/PER_SECTOR)
	_panel(16,18,291,76,tint)
	_text(28,28,"FLOOD CONTROL / TRANSIT TERMINAL",ICE)
	_text(26,41,"BREAKWATER",PAPER,4)
	_text(28,79,"%02d / "%(ui.route+1)+_short_title(Sea.NAMES[ui.route],39),tint)
	_bar(0,217,640,143,INK)
	_bar(0,217,640,2,NAVY)
	_bar(16,217,116,2,tint)
	_button(16,220,76,"Q  PREV",KEY_Q,ICE)
	_button(99,220,76,"E  NEXT",KEY_E,ICE)
	_text(186,226,"SECTOR %d/%d  /  KEYS 1-6"%[sector+1,sector_total],tint)
	_text(375,226,"CLEARED %02d/%02d"%[ui.cleared_count(),course_total],PAPER)
	_button(516,220,108,"I  FIELD GUIDE",KEY_I,LEMON)
	_bar(16,242,608,1,NAVY)
	for j in range(PER_SECTOR):
		var course: int = sector*PER_SECTOR+j
		if course>=course_total: break
		var x := 16+102*j
		var accent := _course_tint(course)
		var label := "%02d "%(course+1)+_short_title(Sea.NAMES[course],12)
		_button(x,249,98,label,KEY_1+j,accent,ui.route==course)
		for medal in 3:
			_bar(x+7+medal*6,268,4,2,accent if medal<ui.clearance(course) else NAVY)
	_button(16,274,145,"TAB  "+Hull.NAMES[ui.boat],KEY_TAB,PAPER)
	_button(169,274,103,"H  "+Helm.NAMES[ui.mode],KEY_H,ICE)
	var record: float = ui.best()
	_text(302,280,"CREW RECORD  "+("%.2fS"%record if record>0 else "--"),ICE)
	_text(494,280,"V  FX "+("ON" if ui.water_effects else "OFF"),ICE)
	_text(16,303,"PAR %dS / LIMIT %dS / BOTH HELD"%[int(ui.run.PAR[ui.route]),Sea.LIMITS[ui.route]],PAPER)
	_text(302,303,_short_title(Sea.BRIEFS[ui.route],52),tint)
	_button(16,321,155,"ENTER  DEPART",KEY_ENTER,LEMON,true)
	_button(182,321,118,"F  DEMO FAST",KEY_F,RED)
	_button(307,321,118,"G  DEMO BRACE",KEY_G,CYAN)
	_text(DOCK_DEMO_X,324,DOCK_DEMO_LABELS[0],PAPER)
	_text(DOCK_DEMO_X,335,DOCK_DEMO_LABELS[1],ICE)
	_button(DOCK_MUTE_X,320,69,"M "+("MUTE" if not ui.muted else "SOUND"),KEY_M,ICE)

func _field_guide() -> void:
	targets.clear()
	_bar(0,0,640,360,Color("080d10b8"))
	_panel(49,25,542,312,LEMON)
	_text(70,44,"TRANSIT FIELD GUIDE",PAPER,2)
	_bar(70,68,500,1,NAVY)
	_text(70,80,"DOCK / ROUTE BOARD",LEMON)
	_text(70,94,"Q/E SWITCH SECTOR. 1-6 SELECT A COURSE. TAB CYCLES HULL.")
	_text(70,108,"H SELECTS HELM. ENTER DEPARTS. F/G RUN DEMONSTRATIONS.")
	_text(70,122,"DEMO TAKEOVERS NEVER COUNT TOWARD RECORDS OR CLEARANCES.",ICE)
	_text(70,145,"UNDER WAY / SHARED CONTROLS",LEMON)
	_text(70,159,"W/S POWER. A/D PITCH. SHIFT BRACES CREW. SPACE SETS CRUISE.")
	_text(70,173,"P PAUSES. R RETRIES. ESC DOCKS. C CAMERA. V FX. M SOUND.",ICE)
	_text(70,196,"HAZARDS / READ THE WATER",LEMON)
	_text(70,210,"BUOYS AND WARNINGS MARK THREATS. EASE OFF OR BRACE EARLY.")
	_text(70,224,"WAIT FOR A CLEAR WINDOW OR SHOOT THE GLOWING EMITTER.",ICE)
	_text(70,235,"X AIM ASSIST / MOUSE CLICK FIRES TOWARD THE CURSOR.",ICE)
	_text(70,247,"SCORING / THREE MEDALS",LEMON)
	_text(70,261,"FINISH / BOTH CREW HELD / BEAT PAR. PAUSED TIME NEVER COUNTS.")
	_text(70,275,"SECTOR PIPS SHOW YOUR BEST MEDAL COUNT ON EACH COURSE.",ICE)
	_button(70,300,174,"I / F1  CLOSE GUIDE",KEY_I,LEMON,true)


func _time(tick: int) -> String:
	return "%02d.%02d"%[tick/60,tick%60*100/60]

func _draw() -> void:
	if not is_instance_valid(ui) or not is_instance_valid(ui.run):return
	targets.clear()
	if ui.menu:
		_dock()
		if ui.show_help: _field_guide()
		return
	var r = ui.run
	var b = r.hull
	var crew: int = r.crew.aboard()
	var phase: String = Sea.NAMES[ui.route]
	_bar(0,0,640,30,INK)
	_bar(0,29,640,1,NAVY)
	_bar(0,29,104,1,_course_tint(ui.route))
	_text(11,6,"%02d "%(ui.route+1)+_short_title(phase,15),_course_tint(ui.route))
	_text(11,18,Hull.NAMES[ui.boat],ICE)
	_text(126,6,_time(r.tick),PAPER,2)
	_text(191,9,"PAR "+str(int(r.PAR[ui.route]))+"S",LEMON)
	_bar(239,14,215,3,NAVY)
	_bar(239,14,int(215*r.distance),3,CYAN)
	for i in 5:
		_bar(238+roundi(i*53.7),12,3,7,PAPER if r.distance*4>=i else NAVY)
	_bar(237+roundi(215*r.distance),8,3,13,LEMON)
	_bar(234+roundi(215*r.distance),8,9,1,LEMON)
	_text(471,6,"%03d"%roundi(absf(b.linear_velocity.x)),FOAM,2)
	_text(510,13,"U/S",ICE)
	_text(555,6,str(crew)+"/2",PAPER if crew==2 else RED,2)
	_text(597,12,"HELD",PAPER)
	var show_results: bool = r.done!="" and ui._finish_wait<=0.0
	if ui.demo_run and not show_results:
		_ribbon(9,36,174,15,INK)
		var badge := "DEMO / NO RECORD"
		if ui.pilot=="full": badge = "DEMO / HIGH POWER"
		elif ui.pilot=="care": badge = "DEMO / BRACED"
		_text(18,40,badge,LEMON)
	var notice: String = r.toast if r.toast_time>0.0 else ""
	var warning: bool = r.hazards != null and r.hazards.active >= 0 and r.hazards.clock < Hazard.WARN
	if warning:
		notice = Hazard.TITLE[r.hazards.active]+" / EASE OR BRACE"
	if not notice.is_empty() and not show_results:
		var w: int = notice.length()*12+28
		_panel(320-w/2,54,w,25,_course_tint(ui.route))
		_text(335-w/2,59,notice,LEMON,2)
	_bar(0,324,640,36,INK)
	_bar(0,324,640,1,NAVY)
	_text(10,331,"W/S POWER   A/D BOW   SHIFT BRACE   SPACE CRUISE   X FIRE   C CAM   P PAUSE   R RETRY   ESC DOCK",ICE)
	_text(10,346,("BRACED" if r.braced else "LOOSE"),LEMON if r.braced else PAPER)
	_text(80,346,("CRUISE" if ui.assist else "MOTOR"),CYAN)
	_bar(125,347,68,5,NAVY)
	_bar(125,347,int(absf(b.pilot.throttle)*68),5,CYAN if b.grip>0.1 else RED)
	_text(209,346,"BOW %+03d"%roundi(wrapf(-rad_to_deg(b.rotation),-180,180)),PAPER)
	_text(285,346,"AIR %.2fS"%r.max_air,LEMON)
	_text(385,346,"HELM "+Helm.NAMES[ui.mode]+"  %03d%%"%roundi(b.helm.authority*100),ICE)
	_text(493,346,"V FX "+("ON" if ui.water_effects else "OFF"),CYAN if ui.water_effects else ICE)
	_text(554,346,"M "+("SOUND OFF" if ui.muted else "SOUND ON"),ICE)
	if not r.launched and not ui.frozen:
		_panel(173,66,296,26,_course_tint(ui.route))
		_text(186,75,"W APPLY POWER   /   SPACE SET CRUISE",PAPER)
	if show_results:
		_card()
	elif ui.frozen:
		_panel(168,92,304,146,LEMON)
		_text(186,109,"TRANSIT PAUSED",PAPER,2)
		_text(186,142,"A RAISES BOW / D LOWERS BOW")
		_text(186,159,"BRACE BEFORE IMPACT TO HOLD CREW")
		_text(186,176,"W OR S DISENGAGES CRUISE")
		_button(186,200,124,"P  RESUME",KEY_P,CYAN,true)
		_button(324,200,124,"ESC  DOCK",KEY_ESCAPE,ICE)

# Keep the result above the normal waterline and put it away from the hull.
func _score_rect(hull_x: float) -> Rect2i:
	return Rect2i(Vector2i(322 if hull_x<320.0 else 12,39),SCORE_SIZE)

func _card() -> void:
	var r = ui.run
	var home: bool = r.done=="HOME"
	var n: int = r.crew.aboard()
	var phrase: String = ["CREW LOST","PARTIAL RECOVERY","TRANSFER COMPLETE"][n] if home else ("HULL INVERSION" if r.done=="CAPSIZED" else "TOW DISPATCHED")
	if home and ui.cleared_count()==Sea.NAMES.size(): phrase = "NETWORK CLEARED"
	var hull_screen: Vector2 = r.hull.get_global_transform_with_canvas().origin
	var rect := _score_rect(hull_screen.x)
	var x := rect.position.x
	var y := rect.position.y
	_panel(x,y,rect.size.x,rect.size.y,CYAN if home else RED)
	_text(x+10,y+9,("FINISH" if home else r.done)+" / "+Sea.NAMES[ui.route]+" / "+_time(r.tick)+"S ACTIVE",ICE)
	_text(x+10,y+22,phrase,PAPER,2)
	_text(x+10,y+41,"HELD %d/2   AIR %.2fS"%[n,r.max_air]+("   DEMO / NO RECORD" if ui.demo_run else ""),ICE)
	for i in 3:
		var passed: bool = home and (i==0 or (i==1 and n==2) or (i==2 and r.tick<=r.PAR[ui.route]*60))
		_bar(x+10+99*i,y+55,94,15,DECK if passed else Color("192123"))
		_text(x+17+99*i,y+59,("* " if passed else "- ")+["FINISH","BOTH HELD","TIME"][i],CYAN if passed else ICE)
	_button(x+10,y+79,92,("ENTER DRIVE" if ui.demo_run else "ENTER RETRY"),KEY_ENTER,LEMON,true)
	_button(x+107,y+79,92,"TAB DOCK",KEY_TAB,ICE,true)
	if home:
		_button(x+204,y+79,92,("N TOUR DONE" if ui.cleared_count()==Sea.NAMES.size() else "N NEXT"),KEY_N,CYAN,true)
	else:
		_text(x+212,y+85,"RECHECK LINE",ICE)
