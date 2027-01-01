extends Node2D

func cargo_result_hint(outcome: String) -> String:
	match outcome:
		"CARGO DELIVERED": return "CRATE HELD IN THE BERTH"
		"CRATE NOT RECOVERED": return "MATCH CRATE SPEED TO SECURE THE TOW"
		"BERTH MISSED": return "RELEASE THE CRATE BEFORE THE FAR POST"
		"CARGO LOST": return "RELEASE SLOW AND LEVEL BETWEEN POSTS"
		"TOW LINE PARTED": return "EASE OFF BEFORE THE AMBER FLAGS"
		"SPARE LINE PARTED": return "SPARE GONE / KEEP THE CRATE LOW"
		_: return ""
const Type := preload("res://scripts/inlet/letters.gd")
const Hazard := preload("res://scripts/inlet/hazards.gd")
const Intercept := preload("res://scripts/inlet/intercept_job.gd")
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
const TRACK_START := 138.0 # Same launch origin used by crossing.gd.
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
		var actual_width := ui_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
		draw_set_transform(Vector2(x,y),0.0,Vector2(minf(1.0,text.length()*6.0/maxf(1.0,actual_width)),1.0))
		draw_string(ui_font,Vector2(0,9),text,HORIZONTAL_ALIGNMENT_LEFT,-1,11,c)
		draw_set_transform(Vector2.ZERO)
	else:
		font.stamp(self,x,y,text,c,k,bold)

func click(p: Vector2) -> int:
	for area: Rect2 in targets:
		if area.has_point(p): return targets[area]
	return 0

func _button(x: int,y: int,width: int,label: String,key: int,tint: Color,lit:=false) -> void:
	if ui.pad_prompt:
		if key==KEY_ENTER: label = label.replace("ENTER",ui.face_caption(JOY_BUTTON_A))
		elif key==KEY_TAB: label = label.replace("TAB",ui.face_caption(JOY_BUTTON_X if ui.menu else JOY_BUTTON_B))
		elif key==KEY_P: label = label.replace("P  ","START ")
		elif key==KEY_I: label = label.replace("I  ",ui.face_caption(JOY_BUTTON_Y)+"  ")
	if not ui.menu and key in [KEY_TAB,KEY_ESCAPE] and ui.stunt_dispatched():
		label = label.replace("DOCK","BOARD")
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

func _route_ticks(route: int,x: int,y: int,w: int,scale: int) -> void:
	var lane: Array = Hazard.SCHEDULE[route]
	for mark: Array in lane:
		var progress := clampf((float(mark[0])-TRACK_START)/(Sea.LENGTHS[route]-TRACK_START),0.0,1.0)
		var dx := x+roundi(progress*w)
		var id: int = mark[1]
		var color: Color = Hazard.TINT[id]
		_bar(dx,y-(id+2)*scale,scale*2,(id+2)*scale,color)
		_bar(dx+scale*2,y-scale,scale,scale,color)

func _course_card(tint: Color) -> void:
	var route: int = ui.route
	var medals: int = ui.clearance(route)
	var lane: Array = Hazard.SCHEDULE[route]
	_panel(321,18,303,104,tint)
	_text(333,28,"ROUTE %02d / DEPARTURE BRIEF"%(route+1),ICE)
	_text(333,43,Sea.NAMES[route],PAPER,2)
	_text(333,62,"SEA / "+Sea.SEA_STYLE[route],tint)
	_bar(334,77,276,2,NAVY)
	_bar(334,75,1,5,PAPER)
	_bar(609,75,1,5,PAPER)
	_route_ticks(route,335,78,273,2)
	var threats: Array[String] = []
	for mark: Array in lane:
		var contact: String = Hazard.TITLE[mark[1]]
		if not threats.has(contact): threats.append(contact)
	var brief := "NO HOSTILE CONTACTS" if lane.is_empty() else " / ".join(threats)
	if route==0: brief = "BELL JUMP / JET ON AMBER / LAND BRACED"
	if route==4: brief = "BRACE THROUGH OR AIM AT THE CARRIER"
	if route==Hazard.FUME_BANK: brief = "BOW SWAT / GET BOTH CREW HOME"
	if route==Hazard.NULL_CHANNEL: brief = "ONE LOCK MAX / BOTH CREW HOME"
	if route==Hazard.CINDER_FERRY: brief = "CLEAN PASS / DODGE THE DROP"
	if route==Sea.MOORING_ROUTE: brief = "AMBER REEF / EASE OFF AND BRACE"
	_text(333,86,brief,ICE)
	_text(333,103,"PAR %dS   LIMIT %dS"%[int(Sea.PAR[route]),Sea.LIMITS[route]],PAPER)
	_text(508,103,"BEST MEDALS %d/3"%medals,tint)

func _dock() -> void:
	var sector: int = ui.sector()
	var tint := _course_tint(ui.route)
	var course_total: int = Sea.NAMES.size()
	var sector_total := ceili(float(course_total)/PER_SECTOR)
	_panel(16,18,291,76,tint)
	_text(28,28,"FLOOD CONTROL / TRANSIT TERMINAL",ICE)
	_text(26,41,"BREAKWATER",PAPER,4)
	_text(28,79,"COASTAL RESPONSE / CREW TRANSFER",tint)
	_course_card(tint)
	if ui.route==Hazard.CINDER_FERRY:
		_button(321,150,303,("LT" if ui.pad_prompt else "X")+" CINDER SAMPLE / UNRANKED",KEY_X,CYAN)
		_text(332,173,"KEEP DROP OFF HULL / TAKE SAMPLE HOME",ICE)
	if ui.route==Hazard.FUME_BANK:
		_button(321,150,303,("LT" if ui.pad_prompt else "X")+" FUME NET RELAY / UNRANKED",KEY_X,CYAN)
		_text(332,173,"TWO HOT FLOATS / KEEP HULL CLEAR",ICE)
		_text(332,186,"BOW OR STERN NET / BOTH HOME",ICE)
	if ui.route==ui.STILL_MOOR_ROUTE:
		_button(321,150,303,("LT" if ui.pad_prompt else "X")+" STILL MOORING / UNRANKED",KEY_X,CYAN)
		_text(332,173,"STEADY AT BUOYS / EASE BOTH HOME",ICE)
		_button(321,186,303,"V CREW SLING / UNRANKED",KEY_V,LEMON)
		_text(332,209,"EASE IN BRACED / SLING RIDER HOME",ICE)
	if ui.route==ui.CAPE_RESERVE_ROUTE:
		_button(321,150,303,("LT" if ui.pad_prompt else "Z")+" CAPE RESERVE / ONE BURN / UNRANKED",KEY_Z,CYAN)
		_text(332,173,"AIR BEACON OR SURFACE FLOAT",ICE)
		_text(332,187,"CREW OVERBOARD? EASE BACK / BRACE",ICE)
	_button(16,102,182,"HEROIC / FIELD GUIDE" if ui.pad_prompt else "F5 HEROIC ENDANGERMENT",KEY_F5,LEMON)
	_button(204,102,104,"START SLUICE" if ui.pad_prompt else "F9 BLACK SLUICE",KEY_F9,CYAN)
	_button(321,102,142,"STUNT DISPATCH" if ui.pad_prompt else "F7 STUNT DISPATCH",KEY_F7,LEMON)
	var brace_mode := "TOGGLE" if ui.toggle_brace else "HOLD"
	_button(16,126,130,("L3" if ui.pad_prompt else "F11")+" BRACE "+brace_mode,KEY_F11,LEMON,ui.toggle_brace)
	_button(153,126,155,("R3" if ui.pad_prompt else "F10")+" "+("SWAPPED" if ui.pad_swap_shoulders else "STD SHOULDERS"),KEY_F10,ICE,ui.pad_swap_shoulders)
	_button(321,126,132,"STRIKE FX: "+("ON" if ui.show_outboard_gibs else "OFF"),KEY_SEMICOLON,ICE,ui.show_outboard_gibs)
	_text(464,132,"COSMETIC / OPTIONAL",ICE)
	_bar(0,217,640,143,INK)
	_bar(0,217,640,2,NAVY)
	_bar(16,217,116,2,tint)
	_button(16,220,76,"Q  PREV",KEY_Q,ICE)
	_button(99,220,76,"E  NEXT",KEY_E,ICE)
	_text(186,226,"SECTOR %d/%d  /  KEYS 1-6"%[sector+1,sector_total],tint)
	_text(375,226,"CLEARED %02d/%02d"%[ui.cleared_count(),course_total],PAPER)
	_button(516,220,108,(ui.face_caption(JOY_BUTTON_Y)+" GUIDE") if ui.pad_prompt else "I  FIELD GUIDE",KEY_I,LEMON)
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
	_text(387,280,"CREW RECORD  "+("%.2fS"%record if record>0 else "--"),ICE)
	_text(494,280,"F2  FX "+("ON" if ui.water_effects else "OFF"),ICE)
	_button(16,296,42,("L1" if ui.pad_prompt else "<"),KEY_BRACKETLEFT,ICE)
	_text(65,302,"LEG %d/4"%(ui.practice_slot+1),ICE)
	_button(123,296,42,("R1" if ui.pad_prompt else ">"),KEY_BRACKETRIGHT,ICE)
	_button(174,296,116,("UP  PRACTICE" if ui.pad_prompt else "B  PRACTICE"),KEY_B,LEMON)
	if ui.route==Hazard.FUME_BANK:
		_button(296,296,76,("VIEW WING" if ui.pad_prompt else "F8 WING"),KEY_F8,CYAN)
	else:
		_button(296,296,76,("VIEW FOWL" if ui.pad_prompt else "F4 FOWL"),KEY_F4,CYAN)
	_button(293,274,82,"F12 LEE TOW",KEY_F12,CYAN)
	_button(377,296,93,"DOWN CARGO" if ui.pad_prompt else "F3 CARGO",KEY_F3,LEMON)
	_button(477,296,72,"Y BAR 2",KEY_Y,LEMON)
	_button(552,296,73,"T BAR 4",KEY_T,CYAN)
	_button(16,321,155,"ENTER  DEPART",KEY_ENTER,LEMON,true)
	_button(182,321,118,"F  DEMO FAST",KEY_F,RED)
	_button(307,321,118,"G  DEMO BRACE",KEY_G,CYAN)
	_text(DOCK_DEMO_X,322,DOCK_DEMO_LABELS[0],PAPER)
	_text(DOCK_DEMO_X,331,DOCK_DEMO_LABELS[1],ICE)
	_button(DOCK_MUTE_X,320,69,"M "+("MUTE" if not ui.muted else "SOUND"),KEY_M,ICE)

	_text(16,348,"SANDBOX / UNRANKED" if ui.sandbox_enabled() else "SANDBOX / OFF",LEMON if ui.sandbox_enabled() else ICE)
	_button(140,340,84,"K TORQUE",KEY_K,LEMON,ui.sandbox_torque)
	_button(229,340,94,"J RECHARGE",KEY_J,LEMON,ui.sandbox_recharge)
	_button(328,340,72,"L BURN",KEY_L,LEMON,ui.sandbox_duration)
	_button(405,340,72,"U DIVE",KEY_U,LEMON,ui.sandbox_dive)
	_button(482,340,68,"0 STOCK",KEY_0,ICE)
	_button(555,340,74,(ui.face_caption(JOY_BUTTON_B)+" SURVEY") if ui.pad_prompt else "O SURVEY",KEY_O,CYAN)

func fowl_controls() -> String:
	if not ui.pad_prompt: return "W POWER  /  A NOSE UP  /  SHIFT JET  /  SPACE BRACE"
	var jet := "LB" if ui.pad_swap_shoulders else "RB"
	var brace := "RB" if ui.pad_swap_shoulders else "LB"
	return "RT POWER  /  STICK LEFT TRIM  /  %s JET  /  %s BRACE"%[jet,brace]

func sluice_controls() -> String:
	if ui.pad_prompt:
		return "RT/LT POWER  STICK TRIM  L3 PREC  %s BRACE  %s LOCK"%[("RB" if ui.pad_swap_shoulders else "LB"),ui.face_caption(JOY_BUTTON_X)]
	return "W/S POWER  A/D TRIM  CTRL PREC  SPACE BRACE  E LOCK"

func heroic_recovery_line(progress: Vector2) -> String:
	if progress.x<=0.0: return "BOW SWAT / LAND BRACED"
	if progress.x<1.0: return "HOLD BRACE / KEEP THE STERN DOWN"
	return "BRACED / KEEP MOVING TO BANK"

func heroic_approach_line(x: float, jet_ready: bool) -> String:
	var jet := ("LB" if ui.pad_swap_shoulders else "RB") if ui.pad_prompt else "SHIFT"
	var line := ("RT + %s BRACE / WHITE BUOY"%("RB" if ui.pad_swap_shoulders else "LB")) if ui.pad_prompt else "W + SPACE / APPROACH WHITE BUOY"
	if x >= Intercept.TRIM_X: line = ("STICK LEFT / %s AT AMBER"%jet) if ui.pad_prompt else "HOLD A / SHIFT AT AMBER"
	if x >= Intercept.LEAD_X and x < Intercept.LEAD_X+14.0 and jet_ready: line = ("TAP %s / STICK LEFT"%jet) if ui.pad_prompt else "TAP SHIFT / HOLD A"
	if x >= Intercept.RELEASE_X: line = "CENTER STICK / KEEP DRIVING" if ui.pad_prompt else "RELEASE A / KEEP DRIVING"
	return line

func heroic_reserve_line(x: float, ready: bool) -> String:
	if not ui.heroic_reserve_ready() or x>=ui.HEROIC_RESERVE_END: return "KEEP BOTH CREW / DRIVE HOME"
	var jet := ("LB" if ui.pad_swap_shoulders else "RB") if ui.pad_prompt else "SHIFT"
	var trim: float = ui.HEROIC_DUAL_TRIM if ui.heroic_dual_run else ui.HEROIC_RESERVE_TRIM
	var burn: float = ui.HEROIC_DUAL_JET if ui.heroic_dual_run else ui.HEROIC_RESERVE_JET
	var release: float = ui.HEROIC_DUAL_RELEASE if ui.heroic_dual_run else ui.HEROIC_RESERVE_RELEASE
	if x<trim: return "SECOND GULL / WHITE DIAMONDS" if ui.heroic_dual_run else "RESERVE AHEAD / WHITE DIAMONDS"
	if x<burn: return "TRIM UP / JET AT AMBER"
	if x<burn+22.0: return "TAP "+jet+" / TRIM UP" if ready else "JET RECOVERING / BRACE"
	if x<release: return "TRIM UP / BRACE FOR CONTACT"
	return "CENTER TRIM / LAND BRACED"

func cargo_controls() -> String:
	return "RT/LT POWER / L3 PRECISION / %s SECURE OR UNLOAD"%ui.face_caption(JOY_BUTTON_X) if ui.pad_prompt else "W/S POWER / CTRL PRECISION / E SECURE OR UNLOAD"

func _field_guide() -> void:
	targets.clear()
	_bar(0,0,640,360,Color("080d10b8"))
	_panel(49,25,542,328,LEMON)
	_text(70,44,"TRANSIT FIELD GUIDE",PAPER,2)
	_bar(70,68,500,1,NAVY)
	_text(70,80,"DOCK / ROUTE BOARD",LEMON)
	_button(340,73,210,("START" if ui.pad_prompt else "F7")+" STUNT DISPATCH",KEY_F7,CYAN)
	_text(70,94,"Q/E SWITCH SECTOR. 1-6 SELECT A COURSE. TAB CYCLES HULL.")
	_text(70,108,"H SELECTS HELM. ENTER DEPARTS. F/G RUN DEMONSTRATIONS.")
	_text(70,122,("SHOULDERS SELECT LEG. D-PAD UP PRACTICES. NO RECORDS." if ui.pad_prompt else "BRACKET KEYS SELECT PRACTICE LEG. B STARTS. NO RECORDS."),ICE)
	_text(70,133,"VIEW: FOWL. DOWN: CARGO. START: BLACK SLUICE." if ui.pad_prompt else "Y BAR / T HEAVY / F3 CARGO / F4 FOWL / F5 HEROIC.",ICE)
	_text(70,145,"UNDER WAY / SHARED CONTROLS",LEMON)
	_text(70,159,"W/S POWER. A/D TRIM. SHIFT BOOST. SPACE BRACE. CTRL PRECISION.")
	_text(70,173,"HOLD R3 TO LOOK BACK." if ui.pad_prompt else "F/Z CRUISE. C CLOSE CAMERA. HOLD V TO LOOK BACK. F2 WATER FX.",ICE)
	_text(70,185,"JET RECHARGES. RELEASE SHIFT, THEN PRESS AGAIN WHEN READY.",ICE)
	_text(70,196,"HAZARDS / READ THE WATER",LEMON)
	_text(70,210,"THE BRIEF MAPS THREAT MARKERS. THE WARNING PRECEDES THE HIT.")
	_text(70,224,"EASE OFF OR BRACE. WAIT FOR CLEAR WATER OR THROW SALVAGE.",ICE)
	_text(70,236,"X THROWS FORWARD. CLICK AIMS AND THROWS. NO AUTO-AIM.",ICE)
	_text(70,247,"SCORING / THREE MEDALS",LEMON)
	_text(70,261,"FINISH / BOTH CREW HELD / BEAT PAR. PAUSED TIME NEVER COUNTS.")
	_text(70,275,"P PAUSE / R RETRY / ESC DOCK / SEMICOLON STRIKE FX.",ICE)
	_text(70,285,"LAB: G+SHIFT TO DIVE / J REARMS. SURVEY: O / F6.",ICE)
	_button(70,294,208,("%s / %s  CLOSE GUIDE"%[ui.face_caption(JOY_BUTTON_Y),ui.face_caption(JOY_BUTTON_B)]) if ui.pad_prompt else "I / F1  CLOSE GUIDE",KEY_I,LEMON,true)
	_button(286,294,264,("%s LAUNCH HEROIC / UNRANKED"%ui.face_caption(JOY_BUTTON_X)) if ui.pad_prompt else "F5 LAUNCH HEROIC / UNRANKED",KEY_F5,CYAN)
	_button(70,314,208,("D-LEFT" if ui.pad_prompt else "LEFT")+"  MOORING DOCK",KEY_LEFT,CYAN)
	_button(286,314,264,("D-RIGHT" if ui.pad_prompt else "RIGHT")+"  RESERVE DOCK",KEY_RIGHT,CYAN)
	_button(70,334,208,("D-UP" if ui.pad_prompt else "UP")+"  PALM CUT / BELL JUMP",KEY_UP,LEMON)
	_button(286,334,264,("D-DOWN" if ui.pad_prompt else "DOWN")+"  FUME BANK / BOW SWAT",KEY_DOWN,LEMON)


# Keep these compact lines independent of drawing so the headless board
# contract can verify the exact result text, not merely the stored record.
func stunt_log_lines(index: int) -> Array[String]:
	var receipt: Dictionary = ui.stunt_debrief(index)
	if receipt.is_empty():
		return ["NO FINISHED RESULT THIS SESSION","LAUNCH / RETURN AFTER A FINISH"]
	var native: String = (" / "+str(receipt.native)) if receipt.label!=receipt.native else ""
	return [_short_title("LAST: "+str(receipt.label),43),_short_title("HELD %d/%d / %sS"%[receipt.held,receipt.total,_time(receipt.ticks)]+native,43)]

# Prior attempt is explicit, never relabelled as best or a badge.
func stunt_previous_line(index: int) -> String:
	var receipt: Dictionary = ui.stunt_previous_debrief(index)
	if receipt.is_empty(): return ""
	return _short_title("PREV: "+_short_title(str(receipt.label),21)+" %d/%d / %sS"%[receipt.held,receipt.total,_time(receipt.ticks)],42)

func _stunt_board() -> void:
	targets.clear()
	_bar(0,0,640,360,Color("080d10e8"))
	_panel(22,16,596,328,LEMON)
	_text(41,31,"STUNT DISPATCH",PAPER,2)
	_text(382,38,"UNRANKED / JOB HELM",CYAN)
	_text(41,55,("SESSION LOG %d/%d / LAST + PREV"%[ui.stunt_debrief_count(),ui.STUNT_BOARD.size()]) if ui.show_stunt_log else (("D-PAD SELECT" if ui.pad_prompt else "ARROWS / 1-8")+" / LOG %d/%d"%[ui.stunt_debrief_count(),ui.STUNT_BOARD.size()]),ICE)
	var page: int = ui.stunt_page()
	_button(340,49,77,"< LB" if ui.pad_prompt else "< PGUP",KEY_PAGEUP,CYAN,true)
	_text(425,55,"PAGE %d/%d"%[page+1,ui.stunt_pages()],PAPER)
	_button(521,49,77,"RB >" if ui.pad_prompt else "PGDN >",KEY_PAGEDOWN,CYAN,true)
	for i: int in range(ui.STUNT_PAGE_SIZE):
		var index: int = page*ui.STUNT_PAGE_SIZE+i
		if index>=ui.STUNT_BOARD.size(): break
		var col := i%2
		var row := i/2
		var job: Array = ui.STUNT_BOARD[index]
		var x := 40+col*284
		var y: int = 71+row*59
		var picked: bool = index==ui.stunt_cursor
		_panel(x,y,274,53,CYAN if picked else NAVY)
		# Treat the entire visible card as the same launch target.
		targets[Rect2(x,y,274,53)] = KEY_1+i
		_button(x+5,y+3,264,"%d  %s / %s"%[i+1,job[0],job[1]],KEY_1+i,CYAN if picked else ICE,picked)
		if ui.show_stunt_log:
			var lines:=stunt_log_lines(index)
			var previous:=stunt_previous_line(index)
			if previous.is_empty():
				_text(x+10,y+26,lines[0],PAPER)
				_text(x+10,y+38,lines[1],ICE)
			else:
				_text(x+10,y+23,lines[0],PAPER)
				_text(x+10,y+33,lines[1],ICE)
				_text(x+10,y+43,previous,CYAN)
		else:
			_text(x+10,y+26,str(job[2]).to_upper(),PAPER)
			_text(x+10,y+38,str(job[3]).to_upper(),ICE)
	_button(40,314,154,(ui.face_caption(JOY_BUTTON_B) if ui.pad_prompt else "ESC")+" DOCK",KEY_ESCAPE,ICE,true)
	_button(382,314,216,(ui.face_caption(JOY_BUTTON_A) if ui.pad_prompt else "ENTER")+" LAUNCH SELECTED",KEY_ENTER,LEMON,true)
	_button(205,314,168,(ui.face_caption(JOY_BUTTON_X) if ui.pad_prompt else "F8")+(" BRIEFS" if ui.show_stunt_log else " JOB LOG"),KEY_F8,CYAN,true)

func _time(tick: int) -> String:
	return "%02d.%02d"%[tick/60,tick%60*100/60]

# The ignition edge is separate from the charge. A charged jet is not
# actionable until a previously held Shift has been released.
# Show the next step, not the dive input again after both marks are banked.
func survey_control_text() -> String:
	var leg: int = ui.dive_survey_leg
	var hull: Node = ui.run.hull
	if ui.deep_retake_used and not ui.deep_retake_armed:
		return "LT REVERSE / BRACE / WHITE RESET BUOY" if ui.pad_prompt else "S REVERSE / SPACE BRACE / WHITE RESET BUOY"
	if ui.deep_retake_used and hull.stern_boost_count<=ui.deep_retake_burns:
		if ui.survey_tap_helm: return "RETAKE DIAMOND / RELEASE DRIVE + BRACE / F8"
		if ui.pad_prompt: return "RT + RIGHT TRIM / RELEASE DRIVE / BRACED DIVE AT DIAMOND"
		return "W + D / RELEASE AT RETAKE DIAMOND / SPACE + G+SHIFT 0.73S"
	if ui.dive_survey.mark_count >= 2:
		return "STAY BRACED / SURFACE UPRIGHT"
	if hull.stern_boost_count > leg:
		if hull.stern_boost_time > 0.0:
			return "DIVE BURN / STAY BRACED" if ui.survey_tap_helm else "HOLD DIVE / STAY BRACED"
		return "STAY BRACED / CROSS THE REMAINING MARKS"
	if leg == 1 and not hull.stern_boost_ready:
		return "STAY BRACED / WAIT FOR JET"
	if ui.pad_prompt and not ui.survey_tap_helm:
		var dive: String = ui.face_caption(JOY_BUTTON_Y)+"+"+("LB" if ui.pad_swap_shoulders else "RB")
		var brace := "RB" if ui.pad_swap_shoulders else "LB"
		if leg==1: return "HOLD %s BRACE / %s AT DIAMOND 0.8S"%[brace,dive]
		return "L3+RT+RIGHT / RELEASE DRIVE / %s BRACE + %s %s"%[brace,dive,"0.25S" if ui.deep_survey_run else "0.4S"]
	if ui.deep_survey_run:
		if ui.survey_tap_helm:
			return "TAP CTRL+W+D / RELEASE AT DIAMOND / BRACE + F8" if leg == 0 else "STAY BRACED / PRESS F8 AT DIAMOND"
		return "CTRL+W+D TO DIAMOND / RELEASE DRIVE / BRACE + G+SHIFT FOR 0.25S" if leg == 0 else "STAY BRACED / HOLD G+SHIFT AT DIAMOND FOR 0.8S"
	return "CTRL+W+D TO AMBER / RELEASE DRIVE / BRACE + G+SHIFT FOR 0.4S"

func jet_status_text() -> String:
	var boat = ui.run.hull
	if boat.stern_boost_time > 0.0:
		return "DIVE BURN" if boat.stern_boost_diving else "JET BURNING"
	if not boat.stern_boost_ready:
		return "JET %.1fS" % (ceilf(boat.stern_boost_cooldown * 10.0) / 10.0) if boat.stern_boost_cooldown > 0.0 else "JET CHARGING"
	var rearm: String = ui.jet_rearm_hint()
	if not rearm.is_empty():
		return rearm
	if boat.sandbox_dive:
		return "G+SHIFT DIVE"
	return "LAB JET READY" if boat.sandbox_recharge else "JET READY"

func _draw_route_progress(r: Node, b: Node) -> void:
	_bar(239,14,215,3,NAVY)
	var progress: float = r.distance
	var course_progress: bool = not (ui.cargo_run or (ui.intercept_run and not ui.heroic_run and not ui.fume_wing_run) or ui.dive_survey_run)
	if ui.cargo_run: progress = 1.0 if r.done in ["CARGO DELIVERED","TWIN FREIGHT DELIVERED"] else clampf((b.position.x-TRACK_START)/(ui.cargo_job.berth_right-158.0),0,1)
	elif ui.intercept_run and not ui.heroic_run and not ui.fume_wing_run: progress = 1.0 if r.done=="INTERCEPT COMPLETE" else clampf((b.position.x-Intercept.START_X)/(Intercept.LIMIT_X-Intercept.START_X),0,1)
	elif ui.dive_survey_run: progress = ui.dive_survey_progress()
	var tip := roundi(215*progress)
	_bar(239,14,int(215*progress) if course_progress else tip,3,CYAN)
	if course_progress:
		for i in 5:
			_bar(238+roundi(i*53.7),12,3,7,PAPER if r.distance*4>=i else NAVY)
		_route_ticks(ui.route,239,13,215,1)
		_bar(237+tip,8,3,13,LEMON)
	# Job fill and marker must agree. Survey uses validated marks and recovery,
	# not the boat crossing unrelated campaign checkpoints.
	_bar(234+tip,8,9,1,LEMON)

func _draw() -> void:
	if not is_instance_valid(ui) or not is_instance_valid(ui.run):return
	targets.clear()
	if ui.menu:
		_dock()
		if ui.show_stunt_board: _stunt_board()
		elif ui.show_help: _field_guide()
		return
	var r = ui.run
	var b = r.hull
	var crew: int = r.crew.aboard()
	var capacity: int = r.crew.total()
	var phase: String = "BLACK SLUICE" if ui.sluice_run else Sea.NAMES[ui.route]
	_bar(0,0,640,30,INK)
	_bar(0,29,640,1,NAVY)
	_bar(0,29,104,1,_course_tint(ui.route))
	_text(11,6,"%02d "%(ui.route+1)+_short_title(phase,15),_course_tint(ui.route))
	_text(11,18,Hull.NAMES[ui.boat],ICE)
	_text(126,6,_time(r.tick),PAPER,2)
	_text(191,9,"WING" if ui.fume_wing_run else "RISK" if ui.heroic_run else "FOWL" if ui.intercept_run else "JOB" if ui.cargo_run or ui.cinder_sample_run or ui.palm_trial_run or ui.null_trial_run else "DIVE" if ui.dive_survey_run else "UNRANKED" if ui.sluice_run or ui.cape_reserve_run or ui.sling_run else ("TRIAL" if ui.outer_bar_run else "PAR "+str(int(r.PAR[ui.route]))+"S"),LEMON)
	_draw_route_progress(r,b)
	_text(471,6,"%03d"%roundi(absf(b.linear_velocity.x)),FOAM,2)
	_text(510,13,"U/S",ICE)
	_text(555,6,"%d/%d"%[crew,capacity],PAPER if crew==capacity else (ICE if ui.sling_run else RED),2)
	_text(597,12,"SEAT" if ui.sling_run else "HELD",PAPER)
	var show_results: bool = r.done!="" and ui._finish_wait<=0.0
	if (ui.demo_run or ui.practice_run or ui.sandbox_run or ui.dive_survey_run or ui.outer_bar_run or ui.cargo_run or ui.intercept_run or ui.palm_trial_run or ui.null_trial_run) and not show_results and not ui.sluice_run:
		_ribbon(9,36,174,15,INK)
		var badge := "DEMO / NO RECORD"
		if ui.pilot=="full": badge = "DEMO / HIGH POWER"
		elif ui.pilot=="care": badge = "DEMO / BRACED"
		if ui.null_trial_run: badge = "THREAD TRIAL / UNRANKED"
		if ui.palm_trial_run: badge = "BELL TRIAL / UNRANKED"
		if ui.practice_run: badge = "PRACTICE / NO RECORD"
		if ui.sandbox_run: badge = "SANDBOX / UNRANKED"
		if ui.dive_survey_run: badge = "DEEP SURVEY / UNRANKED" if ui.deep_survey_run else "SURVEY / UNRANKED"
		if ui.outer_bar_run: badge = "LEE DRILL / UNRANKED" if ui.heavy_lee_rehearsal else ("BAR 4 / UNRANKED" if ui.heavy_crew_run else "OUTER BAR / UNRANKED")
		if ui.cargo_run: badge = ("FREIGHT %d/2 / UNRANKED"% (1 if ui.cargo_job==ui.twin_freight_first else 2)) if ui.twin_freight_run else "LEE TOW / UNRANKED" if ui.lee_tow else "CARGO / UNRANKED"
		if ui.fume_wing_run: badge = "FUME WING / UNRANKED"
		elif ui.intercept_run: badge = ("DOUBLE FLIGHT / UNRANKED" if ui.heroic_dual_run else "HEROIC / UNRANKED") if ui.heroic_run else "FOWL / UNRANKED"
		_text(18,40,badge,LEMON)
		if ui.practice_run:
			_ribbon(9,53,174,15,INK)
			_text(18,57,practice_goal_text(),LEMON)
	if not show_results and ui.null_trial_run:
		var thread_hint: String = ui.null_trial_hint()
		_ribbon(9,53,174,15,INK)
		_text(18,57,"LOCKS %d/1 / "%r.hazards.captures+thread_hint,LEMON if r.hazards.captures>1 else ICE)
	if not show_results:
		var thread: String = ui.null_thread_status()
		if not thread.is_empty():
			_ribbon(9,36,174,15,INK)
			_text(18,40,thread,ICE if thread.begins_with("THREAD") else LEMON)
	if not show_results and ui.sling_run:
		_ribbon(9,36,190,15,INK)
		_text(18,40,("STERN SLING" if ui.stern_sling_run else "CREW SLING")+((" / D-PAD SWITCH" if ui.pad_prompt else " / N SWITCH") if not r.launched else " / UNRANKED"),LEMON)
		_ribbon(9,53,190,15,INK)
		_draw_sling_helm(ui.sling,ui.sling.cue())
	if not show_results and ui.outer_sling_active():
		_ribbon(9,36,190,15,INK)
		_text(18,40,"OUTER RETURN / LIVE RIDER",LEMON)
		_ribbon(9,53,190,18,INK)
		_draw_sling_helm(ui.sling,ui.sling.cue())
	if not show_results and ui.cinder_sample_run:
		_ribbon(9,36,190,15,INK)
		_text(18,40,"FUME NET RELAY / UNRANKED" if ui.cinder_sample.relay else "CINDER SAMPLE / UNRANKED",LEMON)
		_ribbon(9,53,236,15,INK)
		_text(18,57,ui.cinder_sample.cue(r,ui.face_caption(JOY_BUTTON_Y) if ui.pad_prompt else "E"),CYAN)
	if not show_results and ui.still_mooring_run:
		_ribbon(9,36,182,15,INK)
		_text(18,40,"STILL MOORING / UNRANKED",LEMON)
		_ribbon(9,53,182,15,INK)
		_text(18,57,ui.still_mooring_cue(),CYAN)
	if not show_results and ui.cape_reserve_run:
		_ribbon(9,36,174,15,INK)
		_text(18,40,"CAPE RESERVE / UNRANKED",LEMON)
		_ribbon(9,53,174,15,INK)
		_draw_sling_helm(ui.sling,ui.cape_reserve_cue())
	if not show_results and ui.intercept_run:
		_ribbon(190,35,216,16,INK)
		if ui.fume_wing_run:
			var brace := ("RB" if ui.pad_swap_shoulders else "LB") if ui.pad_prompt else "SPACE"
			var jet := ("LB" if ui.pad_swap_shoulders else "RB") if ui.pad_prompt else "SHIFT"
			_text(198,39,ui.fume_wing.status(r,brace,jet),CYAN)
			var recovery = ui.fume_wing.recovery
			if is_instance_valid(recovery) and recovery.dwell>0 and not recovery.secured:
				_bar(198,47,96,2,NAVY)
				_bar(198,47,roundi(96.0*float(recovery.dwell)/recovery.HOLD_TICKS),2,CYAN)
		elif ui.heroic_run:
			var score: Dictionary = ui.heroic_ledger.snapshot()
			var line := heroic_approach_line(b.position.x,b.stern_boost_ready)
			if b.position.x >= Intercept.LIMIT_X: line = heroic_reserve_line(b.position.x,b.stern_boost_ready)
			if int(score.failures) > 0: line = "CREW LOST / NO DOUBLE"
			elif int(score.base) > 0 and not ui.heroic_dual_run: line = "STUNT BANKED / GET BOTH HOME"
			elif bool(score.get("pending",false)):
				var recovery: Vector2 = ui.heroic_ledger.recovery_progress()
				line = heroic_recovery_line(recovery)
				if ui.heroic_dual_run and int(score.base)==100 and b.rotation < -0.15:
					line = "STICK RIGHT / BRACE TO LEVEL" if ui.pad_prompt else "D / BRACE TO LEVEL BOW"
				_bar(198,47,96,2,NAVY)
				_bar(301,47,96,2,NAVY)
				_bar(198,47,roundi(96.0*recovery.x),2,LEMON)
				_bar(301,47,roundi(96.0*recovery.y),2,CYAN)
			elif ui.heroic_dual_run and int(score.base)==200: line = "2/2 LANDED / GET BOTH HOME"
			elif ui.heroic_dual_run and int(score.base)==100 and b.position.x<Intercept.LIMIT_X: line = "1/2 LANDED / SECOND GULL AHEAD"
			elif ui.heroic_dual_run and int(score.base)<200 and b.position.x>=ui.HEROIC_RESERVE_END: line = "%d/2 LANDED / DRIVE HOME"%int(score.base/100)
			elif int(score.swats)>0 and b.position.x>=ui.HEROIC_RESERVE_END: line = "SWAT LANDED / RECOVERY MISSED"
			_text(198,38,line,CYAN)
		else:
			var jet := "LB" if ui.pad_swap_shoulders else "RB"
			var hint: String = ui.intercept_job.status_text("STICK LEFT",jet,"CENTER STICK","HOLD STICK LEFT") if ui.pad_prompt else ui.intercept_job.status_text()
			_text(198,39,hint,CYAN)
	elif not show_results and ui.cargo_run:
		_ribbon(190,35,216,16,INK)
		_text(198,39,ui.cargo_job.status_text(ui.face_caption(JOY_BUTTON_X), "L3") if ui.pad_prompt else ui.cargo_job.status_text(),CYAN)
		var approach: Dictionary = ui.cargo_job.hitch_approach()
		if not approach.is_empty():
			var ready := bool(approach.ready)
			var gap := float(approach.gap)
			var relative := float(approach.relative)
			_ribbon(412,35,216,16,INK)
			_text(423,38,"%s GAP %d/%d  REL %d/%d"%["BOW" if int(approach.side)>0 else "STERN",ceili(gap),int(ui.cargo_job.PICK_RADIUS),ceili(relative),int(ui.cargo_job.PICK_SPEED)],CYAN if ready else LEMON)
			# Remaining approach budget, not objective progress.
			_bar(423,47,92,2,NAVY)
			_bar(524,47,92,2,NAVY)
			_bar(423,47,roundi(92.0*clampf(1.0-gap/ui.cargo_job.PICK_RADIUS,0.0,1.0)),2,CYAN if gap<=ui.cargo_job.PICK_RADIUS else LEMON)
			_bar(524,47,roundi(92.0*clampf(1.0-relative/ui.cargo_job.PICK_SPEED,0.0,1.0)),2,CYAN if relative<=ui.cargo_job.PICK_SPEED else LEMON)
	elif not show_results and ui.dive_survey_run:
		_ribbon(190,35,216,16,INK)
		_text(198,39,_short_title(ui.dive_survey_status_text(),32),CYAN)
	elif not show_results and ui.salvage != null:
		_ribbon(190,35,216,16,INK)
		_text(198,39,_short_title(ui.salvage_status_text(),32),CYAN)
	if not show_results:
		var palm: String = ui.palm_bell_hint()
		if not palm.is_empty():
			_ribbon(412,35,216,16,INK)
			_text(423,39,palm,LEMON if palm.begins_with("RISING") else ICE)
		var heavy_lee: String = ui.heavy_lee_hint()
		if not heavy_lee.is_empty():
			_ribbon(412,35,216,16,INK)
			_text(423,39,heavy_lee,LEMON if heavy_lee.begins_with("AMBER") else CYAN)
		var reef: String = ui.mooring_reef_hint()
		if not reef.is_empty():
			_ribbon(412,35,216,16,INK)
			_text(423,39,reef,LEMON if reef.begins_with("AMBER") else CYAN)
	if not show_results and ui.soft_deck_enabled() and r.hazards==null:
		_draw_soft_deck_meter(r.worst)
	var notice: String = r.toast if r.toast_time>0.0 else ""
	if ui.fume_wing_run and notice in ["CLEAN LANDING","STRAPS HELD","OUTER BAR","HALFWAY","LAST SET"]: notice=""
	if ui.route==4 and notice=="TRACTOR CARRIER / WINDUP": notice=""
	if ui.sluice_run and notice in ["OUTER BAR","HALFWAY","LAST SET"]: notice=""
	var warning: bool = ui.route!=4 and r.hazards != null and r.hazards.active >= 0 and r.hazards.active_phase == 1
	if warning:
		notice = Hazard.TITLE[r.hazards.active]+" / WINDUP"
	var loss_notice := live_first_loss_notice() if not ui.outer_sling_active() else ""
	if not loss_notice.is_empty(): notice = loss_notice
	if ui.outer_sling_active() and notice in ["CREW OVERBOARD","NO CREW HELD"]: notice=""
	var strike_notice: bool = not r.outboard_contacts.is_empty() and r.tick - int(r.outboard_contacts.back().tick) < 72
	if strike_notice:
		notice = "OUTBOARD STRIKE"
	var danger_notice := strike_notice or not loss_notice.is_empty()
	var dock_status := ""
	if not show_results and ui.route==4 and r.hazards!=null:
		dock_status = r.hazards.dock_51_indicator_text()
	if not show_results and ui.route==Hazard.CINDER_FERRY and r.hazards!=null and not ui.frozen:
		dock_status = r.hazards.cinder_acid_notice()
	if not show_results and ui.soft_deck_enabled() and r.hazards!=null and r.hazards.active<0:
		_draw_soft_deck_meter(r.worst)
	if not dock_status.is_empty():
		_ribbon(412,35,216,16,INK)
		_text(423,39,dock_status,Hazard.TINT[Hazard.GULL if ui.route==Hazard.CINDER_FERRY else Hazard.BEAM])
	elif not show_results and ui.route!=4 and r.hazards != null and r.hazards.active >= 0:
		var hazard_id: int = r.hazards.active
		var window: int = r.hazards.warn_ticks if warning else r.hazards.warn_ticks+r.hazards.live_ticks
		var tenths: int = ceili(maxi(0,window-r.hazards.clock)/6.0)
		_ribbon(412,35,216,16,INK)
		_text(423,39,("%s %d.%dS"%["THREAT IN" if warning else "FIELD LIVE",tenths/10,tenths%10]),Hazard.TINT[hazard_id])
	if not notice.is_empty() and not show_results:
		var w: int = notice.length()*12+28
		_panel(320-w/2,54,w,25,RED if danger_notice else _course_tint(ui.route))
		_text(335-w/2,59,notice,RED if danger_notice else LEMON,2)
	_bar(0,324,640,36,INK)
	_bar(0,324,640,1,NAVY)
	if show_results:
		var detail := "%s / %d/%d HELD / %sS"%[r.done,crew,capacity,_time(r.tick)]
		if ui.outer_sling_home() or (ui.fume_wing_run and ui.fume_wing.result(r)=="SLING RESCUE"):
			detail = "HOME / 1 SEATED + 1 IN TOW / %sS"%_time(r.tick)
		elif not r.loss_cause.is_empty(): detail += " / "+r.loss_cause
		_text(10,332,_short_title(detail,75),PAPER)
		_button(520,325,112,"I  RESULTS" if ui.result_inspect else "I  INSPECT",KEY_I,LEMON,true)
	else:
		var airborne := airborne_helm_line()
		if not airborne.is_empty():
			_text(10,331,airborne,CYAN if r.braced else LEMON)
		else:
			_text(10,331,survey_control_text() if ui.dive_survey_run else cargo_controls() if ui.cargo_run else fowl_controls() if ui.intercept_run else sluice_controls() if ui.sluice_run else ("TRIGGERS DRIVE  STICK TRIM  L3 PRECISION  SHOULDERS BRACE/JET  X THROW" if ui.pad_prompt else "W/S POWER  A/D TRIM  SHIFT BOOST  SPACE BRACE  CTRL PRECISION  X/CLICK THROW"),ICE)
	if ui.sluice_run and not show_results:
		_ribbon(9,35,394,16,INK)
		_text(18,39,ui.sluice.instruction(ui.face_caption(JOY_BUTTON_X),"STICK RIGHT","LB" if ui.pad_swap_shoulders else "RB",ui.face_caption(JOY_BUTTON_Y)+(" + LB" if ui.pad_swap_shoulders else " + RB"),"LT") if ui.pad_prompt else ui.sluice.instruction(),LEMON)
		_ribbon(412,35,216,16,INK)
		_text(423,39,("SUBMERGED / TOP %d"%int(ui.sluice.clearance) if ui.sluice.clearance>=12.0 else (("WASH / RISING" if b.linear_velocity.y<-8.0 else "WATERLINE") if ui.sluice.clearance>=-10.0 else "SURFACE")),CYAN)
	if ui.deep_survey_run and not show_results:
		_ribbon(412,35,216,16,INK)
		_text(423,39,"TAP ON / F7 OFF / F8 DIVE" if ui.survey_tap_helm else "F7 ENABLE TAP HELM",CYAN)
	var jet_text := "TAP HELM ON" if ui.sluice_run and ui.survey_tap_helm else jet_status_text()
	var jet_tint := LEMON if b.stern_boost_time > 0.0 or jet_text.begins_with("RELEASE ") else (CYAN if b.stern_boost_ready else ICE)
	if not show_results: _text(536,331,jet_text,jet_tint)
	var brace_hint := ("BRACE ON" if r.braced else "BRACE OFF") if ui.brace_toggle_active() else ("BRACED" if r.braced else "LOOSE")
	_text(10,346,brace_hint,LEMON if r.braced else PAPER)
	_text(80,346,("PREC" if ui.precision_throttle else ("CAREFUL" if ui.careful_cruise else ("CRUISE" if ui.assist else "MOTOR"))),CYAN)
	_bar(125,347,68,5,NAVY)
	_bar(125,347,int(absf(b.pilot.throttle)*68),5,CYAN if b.grip>0.1 else RED)
	_text(209,346,"BOW %+03d"%roundi(wrapf(-rad_to_deg(b.rotation),-180,180)),PAPER)
	# Once clear of the water, show current airtime instead of the best jump.
	var live_air := not airborne_helm_line().is_empty()
	_text(285,346,("AIR %.2fS"%b.air_time) if live_air else ("BEST %.2fS"%r.max_air),LEMON)
	_text(385,346,"HELM "+Helm.NAMES[ui.mode]+"  %03d%%"%roundi(b.helm.authority*100),ICE)
	_text(493,346,("ASTERN" if ui.look_astern else ("F2 FX "+("ON" if ui.water_effects else "OFF"))),CYAN if ui.look_astern or ui.water_effects else ICE)
	_text(554,346,"M "+("SOUND OFF" if ui.muted else "SOUND ON"),ICE)
	if ui.stunt_retry_helm_wait and not ui.frozen and not show_results:
		_panel(173,66,296,36,LEMON)
		_text(186,75,"RETRY / RELEASE HELM CONTROLS",LEMON)
		_text(186,88,"NEUTRAL FIRST / THEN DRIVE",PAPER)
	elif departure_tip_visible(notice,show_results):
		_panel(173,66,296,26,_course_tint(ui.route))
		var tip := "W APPLY POWER   /   F OR Z CRUISE"
		if ui.sluice_run: tip = "RT POWER / BRACE / KEEP BOTH ABOARD" if ui.pad_prompt else "W POWER / BRACE / DELIVER BOTH CREW"
		if ui.dive_survey_run and ui.pad_prompt and not ui.survey_tap_helm: tip = "HOLD L3 + RT + STICK RIGHT"
		elif ui.dive_survey_run: tip = ("TAP CTRL, W, D / AIM FOR DIAMOND" if ui.survey_tap_helm else "CTRL+W+D  /  AIM FOR THE DIAMOND") if ui.deep_survey_run else "CTRL+W+D  /  AIM FOR THE AMBER BUOY"
		if ui.cargo_run: tip = ("D> SINGLE" if ui.pad_prompt else "N SINGLE CARGO") if ui.twin_freight_run else (("D> TWIN FREIGHT" if ui.pad_prompt else "N TWIN FREIGHT") if not ui.lee_tow else ("L3+RT / %s SECURE"%ui.face_caption(JOY_BUTTON_X) if ui.pad_prompt else "CTRL+W TO THE CRATE / E TO SECURE"))
		if ui.intercept_run: tip = ("SWAT TWICE / D> SINGLE" if ui.pad_prompt else "SWAT TWICE / N SINGLE") if ui.heroic_dual_run else (("SWAT / D> DOUBLE FLIGHT" if ui.pad_prompt else "SWAT / N DOUBLE FLIGHT") if ui.heroic_run else "APPROACH AMBER / KEEP BOTH CREW")
		if ui.outer_bar_run: tip = "TRIM EARLY  /  BRACE THROUGH CRESTS"
		_text(186,75,tip,PAPER)
	if show_results:
		if not ui.result_inspect: _card()
	elif ui.frozen:
		var brief := dispatch_pause_lines()
		var has_brief := not brief.is_empty()
		_panel(168,64 if has_brief else 92,304,217 if has_brief else 161,LEMON)
		_text(186,78 if has_brief else 109,"TRANSIT PAUSED",PAPER,2)
		if has_brief:
			_text(186,105,brief[0],CYAN)
			_text(186,119,brief[1],PAPER)
			_text(186,132,brief[2],ICE)
		var guide := _pause_guide()
		for i in guide.size():
			_text(186,(160 if has_brief else 142)+17*i,guide[i])
		var action_y := 230 if has_brief else 200
		_button(186,action_y,124,"P  RESUME",KEY_P,CYAN,true)
		_button(324,action_y,124,ui.face_caption(JOY_BUTTON_B)+"  DOCK" if ui.pad_prompt else "ESC  DOCK",KEY_ESCAPE,ICE)
		_button(186,action_y+23,124,"STRIKE FX: "+("ON" if ui.show_outboard_gibs else "OFF"),KEY_SEMICOLON,ICE,ui.show_outboard_gibs)
		_button(324,action_y+23,124,(ui.face_caption(JOY_BUTTON_X) if ui.pad_prompt else "R")+"  RETRY",KEY_R,LEMON)

func _draw_sling_helm(sling: Node, fallback: String) -> void:
	var guide: Dictionary = sling.helm() if is_instance_valid(sling) else {}
	if guide.is_empty():
		_text(18,57,fallback,CYAN)
		return
	match str(guide.phase):
		"PICKUP":
			var brace := ("RB" if ui.pad_swap_shoulders else "LB") if ui.pad_prompt else "SPACE"
			if ui.brace_toggle_active(): brace = "BRACE ON"
			_text(18,57,brace+(" / STERN PICKUP" if guide.get("cleat","BOW")=="STERN" else " / SECURE RIDER"),CYAN)
		"TOW":
			_text(18,57,"STERN LINE / EASE HOME" if guide.get("cleat","BOW")=="STERN" else "LINE LOAD / EASE HOME",LEMON if guide.meter>.72 else CYAN)
		"TOO FAST":
			_text(18,57,"TOO FAST / RELEASE THROTTLE",LEMON)
		"LINE PARTED":
			_text(18,57,"LINE PARTED / "+str(guide.direction),LEMON)
		"WAIT FOR WATER":
			_text(18,57,"WAIT FOR WATER / "+str(guide.direction),CYAN)
		_:
			_text(18,57,str(guide.direction)+" / EASE IN",CYAN)
	if guide.meter>=0.0:
		_bar(18,67,154,2,NAVY)
		_bar(18,67,roundi(154.0*guide.meter),2,LEMON if guide.phase=="TOW" and guide.meter>.72 else CYAN)

func live_first_loss_notice() -> String:
	var r = ui.run
	if r.first_loss_tick < 0 or r.tick-r.first_loss_tick >= 108 or r.loss_cause.is_empty(): return ""
	if (ui.cape_reserve_run or ui.fume_wing_run) and is_instance_valid(ui.sling) and ui.sling.rider!=null and not ui.sling.rider.root_broken and r.crew.aboard()==1:
		return "CREW IN SLING" if ui.sling.secured else _short_title("OVERBOARD / "+r.loss_cause,43)
	return _short_title("CREW LOST / "+r.loss_cause,43)

# Player-facing coaching only. This uses the hull's native wet/air state,
# not world height, an authored gate, or a claim that any landing is safe.
func airborne_helm_line() -> String:
	if ui.menu or ui.frozen or ui.cargo_run or ui.dive_survey_run or ui.intercept_run or ui.sluice_run:
		return ""
	var r: Node = ui.run
	if not r.launched or not r.done.is_empty() or r.crew.aboard()==0 or r.hull.air_time<0.10:
		return ""
	var phase := "DESCENDING" if r.hull.linear_velocity.y>14.0 else "AIRBORNE"
	if r.braced: return phase+" / STAY BRACED"
	var control := "SPACE"
	if ui.pad_prompt:
		control = "LB" if ui._pad_shoulder(false)==JOY_BUTTON_LEFT_SHOULDER else "RB"
	var action := "TAP" if ui.brace_toggle_active() else "HOLD"
	return phase+" / "+action+" "+control+" TO BRACE"

# Pause-only reminder from the current actual unranked job. A result N
# continuation, variant change, or dock return must never reuse an old card.
func dispatch_pause_lines() -> PackedStringArray:
	if ui.menu or not ui.frozen or not is_instance_valid(ui.run) or not ui.run.done.is_empty():
		return PackedStringArray()
	var index: int = ui.active_dispatch_job()
	if index<0 or index>=ui.STUNT_BOARD.size():
		return PackedStringArray()
	var job: Array = ui.STUNT_BOARD[index]
	var title := str(job[0])
	var intent := str(job[2])
	var recovery := str(job[3])
	if index==0 and ui.heroic_dual_run:
		title = "DOUBLE FLIGHT"
		intent = "Bank both gull swats and land."
		recovery = "Bring both crew home."
	elif index==7 and ui.stern_sling_run:
		title = "STERN SLING"
		intent = "Match the vest from the stern."
	elif index==8 and ui.twin_freight_run:
		title = "TWIN FREIGHT"
		intent = "Deliver both original crates."
		recovery = "Slow and unload at each berth."
	return PackedStringArray(["JOB / "+title, intent.to_upper(), recovery.to_upper()])

func _pause_guide() -> PackedStringArray:
	var trim := "A RAISES BOW / D LOWERS BOW"
	var brace := "HOLD SPACE BEFORE IMPACT TO BRACE"
	var cruise := "W OR S DISENGAGES CRUISE"
	if ui.pad_prompt:
		var shoulder := "LB" if ui._pad_shoulder(false)==JOY_BUTTON_LEFT_SHOULDER else "RB"
		trim = "LEFT STICK TRIMS THE HULL"
		brace = "TAP %s TO TOGGLE BRACE"%shoulder if ui.brace_toggle_active() else "HOLD %s BEFORE IMPACT TO BRACE"%shoulder
		cruise = "FRESH RT OR LT DISENGAGES CRUISE"
	elif (ui.deep_survey_run or ui.sluice_run) and ui.survey_tap_helm:
		trim = "TAP A OR D TO LATCH OR RELEASE TRIM"
		brace = "TAP SPACE TO LATCH OR RELEASE BRACE"
	elif ui.brace_toggle_active():
		brace = "TAP SPACE TO TOGGLE BRACE"
	return PackedStringArray([trim,brace,cruise])

# Central notices and the lower departure panel use overlapping vertical space.
# Notices (including an actual demo takeover) get first claim.
func departure_tip_visible(notice:String, showing_results:bool) -> bool:
	return not ui.run.launched and not ui.frozen and not showing_results and notice.is_empty()
# Keep the result above the normal waterline and put it away from the hull.
func _score_rect(hull_x: float) -> Rect2i:
	return Rect2i(Vector2i(322 if hull_x<320.0 else 12,39),SCORE_SIZE)

func practice_goal_text() -> String:
	# The first new split of this practice run is the next authored mark.
	# Crossing logs losses before splits; a same-tick loss fails the goal.
	var r = ui.run
	var target: int = 0
	if not r.split_ticks.is_empty():
		target = r.split_ticks[0]
	elif ui.practice_slot == 3 and r.done == "HOME":
		target = r.tick
	else:
		return "NEXT MARK: BOTH CREW" if ui.practice_slot < 3 else "DOCK WITH BOTH CREW"
	var intact: bool = r.first_loss_tick < 0 or r.first_loss_tick > target
	return "CHECKPOINT: BOTH HELD" if intact else "CHECKPOINT: CREW LOST"

func _stunt_debrief() -> String:
	if ui.palm_jump_cleared(): return "BELL JUMP CLEARED / BOTH HOME"
	if ui.fume_bow_clear(): return "BOW SWAT CLEARED / BOTH HOME"
	if ui.null_thread_cleared(): return "BEAMS THREADED / BOTH HOME"
	if ui.cinder_clean_pass(): return "CLEAN ACID PASS / BOTH HOME"
	return ""

func outer_bar_detail(r: Node) -> String:
	if r.first_loss_tick>=0 and not r.loss_cause.is_empty():
		return "FIRST LOSS %sS / %s"%[_time(r.first_loss_tick),r.loss_cause]
	return "AIR %.2fS  /  %sS ACTIVE"%[r.max_air,_time(r.tick)]

func _debrief(r: Node,n: int) -> String:
	# Use only the confirmed terminal result, not incidental hazard contacts.
	if n<2 and r.loss_cause!="":
		return "FIRST LOSS %sS / %s"%[_time(r.first_loss_tick),r.loss_cause]
	if r.done=="TOWED": return "TIME LIMIT / KEEP POWER BETWEEN WAVE SETS"
	if r.done=="CAPSIZED": return "BOAT LOST / EASE BEFORE CRESTS, TRIM IN AIR"
	if n<2: return "CREW LOST / HOLD SPACE BEFORE HARD LANDINGS"
	if r.tick>r.PAR[ui.route]*60: return "PAR MISSED / BUILD SPEED ON CLEAR WATER"
	if ui.sandbox_run: return "SANDBOX / NO RECORDS OR MEDALS"
	if ui.practice_run: return "PRACTICE / RETURN TO DOCK FOR A TIMED RUN"
	if ui.demo_run: return "DEMO / DRIVE SOLO TO LOG THIS CLEARANCE"
	return "ALL CHECKS PASSED / TRY THE NEXT COURSE"

func _next_dock_label() -> String:
	var prefix := "D> " if ui.pad_prompt else "N "
	if ui.cleared_count()==Sea.NAMES.size(): return prefix+"REVIEW"
	var next: int = ui.next_course()
	if next==ui.route: return prefix+"THIS ROUTE"
	return prefix+"DOCK %02d"%(next+1)

func _card() -> void:
	var r = ui.run
	var home: bool = r.done=="HOME"
	var n: int = r.crew.aboard()
	var capacity: int = r.crew.total()
	var phrase: String = ("CREW LOST" if n==0 else ("PARTIAL RECOVERY" if n<capacity else "TRANSFER COMPLETE")) if home else ("HULL LOST" if r.done=="CAPSIZED" else "TOW DISPATCHED")
	if home and ui.cleared_count()==Sea.NAMES.size() and not ui.practice_run and not ui.demo_run and not ui.sandbox_run and not ui.outer_bar_run: phrase = "NETWORK CLEARED"
	var hull_screen: Vector2 = r.hull.get_global_transform_with_canvas().origin
	var rect := _score_rect(hull_screen.x)
	var x := rect.position.x
	var y := rect.position.y
	if ui.fume_wing_run:
		var outcome: String = ui.fume_wing.result(r)
		_panel(x,y,rect.size.x,rect.size.y,CYAN if outcome in ["STUNT AND RESCUE","SLING RESCUE"] else LEMON if outcome=="SAFE RESCUE" else RED)
		_text(x+10,y+9,"FUME BANK / WING RUN",ICE)
		_text(x+10,y+22,outcome,PAPER,2)
		var detail := "NO BOW HIT / SAFE LINE COUNTS"
		if outcome=="SLING RESCUE": detail = "1 SEATED + VEST RECEIVED / BOTH HOME"
		elif ui.fume_wing.dock_missed: detail = "TOW OVERSHOT / SLOW BETWEEN FLOATS"
		elif not r.loss_cause.is_empty(): detail = "FIRST LOSS / "+r.loss_cause
		elif ui.fume_wing.exit_bank_tick>=0: detail = "JET EXIT / SECOND LANDING BANKED"
		elif ui.fume_wing.bank_tick>=0: detail = "BOW HIT / LANDING BANKED"
		elif ui.fume_wing.swat_tick>=0: detail = "BOW HIT / LANDING NOT BANKED"
		_text(x+10,y+43,detail,ICE)
		var wing_count := "HOME 2/2" if outcome=="SLING RESCUE" else "HELD %d/%d"%[n,capacity]
		_text(x+10,y+57,"%s / %s S ACTIVE"%[wing_count,_time(r.tick)],ICE)
		_button(x+10,y+79,92,"ENTER RETRY",KEY_ENTER,LEMON,true)
		_button(x+107,y+79,92,"TAB DOCK",KEY_TAB,ICE,true)
		_text(x+10,y+97,"UNRANKED / NO MEDALS OR BEST TIMES",ICE)
		return
	if ui.heroic_run:
		var score: Dictionary = ui.heroic_ledger.snapshot()
		var doubled := int(score.multiplier) == 2
		var dual_complete: bool = ui.heroic_dual_run and int(score.base)==200 and doubled
		var successful := dual_complete if ui.heroic_dual_run else doubled
		_panel(x,y,rect.size.x,rect.size.y,CYAN if successful else (LEMON if home and n==capacity else RED))
		_text(x+10,y+9,"FOWL PLAY / DOUBLE FLIGHT" if ui.heroic_dual_run else "FOWL PLAY / HEROIC ENDANGERMENT",ICE)
		_text(x+10,y+22,("DOUBLE FLIGHT" if dual_complete else "%d/2 LANDED"%int(score.base/100)) if ui.heroic_dual_run else ("HEROIC X2" if doubled else ("CREW HOME" if home and n==capacity else "CHAOS")),PAPER,2)
		_text(x+10,y+42,"STUNT %d  X%d  =  %d"%[score.base,score.multiplier,score.total],LEMON)
		_text(x+10,y+55,"%s  HELD %d/%d  LOST %d"%[r.done,n,capacity,score.failures],ICE)
		var reason := "JET SWAT AND CONTROLLED LANDING REQUIRED"
		if not r.loss_cause.is_empty(): reason = "FIRST LOSS / "+r.loss_cause
		elif ui.heroic_dual_run: reason = "BOTH JETS LANDED / ALL CREW HOME" if dual_complete else "LAND TWO DISTINCT JET SWATS + GET HOME"
		elif doubled: reason = "STUNT BANKED + ALL CREW HOME"
		elif int(score.base) > 0: reason = "STUNT BANKED / NO CLEAN RETURN"
		elif int(score.swats) > 0: reason = "JET SWAT LANDED / RECOVERY MISSED"
		_text(x+10,y+67,_short_title(reason,43),CYAN if successful else ICE)
		_button(x+10,y+79,92,"ENTER RETRY",KEY_ENTER,LEMON,true)
		_button(x+107,y+79,92,"TAB DOCK",KEY_TAB,ICE,true)
		_button(x+204,y+79,92,("D> " if ui.pad_prompt else "N ")+("SINGLE" if ui.heroic_dual_run else "DOUBLE"),KEY_N,CYAN,true)
		_text(x+10,y+97,"UNRANKED / NO MEDALS OR BEST TIMES",ICE)
		return
	if ui.intercept_run:
		var success: bool = r.done=="INTERCEPT COMPLETE"
		_panel(x,y,rect.size.x,rect.size.y,CYAN if success else RED)
		_text(x+10,y+9,"FOWL PLAY / INTERCEPTION",ICE)
		_text(x+10,y+22,"GULL INTERCEPTED" if success else "INTERCEPT MISSED",PAPER,2)
		_text(x+10,y+43,"REAL CONTACT / UPRIGHT RETURN" if success else _short_title(ui.intercept_job.miss_reason,40),LEMON)
		_text(x+10,y+58,"HELD %d/%d  TIME %sS"%[n,capacity,_time(r.tick)],ICE)
		_button(x+10,y+79,92,"ENTER RETRY",KEY_ENTER,LEMON,true)
		_button(x+107,y+79,92,"TAB DOCK",KEY_TAB,ICE,true)
		_text(x+10,y+97,"UNRANKED / NO MEDALS OR BEST TIMES",ICE)
		return
	if ui.cargo_run:
		var delivered: bool = r.done in ["CARGO DELIVERED","TWIN FREIGHT DELIVERED"]
		_panel(x,y,rect.size.x,rect.size.y,CYAN if delivered else RED)
		_text(x+10,y+9,"STILL REACH / TWIN FREIGHT" if ui.twin_freight_run else "STILL REACH / LEE TOW" if ui.lee_tow else "STILL REACH / CARGO RECOVERY",ICE)
		_text(x+10,y+22,r.done,PAPER,2)
		_text(x+10,y+43,"RECOVERED WITH THE SPARE LINE" if delivered and ui.cargo_job.spare_used else ("BOTH ORIGINAL CRATES HELD" if r.done=="TWIN FREIGHT DELIVERED" else cargo_result_hint(r.done)),LEMON)
		_text(x+10,y+58,"TIME %sS ACTIVE"%_time(r.tick),ICE)
		_button(x+10,y+79,92,ui.face_caption(JOY_BUTTON_A)+" RETRY" if ui.pad_prompt else "ENTER RETRY",KEY_ENTER,LEMON,true)
		_button(x+107,y+79,92,ui.face_caption(JOY_BUTTON_B)+" DOCK" if ui.pad_prompt else "TAB DOCK",KEY_TAB,ICE,true)
		if ui.next_cargo_job_available():
			_button(x+204,y+79,92,"D> LEE TOW" if ui.pad_prompt else "N LEE TOW",KEY_N,CYAN,true)
		elif ui.sheltered_cargo_available():
			_button(x+204,y+79,92,"D> CALM TOW" if ui.pad_prompt else "N CALM TOW",KEY_N,CYAN,true)
		_text(x+10,y+97,"UNRANKED / NO MEDALS OR BEST TIMES",ICE)
		return
	if ui.sluice_run:
		_panel(x,y,rect.size.x,rect.size.y,CYAN if home else RED)
		_text(x+10,y+9,"BLACK SLUICE / CREW DELIVERY",ICE)
		_text(x+10,y+22,r.done,PAPER,2)
		var line: String=ui.sluice.through if not ui.sluice.through.is_empty() else "LOCK NOT CLEARED"
		if home and ui.sluice.jet_line_banked: line="JET DIVE + RECOVERY"
		elif home and ui.sluice.surface_recovery(): line="LATE DIVE / SURFACE RECOVERY"
		_text(x+10,y+43,line,LEMON)
		_text(x+10,y+58,"HELD %d/2 / TIME %sS"%[n,_time(r.tick)],ICE)
		var sluice_tip: String = ui.sluice.result_hint(r.done,n)
		if not sluice_tip.is_empty(): _text(x+10,y+67,sluice_tip,LEMON)
		_button(x+10,y+79,92,"ENTER RETRY",KEY_ENTER,LEMON,true)
		_button(x+107,y+79,92,"TAB DOCK",KEY_TAB,ICE,true)
		_text(x+10,y+97,"UNRANKED / NO CAMPAIGN RECORD",ICE)
		return
	if ui.dive_survey_run:
		_panel(x,y,rect.size.x,rect.size.y,CYAN if r.done=="SURVEY COMPLETE" else RED)
		_text(x+10,y+9,"STILL REACH / DEEP SURVEY" if ui.deep_survey_run else "STILL REACH / UNDERKEEL SURVEY",ICE)
		_text(x+10,y+22,"DEEP SURVEY" if ui.deep_survey_run else "UNDERKEEL SURVEY",PAPER,2)
		_text(x+10,y+43,_short_title(ui.dive_survey_result_text(),46),LEMON)
		var survey_hint: String = ui.dive_survey_miss_hint()
		var survey_line := "HELD %d/2  TIME %sS"%[n,_time(r.tick)]
		if not survey_hint.is_empty(): survey_line = "%s / HELD %d/2"%[survey_hint,n]
		_text(x+10,y+58,survey_line,ICE)
		if ui.deep_retake_available(): _text(x+10,y+68,"BOTH CREW SAFE / SAME HULL RETAKE",CYAN)
		elif ui.next_survey_available(): _text(x+10,y+68,"NEXT: TWO DIVES, ONE RUN",CYAN)
		_button(x+10,y+79,92,"ENTER RETRY",KEY_ENTER,LEMON,true)
		_button(x+107,y+79,92,"TAB DOCK",KEY_TAB,ICE,true)
		if ui.deep_retake_available(): _button(x+204,y+79,92,"D> RETAKE" if ui.pad_prompt else "N RETAKE",KEY_N,CYAN,true)
		elif ui.next_survey_available(): _button(x+204,y+79,92,"D> DEEP SURVEY" if ui.pad_prompt else "N DEEP SURVEY",KEY_N,CYAN,true)
		_text(x+10,y+97,"UNRANKED / NO MEDALS OR BEST TIMES",ICE)
		return
	if ui.outer_bar_run:
		var towed: bool = ui.outer_sling_home()
		_panel(x,y,rect.size.x,rect.size.y,CYAN if home and (n==capacity or towed) else RED)
		_text(x+10,y+9,"SQUALL LINE / LEE DRILL" if ui.heavy_lee_rehearsal else ("SQUALL LINE / HEAVY CREW" if ui.heavy_crew_run else "SQUALL LINE / OUTER BAR TRIAL"),ICE)
		_text(x+10,y+22,"SLING RESCUE" if towed else phrase,PAPER,2)
		_text(x+10,y+43,"1 ON DECK + 1 IN TOW  /  SLAM %.2f"%r.worst if towed else "CREW %d/%d  /  PEAK SLAM %.2f"%[n,capacity,r.worst],ICE)
		var detail := outer_bar_detail(r)
		_text(x+10,y+58,_short_title(detail,44),ICE)
		var bonus: String = ui.soft_deck_outcome()
		if not bonus.is_empty():
			_text(x+10,y+68,bonus,CYAN if bonus=="SOFT SPLIT CLEARED" else LEMON)
		_button(x+10,y+79,92,"ENTER RETRY",KEY_ENTER,LEMON,true)
		_button(x+107,y+79,92,"TAB DOCK",KEY_TAB,ICE,true)
		if ui.heavy_rehearsal_available():
			var switch_label := "FULL RUN" if ui.heavy_lee_rehearsal else "LEE DRILL"
			_button(x+204,y+79,92,("D> " if ui.pad_prompt else "N ")+switch_label,KEY_N,CYAN,true)
		var passage: String = ui.return_passage_outcome()
		_text(x+10,y+97,"UNRANKED / NORMAL HELM AND JET" if passage.is_empty() else "UNRANKED / "+passage,CYAN if passage=="RETURN PASSAGE CLEARED" else ICE)
		return
	if ui.cinder_sample_run:
		var sample: String = ui.cinder_sample.result(r)
		_panel(x,y,rect.size.x,rect.size.y,CYAN if sample in ["SAMPLE DELIVERED","RELAY DELIVERED"] else RED)
		_text(x+10,y+9,"FUME BANK / NET RELAY / UNRANKED" if ui.cinder_sample.relay else "CINDER FERRY / SAMPLE / UNRANKED",ICE)
		_text(x+10,y+22,sample,PAPER,2)
		_text(x+10,y+43,"CREW %d/2 / TIME %sS"%[n,_time(r.tick)],ICE)
		_button(x+10,y+79,92,"ENTER RETRY",KEY_ENTER,LEMON,true)
		_button(x+107,y+79,92,"TAB DOCK",KEY_TAB,ICE,true)
		_text(x+10,y+97,"NO CAMPAIGN RECORD",ICE)
		return
	if ui.still_mooring_run:
		var mooring: String = ui.still_mooring_result()
		_panel(x,y,rect.size.x,rect.size.y,CYAN if mooring in ["MOORING CLEARED","ASTERN RECOVERY CLEARED"] else RED)
		_text(x+10,y+9,"STILL REACH / MOORING / UNRANKED",ICE)
		_text(x+10,y+22,mooring,PAPER,2)
		_text(x+10,y+43,"CREW %d/2 / STEADY %02d/%02d"%[n,ui.moor_dwell,ui.MOOR_HOLD],ICE)
		_text(x+10,y+58,"DOCK %d / %d MAX"%[roundi(ui.moor_arrival_speed),int(ui.MOOR_ARRIVAL_SPEED)],LEMON)
		_button(x+10,y+79,92,"ENTER RETRY",KEY_ENTER,LEMON,true)
		_button(x+107,y+79,92,"TAB DOCK",KEY_TAB,ICE,true)
		_text(x+10,y+97,"RELAY DELIVERED / UNRANKED" if ui.still_mooring_relay_delivered() else "RELAY NOT DELIVERED / UNRANKED" if ui.moor_relay_tick>=0 else "NO CAMPAIGN RECORD",ICE)
		return
	if ui.null_trial_run:
		var thread: String = ui.null_trial_result()
		_panel(x,y,rect.size.x,rect.size.y,CYAN if thread=="THREAD CLEARED" else RED)
		_text(x+10,y+9,"NULL CHANNEL / THREAD / UNRANKED",ICE)
		_text(x+10,y+22,thread,PAPER,2)
		_text(x+10,y+43,"CREW %d/2 / TIME %sS"%[n,_time(r.tick)],ICE)
		_text(x+10,y+58,"TRACTOR LOCKS %d/1"%r.hazards.captures,LEMON)
		_button(x+10,y+79,92,"ENTER RETRY",KEY_ENTER,LEMON,true)
		_button(x+107,y+79,92,"TAB DOCK",KEY_TAB,ICE,true)
		_text(x+10,y+97,"NO CAMPAIGN RECORD",ICE)
		return
	if ui.palm_trial_run:
		var trial: String = ui.palm_trial_result()
		_panel(x,y,rect.size.x,rect.size.y,CYAN if trial=="BELL TRIAL CLEARED" else RED)
		_text(x+10,y+9,"PALM CUT / BELL TRIAL / UNRANKED",ICE)
		_text(x+10,y+22,trial,PAPER,2)
		_text(x+10,y+43,"CREW %d/2 / TIME %sS"%[n,_time(r.tick)],ICE)
		_text(x+10,y+58,"JET %d/1 / "%r.hull.stern_boost_count+("LANDING HELD" if ui._palm_jump_landed else "LANDING MISSED"),LEMON)
		_button(x+10,y+79,92,"ENTER RETRY",KEY_ENTER,LEMON,true)
		_button(x+107,y+79,92,"TAB DOCK",KEY_TAB,ICE,true)
		_text(x+10,y+97,"NO CAMPAIGN RECORD",ICE)
		return
	if ui.cape_reserve_run:
		var reserve: String = ui.cape_reserve_result()
		var beacon: String = ui.cape_beacon_summary()
		var surface := beacon in ["RESCUE FLOAT DELIVERED","SPARE FLOAT DELIVERED"]
		_panel(x,y,rect.size.x,rect.size.y,CYAN if reserve=="RESERVE CLEARED" else (LEMON if reserve=="CREW TOWED HOME" or surface else RED))
		_text(x+10,y+9,"BLACK CAPE / SURFACE / UNRANKED" if surface else "BLACK CAPE / ONE BURN / UNRANKED",ICE)
		_text(x+10,y+22,"SURFACE RESCUE" if surface else reserve,PAPER,2)
		_text(x+10,y+43,"CREW %d/2 / BURNS %d/1"%[n,r.hull.stern_boost_count],ICE)
		_text(x+10,y+58,("TOW RETURN / %sS"%_time(r.tick) if reserve=="CREW TOWED HOME" else "TIME %sS / %sS TARGET"%[_time(r.tick),_time(ui.CAPE_RESERVE_TICKS)]),LEMON)
		_text(x+10,y+68,beacon,CYAN)
		_button(x+10,y+79,92,"ENTER RETRY",KEY_ENTER,LEMON,true)
		_button(x+107,y+79,92,"TAB DOCK",KEY_TAB,ICE,true)
		_text(x+10,y+97,"NO CAMPAIGN RECORD",ICE)
		return
	if ui.sling_run:
		_panel(x,y,308,105,CYAN if ui.sling.outcome=="RIDER BROUGHT HOME" else RED)
		_text(x+12,y+13,ui.sling.outcome,PAPER,2)
		_text(x+12,y+38,("STERN SLING" if ui.stern_sling_run else "CREW SLING")+" / NO RECORD",LEMON)
		if ui.sling.outcome=="RIDER BROUGHT HOME":
			_text(x+12,y+51,"1 SEATED + 1 IN SLING / "+_time(r.tick)+"S",ICE)
		else:
			_text(x+12,y+51,"EASE OFF EARLIER AND HOLD BRACE",ICE)
		_button(x+12,y+63,126,"ENTER RETRY",KEY_ENTER,CYAN,true)
		_button(x+153,y+63,140,"TAB DOCK",KEY_TAB,ICE,true)
		_button(x+12,y+83,281,"N BOW DRILL" if ui.stern_sling_run else "N STERN DRILL",KEY_N,LEMON,true)
		return
	var next_dock: bool = ui.next_dock_available()
	var practice: bool = ui.rescue_practice_offer()
	_panel(x,y,rect.size.x,rect.size.y+(23 if next_dock and practice else 0),CYAN if home else RED)
	_text(x+10,y+9,("FINISH" if home else r.done)+" / "+Sea.NAMES[ui.route]+" / "+_time(r.tick)+"S ACTIVE",ICE)
	_text(x+10,y+22,phrase,PAPER,2)
	var throws: int = ui.salvage.throw_count if ui.salvage != null else 0
	var hits: int = ui.salvage.hit_count if ui.salvage != null else 0
	var extras := ("  DEMO" if ui.demo_run else ("  PRACTICE" if ui.practice_run else ""))+("  THROWS %d / HITS %d"%[throws,hits] if throws>0 or hits>0 else "  RUN %d%%"%roundi(r.distance*100))
	if ui.practice_run: extras = "  /  "+practice_goal_text()
	_text(x+10,y+41,"HELD %d/2  AIR %.2fS"%[n,r.max_air]+extras,ICE)
	for i in 3:
		var passed: bool = home and (i==0 or (i==1 and n==2) or (i==2 and r.tick<=r.PAR[ui.route]*60))
		_bar(x+10+99*i,y+55,94,15,DECK if passed else Color("192123"))
		_text(x+17+99*i,y+59,("* " if passed else "- ")+["FINISH","BOTH HELD","TIME"][i],CYAN if passed else ICE)
	_button(x+10,y+79,92,("ENTER DRIVE" if ui.demo_run else "ENTER RETRY"),KEY_ENTER,LEMON,true)
	_button(x+107,y+79,92,"TAB DOCK",KEY_TAB,ICE,true)
	if next_dock:
		_button(x+204,y+79,92,_next_dock_label(),KEY_N,CYAN,true)
	elif not practice:
		_text(x+212,y+85,"NO CLEAR",ICE)
	var stunt := _stunt_debrief()
	_text(x+10,y+97,stunt if not stunt.is_empty() else _short_title(_debrief(r,n),47),
		CYAN if not stunt.is_empty() else (LEMON if not home or n<2 else ICE))
	if practice:
		var key_label: String = ui.face_caption(JOY_BUTTON_X) if ui.pad_prompt else "B"
		var leg: String = str(ui.rescue_practice_leg()+1)
		if next_dock:
			_button(x+10,y+110,286,key_label+" PRACTICE LEG "+leg+" / UNRANKED",KEY_B,CYAN,true)
		else:
			_button(x+204,y+79,92,key_label+" DRILL "+leg,KEY_B,CYAN,true)

func _draw_soft_deck_meter(worst: float) -> void:
	var target: float = ui.SOFT_DECK_SLAM
	_ribbon(412,35,216,16,INK)
	var result: String = ui.soft_deck_outcome()
	if result.is_empty():
		_text(423,39,"HALFWAY SLAM %.2f / %.2f"%[worst,target],CYAN if worst<=target else LEMON)
	else:
		var next: String = ui.outer_return_hint()
		if next.begins_with("RETURN SET"):
			next = "BRACE + TRIM / SUPPORT %d/%d"%[int(ui.return_passage_distance),int(ui.RETURN_PASSAGE_TARGET)]
		_text(423,39,next if not next.is_empty() else result,
			LEMON if next.begins_with("RETURN") or (next.is_empty() and result!="SOFT SPLIT CLEARED") else CYAN)
