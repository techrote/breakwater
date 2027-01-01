extends Node2D
const Course := preload("res://scripts/inlet/crossing.gd")
const Backdrop := preload("res://scripts/inlet/coast.gd")
const BoatArt := preload("res://scripts/inlet/launch_art.gd")
const PhysicalThrow := preload("res://scripts/inlet/physical_throw.gd")
const Water := preload("res://scripts/inlet/surf.gd")
const OutboardGibs := preload("res://scripts/inlet/outboard_gibs.gd")
const HUD := preload("res://scripts/inlet/hud.gd")
const UnderkeelSurvey := preload("res://scripts/inlet/underkeel_survey.gd")
const Hazard := preload("res://scripts/inlet/hazards.gd")
const CargoJob := preload("res://scripts/inlet/cargo_job.gd")
const FumeWing := preload("res://scripts/inlet/fume_wing.gd")
const CinderSample := preload("res://scripts/inlet/cinder_sample.gd")
const HeroicLedger := preload("res://scripts/heroic_ledger.gd")
const InterceptJob := preload("res://scripts/inlet/intercept_job.gd")
const Sluice := preload("res://scripts/inlet/black_sluice.gd")
var sluice_run := false
var sluice: Sluice
var _sluice_return := Vector2i.ZERO
const SURVEY_LATCH_KEYS := [KEY_W,KEY_A,KEY_S,KEY_D,KEY_SPACE,KEY_CTRL,KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]
var survey_tap_helm := false
var _survey_held: Dictionary = {}
const DEEP_FIRST_BURN_TICKS := 15
const DEEP_SECOND_BURN_TICKS := 48
var _survey_dive_ticks := 0
var _pad_survey_dive := false
const SURVEY_MARKS := [232.0,256.0]
const SURVEY_EXIT_LIMIT := 485.0
const DEEP_MARKS := [532.0,552.0]
const DEEP_EXIT_LIMIT := 770.0
const DEEP_DIVE_BUOY := 365.0
const DEEP_RETAKE_BERTH := 205.0
const DEEP_RETAKE_DIVE := 400.0
const DEEP_RETAKE_ESCAPE := 1100.0
var deep_retake_used := false
var deep_retake_armed := false
var deep_retake_burns := 0
const SURVEY_DIVE_BUOY := 155.0
const Sea := preload("res://scripts/inlet/swell.gd")
const Hull := preload("res://scripts/inlet/hull.gd")
const Track := preload("res://scripts/inlet/helm.gd")
const PER_SECTOR := 6
# A navigation light reading the existing Palm Cut wave, not a trigger.
const PALM_BELL_X := 1030.0
const PALM_READ_FROM := 790.0
const PALM_READ_TO := 1140.0
const PALM_LANDING_X := 1565.0
var _palm_jump_pending := false
var _palm_jump_dry := false
var _palm_jump_landed := false
var null_trial_run := false
const THREAD_CORRIDORS := [Vector2(530, 820), Vector2(3090, 3500)]
var palm_trial_run := false
const SafeConfig := preload("res://scripts/inlet/safe_config.gd")
const OPTIONS := "user://breakwater-options.cfg"
const SLOT := "user://inlet-times.cfg"
var sound := preload("res://scripts/inlet/sound.gd").new()
var hud: HUD
var coast: Backdrop
var back: Water
var spray: Water
var outboard_gibs: OutboardGibs
# Editor/debug builds default on. Release exports and production-tagged
# portable distributions start off until the player explicitly opts in.
var show_outboard_gibs := OS.is_debug_build() and not FileAccess.file_exists("res://breakwater-release-defaults.flag") and not OS.get_cmdline_user_args().has("--production-defaults")
var _saved_gibs: Variant = null
var salvage: PhysicalThrow
var precision_throttle := false
var look_astern := false
var _throw_input := 0
var _throw_aim := Vector2.ZERO
var run: Course
var route := 0
var boat := 0
var mode := 3
var menu := true
var frozen := false
var assist := false
var careful_cruise := false
var practice_run := false
var sandbox_torque := false
var sandbox_recharge := false
var sandbox_duration := false
var sandbox_dive := false
var sandbox_run := false
var outer_bar_run := false
const SOFT_DECK_SLAM := 1.50
var _soft_deck_split := ""
const RETURN_PASSAGE_TARGET := 180.0
var return_passage_distance := 0.0
var _return_passage_highwater := 0.0
const STILL_MOOR_ROUTE := 5
const MOOR_SPEED := 48.0
const MOOR_ARRIVAL_SPEED := 60.0
const MOOR_HOLD := 24
const MOOR_RELAY_BEGIN := 920.0
const MOOR_RELAY_END := 1055.0
const MOOR_RELAY_HOLD := 30
const MOOR_OVERRUN_LIMIT := 260.0
var moor_wash_tick := -1
var moor_rebank_tick := -1
var moor_wash_failed := false
const CrewSling := preload("res://scripts/inlet/crew_sling.gd")
var sling_run := false
var stern_sling_run := false
var sling: CrewSling
var _sling_return_boat := 0
var still_mooring_run := false
var cinder_sample_run := false
var cinder_sample: CinderSample
var _sample_return_boat := 0

func _begin_cinder_sample() -> void:
	_sample_return_boat = boat
	boat = 0
	pilot = ""
	practice_run = false
	cinder_sample_run = true
	_build(false)
var moor_dwell := 0
var moor_relay_dwell := 0
var moor_relay_tick := -1
var moor_relay_speed := -1.0
var moor_bank_tick := -1
var moor_bank_speed := -1.0
var moor_arrival_speed := -1.0
var _moor_return_boat := 0
const CAPE_RESERVE_ROUTE := 14
const CAPE_RESERVE_OPEN := 900.0
const CAPE_RESERVE_CLOSE := 1500.0
const CAPE_RESERVE_TICKS := 1170
var cape_reserve_run := false
var cape_reserve_ignition_x := -1.0
const CapeBeacon := preload("res://scripts/inlet/cape_beacon.gd")
var cape_beacon: CapeBeacon
var _cape_return_boat := 0
var heavy_crew_run := false
var heavy_lee_rehearsal := false
var _bar_return_route := 0
var _bar_return_boat := 0
var fume_wing_run := false
var fume_wing: FumeWing
var heroic_run := false
var heroic_dual_run := false
var heroic_ledger: HeroicLedger
var _heroic_boost_count := 0
var _heroic_ignition := -1
var _heroic_gull_rids: Dictionary = {}
const HEROIC_RESERVE_GULL := 3
const HEROIC_RESERVE_TRIM := 2440.0
const HEROIC_RESERVE_JET := 2530.0
const HEROIC_RESERVE_RELEASE := 2610.0
const HEROIC_RESERVE_END := 2780.0
const HEROIC_DUAL_TRIM := 2520.0
const HEROIC_DUAL_JET := 2610.0
const HEROIC_DUAL_RELEASE := 2690.0

func heroic_reserve_ready() -> bool:
	if not heroic_run or not is_instance_valid(run) or not run.done.is_empty(): return false
	var score := heroic_ledger.snapshot()
	return int(score.base)==(HeroicLedger.SWAT_POINTS if heroic_dual_run else 0) and not bool(score.pending) and int(score.failures)==0 and run.crew.aboard()==run.crew.total()
var intercept_run := false
var intercept_job: InterceptJob
var _intercept_return := Vector2i.ZERO
var cargo_run := false
var twin_freight_run := false
var twin_freight_first: CargoJob
var twin_freight_second: CargoJob
var lee_tow := false
var cargo_job: CargoJob
var _want_cargo := false
var _cargo_return := Vector2i.ZERO
var dive_survey_run := false
var deep_survey_run := false
var dive_survey_leg := 0
var _survey_failure_cause := ""
var dive_survey: UnderkeelSurvey
var _survey_return_route := 0
var _survey_return_boat := 0

func sandbox_enabled() -> bool:
	return sandbox_torque or sandbox_recharge or sandbox_duration or sandbox_dive
var practice_slot := 0
var _reference_splits: Array = []
var muted := false
var pilot := ""
var demo_run := false
var zoomed := false
var water_effects := true
var show_help := false
var show_stunt_board := false
var stunt_cursor := 0
var _stunt_page_selection := {} # Session-only selection per visited page.
var show_stunt_log := false
var _stunt_debriefs := {} # Last real terminal debrief per actual job; never persisted.
var _stunt_previous_debriefs := {} # One prior terminal attempt per actual job, never a best/rank.
var _last_debriefed_run_id := 0
var _stunt_return := Vector2i(-1,-1)
# Only a dispatched job retry can require a fresh neutral helm.
var stunt_retry_helm_wait := false
# Names, berths and one genuine decision per existing unranked job.
const STUNT_BOARD := [
	["HEROIC", "FOWL PLAY", "Jet at amber and swat the gull.", "Miss the first? Try the reserve gull."],
	["FUME WING", "FUME BANK", "Hold brace for rescue, or go loose.", "Swat, land, then jet or tow a rider."],
	["CAPE RESERVE", "BLACK CAPE", "One jet toward the air beacon.", "Miss the jump? Recover a float."],
	["BLACK SLUICE", "LOST MOORING", "Jet to dive beneath the gate.", "Late dive? Stand off and call the lock."],
	["OUTER BAR", "SQUALL LINE", "Trim and brace through the return.", "A rider overboard can still be towed."],
	["HEAVY CREW", "SQUALL LINE", "Four riders, a longer stock barge.", "Brace early. Bring all four home."],
	["STILL MOORING", "STILL REACH", "Optional white relay, then amber berth.", "Overrun? Reverse before the far float."],
	["CREW SLING", "STILL REACH", "Match speed with the floating vest.", "Brace to secure it; manage the tow."],
	["CARGO RECOVERY", "STILL REACH", "Secure the crate at low speed.", "Keep the tow intact to the berth."],
	["LEE TOW", "STILL REACH", "Take exposed cargo into shelter.", "Recover a parted line before home."],
	["UNDERKEEL", "STILL REACH", "Dive through both survey marks.", "Surface under control."],
	["DEEP SURVEY", "STILL REACH", "Survey the second submerged leg.", "Recover and use the retake if needed."],
	["CINDER SAMPLE", "CINDER FERRY", "Let the real drop hit the sea.", "Reverse and secure it with the net."],
	["FUME RELAY", "FUME BANK", "Catch the drifting sample.", "Use the stern net on the return."],
	["FOWL INTERCEPT", "FOWL PLAY", "Meet the gull with the bow.", "Read the approach and trim early."],
	["LEE DRILL", "SQUALL LINE", "Four aboard at the sheltered leg.", "Ease power and brace; then go home."],
	["BELL TRIAL", "PALM CUT", "One jet on the rising amber face.", "Land braced and bring both home."],
	["CARRIER THREAD", "NULL CHANNEL", "Release brace between purple and blue.", "Both home / at most one live tractor lock."]
]

const STUNT_PAGE_SIZE := 8

func stunt_page() -> int:
	return int(stunt_cursor / STUNT_PAGE_SIZE)

func stunt_pages() -> int:
	return ceili(float(STUNT_BOARD.size()) / STUNT_PAGE_SIZE)

func _shift_stunt_page(delta: int) -> void:
	var previous := stunt_page()
	_stunt_page_selection[previous] = stunt_cursor % STUNT_PAGE_SIZE
	var next := posmod(previous + delta, stunt_pages())
	var slot: int = _stunt_page_selection.get(next, stunt_cursor % STUNT_PAGE_SIZE)
	stunt_cursor = mini(next * STUNT_PAGE_SIZE + slot, STUNT_BOARD.size()-1)
	# Do not resolve a second pointer event against a previous-page card.
	hud.targets.clear()

func _shift_stunt_row(delta: int) -> void:
	var first := stunt_page() * STUNT_PAGE_SIZE
	var count := mini(STUNT_PAGE_SIZE,STUNT_BOARD.size()-first)
	stunt_cursor = first + posmod(stunt_cursor-first+delta,count)

func _shift_stunt_column() -> void:
	var index := stunt_cursor ^ 1
	if index < STUNT_BOARD.size():
		stunt_cursor = index

func stunt_dispatched() -> bool:
	return _stunt_return.x>=0

# Result-card N can continue into a different real job (Cargo -> Lee Tow,
# Underkeel -> Deep Survey, etc.). Classify the actual active course rather
# than its original dispatch cursor; same-card variants remain labeled.
func active_dispatch_job() -> int:
	if not stunt_dispatched() or menu: return -1
	if heroic_run: return 0
	if fume_wing_run: return 1
	if cape_reserve_run: return 2
	if sluice_run: return 3
	if outer_bar_run:
		return 15 if heavy_lee_rehearsal else (5 if heavy_crew_run else 4)
	if still_mooring_run: return 6
	if sling_run: return 7
	if cargo_run: return 9 if lee_tow else 8
	if dive_survey_run: return 11 if deep_survey_run else 10
	if cinder_sample_run: return 13 if route==Hazard.FUME_BANK else 12
	if intercept_run: return 14
	if palm_trial_run: return 16
	if null_trial_run: return 17
	return -1

func stunt_debrief(index: int) -> Dictionary:
	return _stunt_debriefs.get(index,{}).duplicate(true)

func stunt_previous_debrief(index: int) -> Dictionary:
	return _stunt_previous_debriefs.get(index,{}).duplicate(true)

func stunt_debrief_count() -> int:
	return _stunt_debriefs.size()

# Existing mission result logic supplies specialty labels; a plain HOME is
# deliberately not promoted to a stunt success. Held means actually seated,
# not a claimed rescued total. Record only native terminal _end() events.
func _capture_stunt_debrief() -> void:
	var index := active_dispatch_job()
	if index<0 or not is_instance_valid(run) or not run.launched or run.done.is_empty() or demo_run: return
	var run_id:=run.get_instance_id()
	if _last_debriefed_run_id==run_id: return
	var label: String = run.done
	match index:
		0:
			var score: Dictionary = heroic_ledger.snapshot()
			var doubled := int(score.multiplier)==2
			if heroic_dual_run:
				label="DOUBLE FLIGHT" if int(score.base)==200 and doubled else "DOUBLE %d/2 LANDED"%int(score.base/100)
			else:
				label="SINGLE HEROIC X2" if doubled else ("SINGLE CREW HOME" if run.done=="HOME" and run.crew.aboard()==run.crew.total() else "SINGLE CHAOS")
		1: label=fume_wing.result(run)
		2:
			var beacon:=cape_beacon_summary()
			label="SURFACE RESCUE" if beacon in ["RESCUE FLOAT DELIVERED","SPARE FLOAT DELIVERED"] else cape_reserve_result()
		4,5,15:
			if outer_sling_home(): label="SLING RESCUE"
		6: label=still_mooring_result()
		7: label=("STERN / " if stern_sling_run else "BOW / ")+(sling.outcome if not sling.outcome.is_empty() else run.done)
		8:
			if twin_freight_run: label="TWIN / "+run.done
		12,13: label=cinder_sample.result(run)
		16: label=palm_trial_result()
		17: label=null_trial_result()
	if _stunt_debriefs.has(index):
		_stunt_previous_debriefs[index]=_stunt_debriefs[index].duplicate(true)
	_stunt_debriefs[index]={"label":label if not label.is_empty() else run.done,"native":run.done,"held":run.crew.aboard(),"total":run.crew.total(),"ticks":run.tick}
	_last_debriefed_run_id=run_id

func _launch_stunt_board_job(index: int) -> void:
	if not menu or not show_stunt_board or index<0 or index>=STUNT_BOARD.size(): return
	stunt_cursor = index
	_stunt_return = Vector2i(route,boat)
	show_stunt_board = false
	hud.targets.clear()
	show_help = false
	_pad_motion = Vector3.ZERO
	_pad_buttons.erase(JOY_BUTTON_LEFT_SHOULDER)
	_pad_buttons.erase(JOY_BUTTON_RIGHT_SHOULDER)
	match index:
		0: _begin_intercept(true)
		1: _begin_intercept(false,true)
		2:
			route = CAPE_RESERVE_ROUTE
			_begin_cape_reserve()
		3: _begin_sluice()
		4: _begin_outer_bar()
		5: _begin_outer_bar(true)
		6:
			route = STILL_MOOR_ROUTE
			_begin_still_mooring()
		7:
			route = STILL_MOOR_ROUTE
			_begin_sling()
		8: _begin_cargo()
		9: _begin_cargo(true)
		10: _begin_dive_survey()
		11: _begin_dive_survey(true)
		12:
			route = Hazard.CINDER_FERRY
			_begin_cinder_sample()
		13:
			route = Hazard.FUME_BANK
			_begin_cinder_sample()
		14: _begin_intercept()
		15: _begin_outer_bar(true,true)
		16: _begin_palm_trial()
		17: _begin_null_trial()

var timer := 0.0
var records := ConfigFile.new()
var _old_size := Vector2i.ZERO
var _old_mode: Window.ContentScaleMode
var _old_aspect: Window.ContentScaleAspect
var _clock := 0.0
var _x := 0.0
var _y := 0.0
var _zoom := 1.0
var _shake := 0.0
var _bg: CanvasLayer
var _last_theme := -1
var _record := false
var _quick := false
var _path := ""
var _file: FileAccess
var _last_write := 0
var _finish_wait := 0.0
var result_inspect := false
var _camera_ready := false
var _started := 0
var _active_us := 0
var _active_anchor := -1
var _ticks := 0
var _micros := 0

var pad_device := -1
var pad_swap_shoulders := false
var toggle_brace := false
var _brace_latched := false
var pad_prompt := false
var pad_prompt_device_name := ""
var _pad_motion := Vector3.ZERO # left stick X, forward trigger, reverse trigger
var _pad_buttons := {}
var _pad_precision_live := false
var _pad_astern_live := false
var _pad_stunt_reverse_guard := false

const AUDIO_QUIT_DRAIN_SECONDS := 0.35
var _quitting := false
var _old_auto_accept_quit := true

func _ready() -> void:
	_old_auto_accept_quit = get_tree().auto_accept_quit
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(_request_quit)
	Input.joy_connection_changed.connect(_pad_connection)
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(sound)
	var win := get_window()
	_old_size = win.content_scale_size
	_old_mode = win.content_scale_mode
	_old_aspect = win.content_scale_aspect
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	win.content_scale_size = Vector2i(640,360)
	win.title = "PixelBoats  /  BREAKWATER"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bg = CanvasLayer.new()
	_bg.layer = -8
	add_child(_bg)
	var top := CanvasLayer.new()
	top.layer = 12
	add_child(top)
	hud = HUD.new()
	hud.ui = self
	top.add_child(hud)
	SafeConfig.load_config(SLOT,records)
	_load_options()
	for arg in OS.get_cmdline_user_args():
		var val := arg.get_slice("=",1)
		match arg.get_slice("=",0):
			"--course": route = clampi(val.to_int(),0,Sea.NAMES.size()-1)
			"--launch": boat = clampi(val.to_int(),0,2)
			"--helm": mode = clampi(val.to_int(),0,3)
			"--demo":
				if val in ["full","care"]: pilot = val
			"--capture": _record = true
			"--quick": _quick = true
			"--mute": muted = true
			"--flat-water": water_effects = false
			"--no-outboard-gibs": show_outboard_gibs = false
			"--outboard-gibs": show_outboard_gibs = true
	sound.set_muted(muted)
	_build(pilot=="" and not _quick)

func _load_options() -> void:
	var opts := ConfigFile.new()
	if SafeConfig.load_config(OPTIONS,opts)!=OK: return
	water_effects = _option_bool(opts,"display","water",true)
	zoomed = _option_bool(opts,"display","close_camera",false)
	if opts.has_section_key("display","outboard_gibs"):
		var saved_gibs: Variant = opts.get_value("display","outboard_gibs")
		if saved_gibs is bool:
			_saved_gibs = saved_gibs
			show_outboard_gibs = saved_gibs
	muted = _option_bool(opts,"audio","muted",false)
	var swap: Variant = opts.get_value("controller","swap_shoulders",false)
	pad_swap_shoulders = swap is bool and swap
	var brace_mode: Variant = opts.get_value("controller","toggle_brace",false)
	toggle_brace = brace_mode is bool and brace_mode

# A readable ConfigFile is not proof that an individual preference is valid.
# Treat malformed values as missing; never rewrite a profile merely by reading it.
func _option_bool(opts: ConfigFile, section: String, key: String, fallback: bool) -> bool:
	var value: Variant = opts.get_value(section,key,fallback)
	return value if value is bool else fallback

func _save_options() -> void:
	var opts := ConfigFile.new()
	opts.set_value("display","water",water_effects)
	opts.set_value("display","close_camera",zoomed)
	if _saved_gibs is bool: opts.set_value("display","outboard_gibs",_saved_gibs)
	opts.set_value("audio","muted",muted)
	opts.set_value("controller","swap_shoulders",pad_swap_shoulders)
	opts.set_value("controller","toggle_brace",toggle_brace)
	if SafeConfig.save_config(OPTIONS,opts)!=OK: push_warning("Play options could not be saved.")

func _exit_tree() -> void:
	get_tree().auto_accept_quit = _old_auto_accept_quit
	get_tree().paused = false
	get_viewport().canvas_transform = Transform2D.IDENTITY
	get_window().content_scale_size = _old_size
	get_window().content_scale_mode = _old_mode
	get_window().content_scale_aspect = _old_aspect
	get_window().title = str(ProjectSettings.get_setting("application/config/name"))
	_close()

func _close() -> void:
	if _file:
		_file.close()
		_file = null

func _begin_null_trial() -> void:
	route = Hazard.NULL_CHANNEL
	boat = 2
	pilot = ""
	practice_run = false
	null_trial_run = true
	_build(false)

func null_trial_hint() -> String:
	if not null_trial_run or menu or frozen or not run.launched or not run.done.is_empty(): return ""
	var x: float = run.hull.position.x
	for span: Vector2 in THREAD_CORRIDORS:
		if x > span.x and x < span.y: return "RELEASE BRACE"
	return "KEEP BRACE"

func null_trial_result() -> String:
	if not null_trial_run or run.done.is_empty(): return ""
	if run.done!="HOME": return run.done
	if run.first_loss_tick>=0 or run.crew.aboard()!=run.crew.total(): return "CREW NOT INTACT"
	if 0 in run.hazards.wrecks or 3 in run.hazards.wrecks: return "CARRIER DISABLED"
	if not run.hazards.fired.any(func(mark: Vector2i) -> bool: return mark.x==0) or not run.hazards.fired.any(func(mark: Vector2i) -> bool: return mark.x==3): return "CARRIER MISSED"
	if run.hazards.captures>1: return "LOCK BUDGET EXCEEDED"
	return "THREAD CLEARED"

func _begin_palm_trial() -> void:
	route = 0
	boat = 0
	pilot = ""
	practice_run = false
	palm_trial_run = true
	_build(false)

func palm_trial_result() -> String:
	if not palm_trial_run or run.done.is_empty(): return ""
	if run.done!="HOME": return run.done
	if run.first_loss_tick>=0 or run.crew.aboard()!=run.crew.total(): return "CREW NOT INTACT"
	if run.hull.stern_boost_count==0: return "JET NOT USED"
	if run.hull.stern_boost_count!=1: return "EXTRA BURN"
	if not _palm_jump_landed: return "BELL LANDING MISSED"
	return "BELL TRIAL CLEARED"

func _begin_outer_bar(heavy := false, rehearsal := false) -> void:
	_bar_return_route = route
	_bar_return_boat = boat
	route = 2
	boat = 3
	pilot = ""
	practice_run = false
	outer_bar_run = true
	heavy_crew_run = heavy
	heavy_lee_rehearsal = heavy and rehearsal
	_build(false)

func _begin_sling() -> void:
	_sling_return_boat = boat
	boat = 2
	pilot = ""
	practice_run = false
	sling_run = true
	stern_sling_run = false
	_build(false)

func _begin_cape_reserve() -> void:
	_cape_return_boat = boat
	boat = 2
	pilot = ""
	practice_run = false
	cape_reserve_run = true
	_build(false)

func cape_reserve_result() -> String:
	if not cape_reserve_run or run.done.is_empty(): return ""
	if run.done!="HOME": return run.done
	if run.crew.aboard()!=run.crew.total():
		return "CREW TOWED HOME" if is_instance_valid(sling) and sling.outcome=="RIDER BROUGHT HOME" else "CREW SHORT"
	if run.hull.stern_boost_count==0: return "JET NOT USED"
	if run.hull.stern_boost_count>1: return "EXTRA BURN"
	if cape_reserve_ignition_x<CAPE_RESERVE_OPEN: return "JET FIRED TOO EARLY"
	if cape_reserve_ignition_x>CAPE_RESERVE_CLOSE: return "JET FIRED TOO LATE"
	if run.tick>CAPE_RESERVE_TICKS: return "OUTSIDE TIME"
	return "RESERVE CLEARED"

func cape_beacon_summary() -> String:
	if not is_instance_valid(cape_beacon): return ""
	if is_instance_valid(sling) and sling.outcome=="RIDER BROUGHT HOME":
		return "AIR BEACON + RIDER TOWED" if cape_beacon.bank_tick>=0 else "1 SEATED / 1 TOWED"
	if cape_beacon.recovery_tick>=0:
		if run.done=="HOME" and run.crew.aboard()==2:
			return "SPARE FLOAT DELIVERED" if cape_beacon.spare_recovered else "RESCUE FLOAT DELIVERED"
		return "FLOAT / RESCUE NOT BANKED"
	if run.done=="HOME" and run.crew.aboard()==2 and cape_beacon.bank_tick>=0: return "AIR BEACON DELIVERED"
	if cape_beacon.air_miss_tick>=0: return "LANDING AND FLOATS MISSED"
	if cape_beacon.pickup_tick>=0: return "BEACON / RESCUE NOT BANKED"
	return "AIR BEACON MISSED"

func cape_reserve_cue() -> String:
	if is_instance_valid(sling) and sling.rider!=null: return sling.cue()
	var count: int = run.hull.stern_boost_count
	var x: float = run.hull.position.x
	if is_instance_valid(cape_beacon) and run.crew.aboard()==2:
		var recovery_cue:=cape_beacon.recovery_cue(run)
		if not recovery_cue.is_empty(): return recovery_cue
	if count>1: return "EXTRA BURN / STILL GET HOME"
	if count==1:
		if cape_reserve_ignition_x<CAPE_RESERVE_OPEN: return "EARLY BURN / STILL GET HOME"
		if cape_reserve_ignition_x>CAPE_RESERVE_CLOSE: return "LATE BURN / STILL GET HOME"
		if is_instance_valid(cape_beacon):
			if cape_beacon.bank_tick>=0: return "BEACON BANKED / BOTH HOME"
			if cape_beacon.pickup_tick>=0: return "BEACON CAUGHT / LAND BRACED"
			if x<CapeBeacon.POSITION.x+65.0: return "REACH THE AIR BEACON"
		return "BURN USED / BRACE HOME"
	if x<CAPE_RESERVE_OPEN: return "SAVE JET / WAIT FOR MINT BUOY"
	if x>CAPE_RESERVE_CLOSE: return "MISSED WINDOW / GET HOME"
	return "ONE BURN NOW / "+_palm_boost_label()

func _begin_still_mooring() -> void:
	_moor_return_boat = boat
	boat = 2
	pilot = ""
	practice_run = false
	still_mooring_run = true
	_build(false)

func still_mooring_bounds() -> Vector2:
	return Vector2(run.sea.finish-205.0,run.sea.finish-72.0)

func _still_mooring_home_gate() -> bool:
	# Normal reverse thrust has to take the same hull back. No restart,
	# teleport, forced input or modification of the hull's speed.
	if run.crew.aboard()!=run.crew.total(): return true
	var speed := absf(run.hull.linear_velocity.x)
	if moor_wash_tick<0:
		if moor_bank_tick>=0 and speed<=MOOR_ARRIVAL_SPEED: return true
		moor_wash_tick = run.tick
		moor_dwell = 0
		return false
	if moor_rebank_tick>=0 and speed<=MOOR_ARRIVAL_SPEED: return true
	if run.hull.position.x>=run.sea.finish+MOOR_OVERRUN_LIMIT or moor_rebank_tick>=0:
		moor_wash_failed = true
		return true
	return false

func still_mooring_relay_delivered() -> bool:
	return still_mooring_run and moor_relay_tick>=0 and still_mooring_result() in ["MOORING CLEARED","ASTERN RECOVERY CLEARED"]

func _step_mooring_relay() -> void:
	# An independent optional berth: the same stock native hull must actually
	# remain supported and slow through a sustained braced stop.
	if moor_relay_tick>=0: return
	var hull: RigidBody2D = run.hull
	var x := hull.position.x
	var speed := absf(hull.linear_velocity.x)
	var settled: bool = run.launched and x>=MOOR_RELAY_BEGIN and x<=MOOR_RELAY_END and speed<=MOOR_SPEED and hull.get("wet")>=0.22 and hull.get("stern_supported") and run.braced and run.crew.aboard()==run.crew.total()
	moor_relay_dwell = moor_relay_dwell+1 if settled else 0
	if moor_relay_dwell>=MOOR_RELAY_HOLD:
		moor_relay_tick = run.tick
		moor_relay_speed = speed
		sound.cue("gate",0.75)
		run.say("RELAY BANKED / FINAL BERTH AHEAD",1.2)

func still_mooring_cue() -> String:
	var position_x: float = run.hull.position.x
	if moor_relay_tick<0 and position_x>=MOOR_RELAY_BEGIN-360.0 and position_x<=MOOR_RELAY_END:
		if position_x<MOOR_RELAY_BEGIN: return "OPTIONAL RELAY / EASE AT WHITE FLOATS"
		if absf(run.hull.linear_velocity.x)>MOOR_SPEED: return "OPTIONAL RELAY / SLOW TO %d"%int(MOOR_SPEED)
		if not run.braced or not run.hull.stern_supported or run.hull.wet<0.22: return "OPTIONAL RELAY / BRACE AND SETTLE"
		return "OPTIONAL RELAY / STEADY %02d/%02d"%[moor_relay_dwell,MOOR_RELAY_HOLD]
	if moor_wash_tick>=0 and moor_rebank_tick<0 and run.hull.position.x>still_mooring_bounds().y:
		return "OVERRUN / ASTERN TO BERTH"
	if moor_rebank_tick>=0 or (moor_wash_tick<0 and moor_bank_tick>=0): return "EASE HOME / %d MAX"%int(MOOR_ARRIVAL_SPEED)
	var b := still_mooring_bounds()
	var x: float = run.hull.position.x
	if x<b.x: return "EASE BEFORE AMBER"
	if x>b.y: return "MISSED / REVERSE INTO BERTH"
	if absf(run.hull.linear_velocity.x)>MOOR_SPEED: return "SLOW TO %d OR LESS"%int(MOOR_SPEED)
	if run.hull.wet<0.22: return "SETTLE THE HULL"
	return "STEADY %02d/%02d"%[moor_dwell,MOOR_HOLD]

func still_mooring_result() -> String:
	if run.done!="HOME": return run.done
	if run.crew.aboard()!=run.crew.total(): return "CREW SHORT"
	if moor_wash_failed:
		if moor_rebank_tick>=0 or moor_bank_tick>=0: return "DOCK TOO FAST"
		return "SLOW ZONE MISSED"
	if moor_rebank_tick>=0: return "ASTERN RECOVERY CLEARED"
	if moor_bank_tick<0: return "SLOW ZONE MISSED"
	return "DOCK TOO FAST" if moor_arrival_speed>MOOR_ARRIVAL_SPEED else "MOORING CLEARED"

func _step_still_mooring() -> void:
	if not still_mooring_run: return
	if not run.done.is_empty():
		run.stars = 0
		if moor_arrival_speed<0.0: moor_arrival_speed = absf(run.hull.linear_velocity.x)
	else:
		_step_mooring_relay()
	if moor_rebank_tick>=0 or (moor_wash_tick<0 and moor_bank_tick>=0): return
	var b := still_mooring_bounds()
	var x: float = run.hull.position.x
	var settled: bool = run.launched and x>=b.x and x<=b.y and absf(run.hull.linear_velocity.x)<=MOOR_SPEED and run.hull.wet>=0.22 and run.crew.aboard()==run.crew.total()
	moor_dwell = moor_dwell+1 if settled else 0
	if moor_dwell>=MOOR_HOLD:
		if moor_wash_tick>=0: moor_rebank_tick = run.tick
		else: moor_bank_tick = run.tick
		moor_bank_speed = absf(run.hull.linear_velocity.x)
		sound.cue("gate",0.75)

func soft_deck_enabled() -> bool:
	return outer_bar_run and not heavy_crew_run and not menu and not demo_run

func soft_deck_outcome() -> String:
	if not soft_deck_enabled(): return ""
	if not _soft_deck_split.is_empty(): return _soft_deck_split
	return "RUN ENDED BEFORE SPLIT" if not run.done.is_empty() else ""

func _step_soft_deck() -> void:
	if not soft_deck_enabled() or not _soft_deck_split.is_empty() or run.split<2: return
	if run.crew.aboard() != run.crew.total(): _soft_deck_split = "CREW SHORT AT HALFWAY"
	elif run.worst > SOFT_DECK_SLAM: _soft_deck_split = "PEAK SLAM ABOVE TARGET"
	else: _soft_deck_split = "SOFT SPLIT CLEARED"

func _leave_outer_bar() -> void:
	if not outer_bar_run: return
	route = _bar_return_route
	boat = _bar_return_boat
	outer_bar_run = false
	heavy_crew_run = false
	heavy_lee_rehearsal = false

func _begin_fume_wing() -> void:
	if not menu or route!=Hazard.FUME_BANK: return
	_begin_intercept(false,true)

func _begin_intercept(heroic := false, wing := false) -> void:
	heroic_run = heroic
	heroic_dual_run = false
	fume_wing_run = wing
	_intercept_return = Vector2i(route,boat)
	intercept_run = true
	route = Hazard.FUME_BANK if wing else 3
	boat = 0 if wing else 2
	pilot = ""
	practice_run = false
	_build(false)

func _leave_intercept() -> void:
	if not intercept_run: return
	route = _intercept_return.x
	boat = _intercept_return.y
	intercept_run = false
	fume_wing_run = false
	fume_wing = null
	heroic_run = false
	heroic_dual_run = false
	heroic_ledger = null
	intercept_job = null
	queue_redraw()

func _step_heroic() -> void:
	if heroic_ledger == null or not run.launched: return
	var hull := run.hull
	if hull.stern_boost_count > _heroic_boost_count:
		_heroic_boost_count = hull.stern_boost_count
		_heroic_ignition = run.tick
	# Each opportunity must match the original native actor, not another
	# gull, proximity, a visual gate, or an already-banked stunt.
	for row: Dictionary in run.hazards.targets():
		var id := int(row.id)
		if id in [InterceptJob.TARGET_ID,HEROIC_RESERVE_GULL] and not _heroic_gull_rids.has(id):
			_heroic_gull_rids[id] = row.body.get_rid()
	var contact: Dictionary = run.hazards.last_bow_swat
	var swat := {}
	if not contact.is_empty() and int(contact.tick)==run.tick and not hull.stern_supported:
		var id := int(contact.id)
		var counts := id==InterceptJob.TARGET_ID or (id==HEROIC_RESERVE_GULL and heroic_reserve_ready() and (not heroic_dual_run or _heroic_boost_count>=2))
		var expected: RID = _heroic_gull_rids.get(id,RID())
		if counts and expected.is_valid() and contact.rid==expected:
			swat = {"id":id, "tick":run.tick, "ignition_tick":_heroic_ignition, "air_time":hull.air_time, "wet":hull.wet}
	var lost: Array[int] = []
	for i in run.crew.total():
		if run.crew._riders[i].seat == null: lost.append(i)
	var previous := heroic_ledger.snapshot()
	heroic_ledger.step({"tick":run.tick, "lab":sandbox_run or hull.helm.sandbox_torque or hull.sandbox_recharge or hull.sandbox_duration or hull.sandbox_dive,
		"bow_swat":swat, "loss_ids":lost, "stern_supported":hull.stern_supported and hull.wet >= 0.12,
		"upright":absf(wrapf(hull.rotation,-PI,PI)) < 0.45, "braced":run.braced,
		"vx":hull.linear_velocity.x, "x":hull.position.x, "wet":hull.wet})
	var score := heroic_ledger.snapshot()
	if int(score.base) > int(previous.base):
		run.say("FIRST BANKED / SECOND GULL AHEAD" if heroic_dual_run and int(score.base)==HeroicLedger.SWAT_POINTS else "STUNT BANKED / GET BOTH HOME",1.3)
	elif not swat.is_empty() and bool(score.get("pending",false)): run.say("BOW SWAT / LAND BRACED",1.0)
	if run.done != "":
		heroic_ledger.finish(run.done == "HOME", run.crew.aboard() == run.crew.total())
		print("HEROIC ",JSON.stringify(heroic_ledger.snapshot()))
		run.stars = 0

func _step_intercept() -> void:
	if intercept_job == null: return
	var was_hit := intercept_job.swat_tick >= 0
	intercept_job.step(run)
	if not was_hit and intercept_job.swat_tick >= 0: run.say("BOW SWAT",0.9)
	if not intercept_job.outcome.is_empty():
		run.done = intercept_job.outcome
		run.stars = 0

func _begin_cargo(exposed := false) -> void:
	_cargo_return = Vector2i(route,boat)
	route = 5
	boat = 2
	pilot = ""
	practice_run = false
	cargo_run = true
	twin_freight_run = false
	lee_tow = exposed
	_build(false)

func _leave_cargo() -> void:
	if not cargo_run: return
	route = _cargo_return.x
	boat = _cargo_return.y
	cargo_run = false
	twin_freight_run = false
	lee_tow = false

func _begin_sluice() -> void:
	_sluice_return=Vector2i(route,boat)
	route=11
	boat=2
	pilot=""
	practice_run=false
	sluice_run=true
	_build(false)

func _begin_dive_survey(deep := false) -> void:
	_survey_return_route = route
	_survey_return_boat = boat
	route = 5
	boat = 2
	pilot = ""
	practice_run = false
	dive_survey_run = true
	deep_survey_run = deep
	_build(false)

func _leave_dive_survey() -> void:
	if not dive_survey_run: return
	route = _survey_return_route
	boat = _survey_return_boat
	dive_survey_run = false
	deep_survey_run = false
	dive_survey_leg = 0
	dive_survey = null
	queue_redraw()

func dive_survey_marks() -> PackedFloat32Array:
	return PackedFloat32Array(DEEP_MARKS if dive_survey_leg==1 else SURVEY_MARKS)

func dive_survey_progress() -> float:
	if dive_survey == null: return 0.0
	if dive_survey.completed: return 1.0
	var recovering: float = minf(dive_survey.recovery_ticks/15.0,dive_survey.recovery_distance/20.0)
	var leg_progress: float = (dive_survey.mark_count+clampf(recovering,0.0,1.0))/3.0
	return (float(dive_survey_leg)+leg_progress)/2.0 if deep_survey_run else leg_progress

func deep_retake_available() -> bool:
	return not menu and deep_survey_run and dive_survey_leg==1 and not deep_retake_used and run.done=="SURVEY MISSED" and _survey_failure_cause.is_empty() and run.crew.aboard()==run.crew.total() and not result_inspect and _finish_wait<=0.0

func _resume_deep_retake() -> void:
	if not deep_retake_available(): return
	deep_retake_used = true
	deep_retake_armed = false
	deep_retake_burns = run.hull.stern_boost_count
	dive_survey.setup(DEEP_MARKS[0],DEEP_MARKS[1])
	run.done = ""
	run.stars = 0
	run.hull.sync_stern_boost_input(_raw_boost())
	_finish_wait = 0.0
	get_tree().paused = false
	hud.queue_redraw()

func dive_survey_status_text() -> String:
	if dive_survey == null: return ""
	if deep_survey_run and not dive_survey.completed:
		if deep_retake_used and not deep_retake_armed: return "ASTERN TO WHITE RESET BUOY"
		if dive_survey_leg==1 and run.hull.stern_boost_count<(deep_retake_burns+1 if deep_retake_used else 2):
			if not run.hull.stern_boost_ready: return "2/2 / BRACE, WAIT FOR JET"
			var marker := DEEP_RETAKE_DIVE if deep_retake_used else DEEP_DIVE_BUOY
			if run.hull.position.x >= marker-12.0 and run.hull.position.x <= marker+16.0: return "2/2 / DIVE NOW"
			return "2/2 / BEACON BEHIND" if run.hull.position.x>marker+16.0 else "2/2 / DIVE AT DIAMOND"
		return ("1/2 / " if dive_survey_leg==0 else "2/2 / ")+dive_survey.phase_text()
	return dive_survey.phase_text()

func dive_survey_result_text() -> String:
	if not dive_survey_run or run.done.is_empty(): return ""
	return run.done

func dive_survey_miss_hint() -> String:
	if not dive_survey_run or run.done!="SURVEY MISSED" or dive_survey==null: return ""
	if _survey_failure_cause=="CAPSIZED": return "BOAT CAPSIZED"
	if _survey_failure_cause=="TOWED": return "TIME LIMIT / KEEP MOVING"
	var leg := dive_survey_leg+1
	if run.hull.stern_boost_count<leg: return "DIVE %d / JET NEVER FIRED"%leg
	if dive_survey.mark_count==0 and not dive_survey.lost_first_mark.is_empty():
		return "DIVE %d / %s AFTER MARK 1"%[leg,dive_survey.lost_first_mark]
	if dive_survey.mark_count<2: return "DIVE %d / %d OF 2 MARKS"%[leg,dive_survey.mark_count]
	return "DIVE %d / NO UPRIGHT RECOVERY"%leg

func _step_dive_survey() -> void:
	if dive_survey == null or not run.launched: return
	if not run.done.is_empty():
		_survey_failure_cause = run.done
		run.done = "SURVEY MISSED"
		run.stars = 0
		return
	if deep_retake_used and not deep_retake_armed:
		if run.hull.position.x>DEEP_RETAKE_ESCAPE:
			run.done = "SURVEY MISSED"
			run.stars = 0
		elif run.hull.position.x<=DEEP_RETAKE_BERTH and run.hull.stern_supported and run.hull.stern_boost_ready:
			deep_retake_armed = true
			deep_retake_burns = run.hull.stern_boost_count
			sound.cue("gate",0.75)
		return
	var before: int = dive_survey.mark_count
	dive_survey.step(run.hull,run.sea)
	if dive_survey.mark_count > before:
		sound.cue("gate",0.75)
	if dive_survey.completed:
		if deep_survey_run and dive_survey_leg==0:
			dive_survey_leg = 1
			dive_survey.setup(DEEP_MARKS[0],DEEP_MARKS[1])
			return
		run.done = "SURVEY COMPLETE"
	elif run.hull.position.x > (DEEP_EXIT_LIMIT if dive_survey_leg==1 else SURVEY_EXIT_LIMIT):
		run.done = "SURVEY MISSED"
	if not run.done.is_empty():
		run.stars = 0

func palm_bell_active() -> bool:
	return route==0 and not menu and (_ranked_origin() or palm_trial_run) and is_instance_valid(run) and run.done.is_empty()

func _palm_face_ready() -> bool:
	var b := run.hull
	# y increases downwards; sample the shared live sea, not a selected tick.
	return run.braced and b.stern_boost_ready and b.stern_supported \
		and b.rotation >= -0.30 and b.rotation <= 0.07 \
		and run.sea.height(b.position.x+15.0) - run.sea.height(b.position.x-15.0) <= -6.0

func palm_bell_hint() -> String:
	if not palm_bell_active() or frozen or not run.launched: return ""
	var b := run.hull
	if b.position.x < PALM_READ_FROM or b.position.x > PALM_READ_TO: return ""
	if b.stern_boost_time > 0.0 or (b.stern_boost_count > 0 and b.air_time > 0.06):
		return "SETTLE BOW / KEEP BRACE"
	if absf(b.position.x-PALM_BELL_X)<=25.0 and _palm_face_ready() and not _raw_boost():
		return "RISING / TAP "+_palm_boost_label()
	return "AMBER BELL / BRACE THROUGH"

# This optional mark reads the same live jump as the bell. It awards no score
# or time: the normal ranked Palm Cut rescue still decides the medals and PB.
func palm_jump_cleared() -> bool:
	return (_palm_jump_landed and _ranked_origin() and route==0 and not menu
		and run.done=="HOME" and run.crew.aboard()==run.crew.total())

# Optional debrief recognition, not a medal or record condition.
func fume_bow_clear() -> bool:
	return (route==Hazard.FUME_BANK and not menu and _ranked_origin() and is_instance_valid(run)
		and run.done=="HOME" and run.crew.aboard()==run.crew.total()
		and not run.hazards.last_bow_swat.is_empty())

func cinder_clean_pass() -> bool:
	return route==Hazard.CINDER_FERRY and not menu and _ranked_origin() \
		and is_instance_valid(run) and run.hazards!=null and _eligible_for_best() \
		and run.hazards.acid_drops_released>0 and run.hazards.last_acid_contact.is_empty()

func null_thread_available() -> bool:
	return route==Hazard.NULL_CHANNEL and not menu and _ranked_origin() \
		and is_instance_valid(run) and run.hazards!=null

func null_thread_status() -> String:
	if not null_thread_available(): return ""
	var locks: int = run.hazards.captures
	return "THREAD BEAMS / LOCKS %d/1"%locks if locks<=1 else "BONUS MISSED / RESCUE ON"

func null_thread_cleared() -> bool:
	if not null_thread_available() or not _eligible_for_best() or run.hazards.captures>1: return false
	# Both scheduled tractor carriers must have entered the run. The live
	# lock counter counts engagement edges, not contact frames or warnings.
	return run.hazards.fired.any(func(mark: Vector2i) -> bool: return mark.x==0) \
		and run.hazards.fired.any(func(mark: Vector2i) -> bool: return mark.x==3)

func _step_palm_jump(fired_on_face: bool) -> void:
	if not palm_bell_active():
		_palm_jump_pending = false
		return
	var b := run.hull
	if fired_on_face:
		_palm_jump_pending = true
		_palm_jump_dry = false
	if not _palm_jump_pending: return
	if b.position.x>PALM_LANDING_X or not run.braced or run.crew.aboard()!=run.crew.total():
		_palm_jump_pending = false
		return
	if b.air_time>=0.15: _palm_jump_dry = true
	if _palm_jump_dry and b.stern_supported and absf(b.rotation)<0.40:
		_palm_jump_pending = false
		_palm_jump_landed = true
		run.say("BELL JUMP LANDED / GET BOTH HOME",1.6)

func _palm_boost_label() -> String:
	if not pad_prompt: return "SHIFT"
	return "RB" if _pad_shoulder(true)==JOY_BUTTON_RIGHT_SHOULDER else "LB"

func _draw_palm_bell() -> void:
	var b := run.hull
	if absf(b.position.x-PALM_BELL_X)>450.0: return
	var water := Vector2(PALM_BELL_X,run.sea.height(PALM_BELL_X))
	var top := water-Vector2(0,21)
	var metal := Color("1f3037")
	var available := absf(b.position.x-PALM_BELL_X)<=25.0 and _palm_face_ready() and not _raw_boost()
	var amber := Color("ffe099") if available else Color("b38753")
	# A navigational post overlay only. Has no body, timer or progression gate.
	draw_line(water+Vector2(0,3),top,metal,3.0)
	draw_line(top,top+Vector2(0,13),Color("72817e"),1.0)
	draw_colored_polygon(PackedVector2Array([top+Vector2(-5,-1),top+Vector2(0,-6),top+Vector2(5,-1),top+Vector2(4,5),top+Vector2(-4,5)]),metal)
	draw_rect(Rect2(top+Vector2(-2,0),Vector2(5,3)),amber)
	draw_rect(Rect2(water+Vector2(-6,-2),Vector2(13,4)),metal)
	draw_rect(Rect2(water+Vector2(-5,-2),Vector2(11,1)),Color("9c9b7d"))

func mooring_reef_hint() -> String:
	if route!=Sea.MOORING_ROUTE or menu or frozen or not is_instance_valid(run) or not run.launched or not run.done.is_empty(): return ""
	var x := run.hull.position.x
	if x>=Sea.REEF_GATE-225.0 and x<Sea.REEF_LEE:
		return "AMBER REEF / EASE OFF + BRACE"
	if x>=Sea.REEF_LEE and x<1990.0:
		return "LEE WATER / REGAIN SPEED"
	return ""

func _draw_mooring_marks() -> void:
	for x in [Sea.REEF_GATE,Sea.REEF_LEE]:
		if absf(run.hull.position.x-x)>450.0: continue
		var p := Vector2(x,run.sea.height(x))
		var tint := Color("ffd78b") if x==Sea.REEF_GATE else Color("91dfce")
		draw_line(p, p-Vector2(0,28),Color("21313a"),3.0)
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-29),p+Vector2(10,-27),p+Vector2(0,-22)]),tint)
		draw_line(p+Vector2(-5,0),p+Vector2(5,0),tint,1.5)

# Credit only previously untraversed forward waterline distance with real stern support.
# Reverse passes cannot farm credit; neither flight nor unbraced progress earns it.
func _step_return_passage() -> void:
	if not soft_deck_enabled() or not run.launched or not run.sea.outer_return: return
	var x := clampf(run.hull.position.x,Sea.RETURN_SET,Sea.RETURN_CLEAR)
	var delta := maxf(0.0,x-_return_passage_highwater)
	_return_passage_highwater = maxf(_return_passage_highwater,x)
	if run.braced and run.hull.stern_supported and run.crew.aboard()==run.crew.total():
		return_passage_distance += delta

func return_passage_outcome() -> String:
	if not soft_deck_enabled() or not run.sea.outer_return or run.done.is_empty(): return ""
	if run.done!="HOME" or run.first_loss_tick>=0 or run.crew.aboard()!=run.crew.total(): return "PASSAGE: CREW NOT INTACT"
	if return_passage_distance<RETURN_PASSAGE_TARGET: return "PASSAGE: SUPPORT SHORT"
	return "RETURN PASSAGE CLEARED"

func outer_sling_active() -> bool:
	return soft_deck_enabled() and is_instance_valid(sling) and sling.rider!=null and run.crew.aboard()==1

func outer_sling_home() -> bool:
	return outer_sling_active() and sling.outcome=="RIDER BROUGHT HOME"

func outer_return_hint() -> String:
	if not soft_deck_enabled() or not is_instance_valid(run) or not run.sea.outer_return or run.split<2 or not run.done.is_empty() or frozen: return ""
	if outer_sling_active():
		return "LIVE RECOVERY / BRACE AND TOW"
	var x: float = run.hull.position.x
	if x<Sea.RETURN_SET: return "LEE / SETTLE BEFORE AMBER"
	if x<Sea.RETURN_CLEAR: return "RETURN SET / BRACE + TRIM"
	return "MINT / BRING BOTH HOME"

const OUTER_LAUNCH_LEAD := 2570.0
const OUTER_LANDING_EDGE := Vector2(2740.0, 3030.0)

func outer_guidance_ready() -> bool:
	return soft_deck_enabled() and is_instance_valid(run) and run.sea.outer_return and run.split>=2 and run.done.is_empty()

# Tide-following survey marks, not a collision ramp or a landing adjudicator.
func _draw_outer_approach() -> void:
	var hx: float = run.hull.position.x
	var ice := Color("bcecff")
	var amber := Color("ffc672")
	var ink := Color("142229")
	if absf(hx-OUTER_LAUNCH_LEAD)<370.0:
		var p := Vector2(OUTER_LAUNCH_LEAD,run.sea.height(OUTER_LAUNCH_LEAD))
		var mast := p+Vector2(0,-57)
		draw_line(p+Vector2(-8,2), p+Vector2(8,2),ink,9.0)
		draw_line(p,mast,ink,7.0)
		draw_line(p,mast,ice,2.0)
		var flag := PackedVector2Array([mast+Vector2(-14,9),mast+Vector2(-4,9),mast+Vector2(0,3),mast+Vector2(10,3),mast+Vector2(14,-1),mast+Vector2(10,-5),mast+Vector2(-4,-5)])
		draw_colored_polygon(flag,ice)
		draw_polyline(flag+PackedVector2Array([flag[0]]),ink,1.0)
	# Paired striped floats and dotted edge indicate water that the hull will
	# actually meet. The line follows the moving crest sample-by-sample.
	if hx>OUTER_LANDING_EDGE.x-380.0 and hx<OUTER_LANDING_EDGE.y+300.0:
		for i: int in range(12):
			var x := lerpf(OUTER_LANDING_EDGE.x,OUTER_LANDING_EDGE.y,float(i)/11.0)
			var p := Vector2(x,run.sea.height(x))
			var q := Vector2(x+8.0,run.sea.height(x+8.0))
			draw_line(p-Vector2(0,3),q-Vector2(0,3),ink,4.0)
			draw_line(p-Vector2(0,4),q-Vector2(0,4),amber,1.5)
		for x: float in [OUTER_LANDING_EDGE.x, OUTER_LANDING_EDGE.y]:
			var p := Vector2(x,run.sea.height(x))
			draw_line(p,p-Vector2(0,20),ink,6.0)
			draw_line(p,p-Vector2(0,20),amber,2.0)
			for h: int in [12,20]:
				draw_line(p+Vector2(-5,-h),p+Vector2(5,-h),amber,2.0)

func heavy_lee_hint() -> String:
	if menu or frozen or not heavy_crew_run or not is_instance_valid(run) or not run.launched or not run.done.is_empty():
		return ""
	var x: float = run.hull.position.x
	var brace_key: String = ("RB" if pad_swap_shoulders else "LB") if pad_prompt else "SPACE"
	var brace_now: String = ("TAP " if brace_toggle_active() else "HOLD ")+brace_key+" TO BRACE"
	if heavy_lee_rehearsal and x<Sea.HEAVY_LEE_IN-285.0: return "LEE DRILL / EASE POWER + BRACE"
	if x>=Sea.HEAVY_LEE_IN-285.0 and x<Sea.HEAVY_LEE_IN:
		return "AMBER / "+("BRACED - ENTER LEE" if run.braced else brace_now)
	if x>=Sea.HEAVY_LEE_IN and x<Sea.HEAVY_LEE_OUT-180.0:
		return "IN THE LEE / "+("KEEP HULL LEVEL" if run.braced else brace_now)
	if x>=Sea.HEAVY_LEE_OUT-180.0 and x<Sea.HEAVY_LEE_OUT+165.0:
		return "MINT / "+("STAY BRACED" if run.braced else brace_now)
	return ""

func _draw_heavy_lee() -> void:
	var hx: float = run.hull.position.x
	if hx<Sea.HEAVY_LEE_IN-520.0 or hx>Sea.HEAVY_LEE_OUT+520.0: return
	# The shoal sits behind the driving plane; the water changes, not hull collision.
	for i in range(21):
		var x := Sea.HEAVY_LEE_IN+33.0*i
		var arc := sin(PI*float(i)/20.0)
		var y := Sea.LEVEL+25.0-arc*48.0
		draw_rect(Rect2(x,y,25.0,18.0+arc*26.0),Color("313745"))
		draw_line(Vector2(x,y),Vector2(x+24.0,y),Color("68727d"),2.0)
	_draw_wing_beacon(Sea.HEAVY_LEE_IN,Color("ffd78b"),1)
	_draw_wing_beacon(Sea.HEAVY_LEE_OUT,Color("91dfce"),2)

func _draw() -> void:
	if heavy_crew_run and not menu and is_instance_valid(run) and run.done.is_empty():
		_draw_heavy_lee()
	if outer_guidance_ready():
		_draw_outer_approach()
	if soft_deck_enabled() and is_instance_valid(run) and run.sea.outer_return and run.done.is_empty():
		for i in range(3):
			var x: float = [Sea.RETURN_LEE, Sea.RETURN_SET, Sea.RETURN_CLEAR][i]
			if absf(run.hull.position.x-x)<=440.0:
				_draw_wing_beacon(x,[Color("8ad1ff"),Color("ffc672"),Color("7ce6c5")][i],i)
	if route==Sea.MOORING_ROUTE and not menu and is_instance_valid(run): _draw_mooring_marks()
	if palm_bell_active(): _draw_palm_bell()
	if null_trial_run and not menu and run.done.is_empty():
		for span: Vector2 in THREAD_CORRIDORS:
			if absf(run.hull.position.x-span.x)<=440.0: _draw_intercept_gate(span.x,Color("dd8aff"),0)
			if absf(run.hull.position.x-span.y)<=440.0: _draw_intercept_gate(span.y,Color("8ad1ff"),1)
	if still_mooring_run and not menu and is_instance_valid(run):
		# White relay floats are an optional earlier stop; amber is the original berth.
		var relay_tint := Color("7ce6c5") if moor_relay_tick>=0 else Color("e1f3ff")
		for relay_x in [MOOR_RELAY_BEGIN,MOOR_RELAY_END]:
			if absf(run.hull.position.x-relay_x)<=440.0:
				_draw_intercept_gate(relay_x,relay_tint,0 if relay_x==MOOR_RELAY_BEGIN else 1)
		var moor := still_mooring_bounds()
		var tint := Color("7ce6c5") if moor_bank_tick>=0 else Color("ffbd7e")
		_draw_intercept_gate(moor.x,Color("ffbd7e") if moor_wash_tick>=0 and moor_rebank_tick<0 else tint,0)
		_draw_moor_overrun()
		_draw_intercept_gate(moor.y,tint,1)
	if cape_reserve_run and not menu and is_instance_valid(run):
		for x: float in [CAPE_RESERVE_OPEN,CAPE_RESERVE_CLOSE]:
			if absf(run.hull.position.x-x)<=440.0:
				_draw_intercept_gate(x,Color("7ce6c5") if x==CAPE_RESERVE_OPEN else Color("ffbd7e"),1 if x==CAPE_RESERVE_OPEN else 2)
	if fume_wing_run and is_instance_valid(run) and run.done.is_empty():
		_draw_fume_wing_course()
	elif intercept_run and is_instance_valid(run) and run.done.is_empty() and (not heroic_run or run.hull.position.x < InterceptJob.LIMIT_X):
		_draw_intercept_gate(InterceptJob.TRIM_X,Color("e1f3ff"),0)
		_draw_intercept_gate(InterceptJob.LEAD_X,Color("ffc672"),1)
		_draw_intercept_gate(InterceptJob.RELEASE_X,Color("8ad1ff"),2)
		if not heroic_run: _draw_intercept_gate(InterceptJob.LIMIT_X,Color("7ce6c5"),3)
	if heroic_reserve_ready() and run.hull.position.x >= HEROIC_RESERVE_TRIM-540.0 and run.hull.position.x < HEROIC_RESERVE_END:
		_draw_wing_beacon(HEROIC_DUAL_TRIM if heroic_dual_run else HEROIC_RESERVE_TRIM,Color("bcecff"),3)
		_draw_wing_beacon(HEROIC_DUAL_JET if heroic_dual_run else HEROIC_RESERVE_JET,Color("ffc672"),1)
		_draw_wing_beacon(HEROIC_DUAL_RELEASE if heroic_dual_run else HEROIC_RESERVE_RELEASE,Color("8ad1ff"),2)
	if not dive_survey_run or dive_survey==null or not is_instance_valid(run): return
	var lead: float = (DEEP_RETAKE_DIVE if deep_retake_used else DEEP_DIVE_BUOY) if dive_survey_leg==1 else SURVEY_DIVE_BUOY
	if deep_retake_used and not deep_retake_armed and run.done.is_empty():
		_draw_wing_beacon(DEEP_RETAKE_BERTH,Color("e7f5ff"),3)
		_draw_wing_beacon(DEEP_RETAKE_ESCAPE,Color("ff9d7e"),4)
	var launch_burns: int = deep_retake_burns if deep_retake_used else dive_survey_leg
	var lead_y: float = run.sea.height(lead)
	var amber := Color("ffc672")
	draw_line(Vector2(lead,lead_y-21),Vector2(lead,lead_y-2),amber,1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(lead,lead_y-21),Vector2(lead+10,lead_y-18),Vector2(lead,lead_y-14)]),amber)
	draw_line(Vector2(lead-3,lead_y-1),Vector2(lead+3,lead_y-1),amber,2.0)
	if deep_survey_run:
		# The elevated diamond is the launch point, not either underwater mark or the orange finish buoy.
		var top := Vector2(lead,lead_y-48)
		var ready: bool = run.hull.stern_boost_ready and run.hull.stern_boost_count <= launch_burns and run.done.is_empty()
		if run.hull.stern_boost_count <= launch_burns and run.done.is_empty() and (not deep_retake_used or deep_retake_armed):
			var rim := Color("fff2ab") if ready else Color("9e8b62")
			var dark := Color("101923")
			var shell := PackedVector2Array([top+Vector2(0,-11),top+Vector2(11,0),top+Vector2(0,11),top+Vector2(-11,0),top+Vector2(0,-11)])
			draw_line(top+Vector2(0,10),Vector2(lead,lead_y-4),dark,5.0)
			draw_line(top+Vector2(0,10),Vector2(lead,lead_y-4),rim,2.0)
			draw_colored_polygon(shell,dark)
			draw_polyline(shell,rim,2.0)
			draw_colored_polygon(PackedVector2Array([top+Vector2(-5,-3),top+Vector2(5,-3),top+Vector2(0,5)]),rim)
			if ready:
				var pulse := 0.25+0.28*(1.0+cos(float(run.tick)*TAU/30.0))
				draw_arc(top,15.0,0.0,TAU,20,Color(rim,pulse),2.0)
	var marks := dive_survey_marks()
	for i: int in range(marks.size()):
		var x: float = marks[i]
		var y: float = run.sea.height(x)
		var tint := (Color("86bac8") if deep_survey_run else Color("e3b97a")) if dive_survey.mark_count <= i else Color("7ce6c5")
		draw_line(Vector2(x,y-25),Vector2(x,y+9),tint,1.0)
		draw_line(Vector2(x,y+13),Vector2(x,y+20),tint,1.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x,y-25),Vector2(x+7,y-22),Vector2(x,y-18)]),tint)

func _draw_fume_wing_course() -> void:
	var x: float = run.hull.position.x
	var intact: bool = run.crew.aboard()==run.crew.total()
	var pearl := Color("e1f3ff")
	var lagoon := Color("8ad1ff")
	var jade := Color("7ce6c5")
	var amber := Color("ffc672")
	# These are navigation marks only. The sea, buoyancy and collisions are unchanged.
	if x<FumeWing.SETTLE:
		_draw_wing_beacon(FumeWing.APPROACH,pearl,0)
		_draw_wing_beacon(FumeWing.LIFT,pearl,1)
	if x<FumeWing.SETTLE+160.0:
		_draw_wing_beacon(FumeWing.SETTLE,lagoon,2)
	if not intact and absf(x-float(run.sea.finish))<530.0 and fume_wing.recovery!=null and fume_wing.recovery.secured:
		var finish: float = run.sea.finish
		_draw_wing_beacon(finish-FumeWing.DOCK_LEAD,lagoon,2)
		_draw_wing_beacon(finish+FumeWing.DOCK_END,jade if fume_wing.dock_tick>=0 else lagoon,2)
		var wet_line := PackedVector2Array()
		for i in 13:
			var mark: float = lerpf(finish-FumeWing.DOCK_LEAD,finish+FumeWing.DOCK_END,float(i)/12.0)
			wet_line.append(Vector2(mark,run.sea.height(mark)+4.0))
		draw_polyline(wet_line,Color("152630"),5.0)
		draw_polyline(wet_line,jade if fume_wing.dock_tick>=0 else lagoon,2.0)
	if not intact or fume_wing.bank_tick<0 or fume_wing.exit_bank_tick>=0: return
	if fume_wing.exit_tick<0 and x<=FumeWing.EXIT_CLOSE:
		_draw_wing_beacon(FumeWing.EXIT_OPEN,jade if run.hull.stern_boost_ready else lagoon,3)
		_draw_wing_beacon(FumeWing.EXIT_CLOSE,amber,4)
	elif fume_wing.exit_tick>=0:
		# Keep the visible window tail lit blue as a reference during the second landing.
		_draw_wing_beacon(FumeWing.EXIT_CLOSE,lagoon,4)

func _draw_moor_overrun() -> void:
	var limit: float = run.sea.finish+MOOR_OVERRUN_LIMIT
	if absf(run.hull.position.x-limit)>650.0: return
	_draw_wing_beacon(limit,Color("ff9d7e"),1)
	if moor_wash_tick<0 or moor_rebank_tick>=0: return
	# Astern direction on the actual wash, not a UI-only prompt.
	var start: float = run.sea.finish+55.0
	for i: int in range(5):
		var x := start+30.0*i
		var c := Vector2(x,run.sea.height(x)-6.0)
		var line := PackedVector2Array([c+Vector2(5,-4),c-Vector2(5,0),c+Vector2(5,4)])
		draw_polyline(line,Color("142229"),5.0)
		draw_polyline(line,Color("ffb994"),2.0)

func _draw_wing_beacon(x: float, tint: Color, style: int) -> void:
	if absf(run.hull.position.x-x)>530.0: return
	var p := Vector2(x,run.sea.height(x))
	var dark := Color("142229")
	if style==0:
		for i: int in range(3):
			var stake_x := x+32.0+32.0*i
			var base := Vector2(stake_x,run.sea.height(stake_x))
			var top := base-Vector2(0,15+5*i)
			draw_line(base,top,dark,5.0)
			draw_line(base,top,tint,2.0)
			draw_line(top-Vector2(5,0),top+Vector2(5,0),tint,2.0)
		return
	var top := p-Vector2(0,35 if style in [1,3] else 23)
	draw_line(p+Vector2(-8,2),p+Vector2(8,2),dark,5.0)
	draw_line(p,top,dark,6.0)
	draw_line(p,top,tint,2.0)
	match style:
		1:
			draw_colored_polygon(PackedVector2Array([top+Vector2(-11,2),top+Vector2(0,-11),top+Vector2(11,2)]),tint)
			draw_line(top+Vector2(-8,9),top+Vector2(8,9),tint,2.0)
		2:
			draw_circle(top,9.0,dark)
			draw_arc(top,8.0,0.0,TAU,16,tint,3.0,true)
		3:
			for h: float in [0.0,13.0]:
				var c := top+Vector2(0,h)
				draw_colored_polygon(PackedVector2Array([c+Vector2(0,-8),c+Vector2(9,0),c+Vector2(0,8),c+Vector2(-9,0)]),dark)
				draw_colored_polygon(PackedVector2Array([c+Vector2(0,-6),c+Vector2(6,0),c+Vector2(0,6),c+Vector2(-6,0)]),tint)
		4:
			for h: float in [0.0,7.0]:
				draw_line(top+Vector2(-7,h),top+Vector2(7,h),dark,5.0)
				draw_line(top+Vector2(-7,h),top+Vector2(7,h),tint,2.0)

func _draw_intercept_gate(x: float, tint: Color, shape: int) -> void:
	var y: float = run.sea.height(x)
	var top := Vector2(x,y-20)
	draw_line(top,Vector2(x,y+5),Color("142229"),4.0)
	draw_line(top,Vector2(x,y+4),tint,2.0)
	match shape:
		0:
			draw_colored_polygon(PackedVector2Array([top+Vector2(0,-8),top+Vector2(7,0),top+Vector2(-7,0)]),tint)
			draw_colored_polygon(PackedVector2Array([top+Vector2(0,0),top+Vector2(5,6),top+Vector2(-5,6)]),tint)
		1:
			draw_colored_polygon(PackedVector2Array([top+Vector2(0,-9),top+Vector2(8,0),top+Vector2(0,9),top+Vector2(-8,0)]),tint)
		2:
			draw_arc(top,7.0,0.0,TAU,12,tint,2.0)
		3:
			draw_rect(Rect2(top+Vector2(-5,-5),Vector2(10,10)),tint)

func _survey_clear_latches() -> void:
	_survey_held.clear()
	_survey_dive_ticks = 0
	_pad_survey_dive = false

func _helm_key(key: int) -> bool:
	return bool(_survey_held.get(key,false)) if (deep_survey_run or sluice_run) and survey_tap_helm else Input.is_key_pressed(key)

func _stunt_helm_active() -> bool:
	for key: Key in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_SPACE,KEY_SHIFT,KEY_G]:
		if Input.is_key_pressed(key): return true
	return _pad_motion.length_squared() > .0001 or bool(_pad_buttons.get(_pad_shoulder(false),false)) or bool(_pad_buttons.get(_pad_shoulder(true),false))

func _build(dock: bool) -> void:
	# Do not inherit the previous attempt's held controls into its fresh hull.
	# A neutral retry and ordinary ranked courses retain their existing behavior.
	stunt_retry_helm_wait = not dock and not menu and stunt_dispatched() and _stunt_helm_active()
	_pad_precision_live = false
	_pad_astern_live = false
	result_inspect = false
	_soft_deck_split = ""
	return_passage_distance = 0.0
	_return_passage_highwater = Sea.RETURN_SET
	_palm_jump_pending = false
	_palm_jump_dry = false
	_palm_jump_landed = false
	moor_dwell = 0
	moor_relay_dwell = 0
	moor_relay_tick = -1
	moor_relay_speed = -1.0
	moor_wash_tick = -1
	moor_rebank_tick = -1
	moor_wash_failed = false
	moor_bank_tick = -1
	moor_bank_speed = -1.0
	moor_arrival_speed = -1.0
	sling = null
	if dock and sling_run:
		boat = _sling_return_boat
		sling_run = false
		stern_sling_run = false
	cinder_sample = null
	if dock and cinder_sample_run:
		boat = _sample_return_boat
		cinder_sample_run = false
	if dock and still_mooring_run:
		boat = _moor_return_boat
		still_mooring_run = false
	cape_reserve_ignition_x = -1.0
	cape_beacon = null
	if dock and cape_reserve_run:
		boat = _cape_return_boat
		cape_reserve_run = false
	_brace_latched = false
	_survey_clear_latches()
	if dock: survey_tap_helm = false
	if dock:
		palm_trial_run = false
		null_trial_run = false
		_leave_intercept()
		if sluice_run:
			route=_sluice_return.x
			boat=_sluice_return.y
		sluice_run=false
		sluice=null
		_leave_dive_survey()
		_leave_cargo()
		_leave_outer_bar()
		if _stunt_return.x>=0:
			route = _stunt_return.x
			boat = _stunt_return.y
			_stunt_return = Vector2i(-1,-1)
			show_stunt_board = true
	intercept_job = InterceptJob.new() if intercept_run and not heroic_run and not fume_wing_run else null
	fume_wing = FumeWing.new() if fume_wing_run else null
	heroic_ledger = HeroicLedger.new() if heroic_run else null
	_heroic_boost_count = 0
	_heroic_ignition = -1
	_heroic_gull_rids.clear()
	dive_survey_leg = 0
	_survey_failure_cause = ""
	deep_retake_used = false
	deep_retake_armed = false
	deep_retake_burns = 0
	dive_survey = UnderkeelSurvey.new() if dive_survey_run else null
	if dive_survey != null: dive_survey.setup(SURVEY_MARKS[0],SURVEY_MARKS[1])
	queue_redraw()
	_close()
	_want_cargo = false
	if is_instance_valid(cargo_job): cargo_job.release_for_exit()
	if is_instance_valid(twin_freight_first) and twin_freight_first!=cargo_job: twin_freight_first.release_for_exit()
	if is_instance_valid(twin_freight_second) and twin_freight_second!=cargo_job: twin_freight_second.release_for_exit()
	twin_freight_first = null
	twin_freight_second = null
	cargo_job = null
	if is_instance_valid(run):
		remove_child(run)
		run.queue_free()
	assist = false
	careful_cruise = false
	if dock: practice_run = false
	menu = dock
	show_help = false
	frozen = false
	get_tree().paused = false
	_finish_wait = 0
	demo_run = pilot != ""
	sandbox_run = not dock and not null_trial_run and not palm_trial_run and not sling_run and not still_mooring_run and not cinder_sample_run and not cape_reserve_run and not outer_bar_run and not cargo_run and not intercept_run and (sandbox_enabled() or dive_survey_run or sluice_run)
	_active_us = 0
	_active_anchor = -1
	_camera_ready = false
	_shake = 0
	_ticks = 0
	_micros = 0
	_last_write = -1
	if _last_theme != route:
		if coast: coast.queue_free()
		coast = Backdrop.new()
		_bg.add_child(coast)
		coast.setup(route)
		_last_theme = route
	run = Course.new()
	run.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(run)
	run.prepare(route,boat,2 if heavy_lee_rehearsal else (practice_slot if practice_run else 0),outer_bar_run,heavy_crew_run,lee_tow)
	if still_mooring_run: run.home_gate = _still_mooring_home_gate
	if cinder_sample_run:
		run.hazards.sampler_enabled = true
		cinder_sample = CinderSample.new()
		cinder_sample.relay = route == Hazard.FUME_BANK
		cinder_sample.z_index = 5
		run.add_child(cinder_sample)
	if sling_run or cape_reserve_run or fume_wing_run or run.sea.outer_return:
		sling = CrewSling.new()
		sling.z_index = 7
		run.add_child(sling)
		sling.setup(run,sling_run,stern_sling_run)
		if fume_wing_run:
			fume_wing.recovery = sling
			run.home_gate = fume_wing.home_gate.bind(run)
	if cape_reserve_run:
		cape_beacon=CapeBeacon.new()
		run.add_child(cape_beacon)
	if sluice_run:
		sluice=Sluice.new()
		sluice.z_index=3
		run.add_child(sluice)
		sluice.setup(run.hull,run.crew)
	if cargo_run:
		cargo_job = CargoJob.new()
		run.add_child(cargo_job)
		cargo_job.setup(run.hull,run.sea,lee_tow)
		if twin_freight_run:
			twin_freight_first = cargo_job
			twin_freight_second = CargoJob.new()
			run.add_child(twin_freight_second)
			twin_freight_second.setup(run.hull,run.sea,false,true)
	run.hull.sync_stern_boost_input(_raw_boost())
	_reference_splits = [] if null_trial_run or palm_trial_run or sling_run or still_mooring_run or cinder_sample_run or cape_reserve_run or dive_survey_run or sluice_run or outer_bar_run or cargo_run or intercept_run else _valid_reference_splits()
	run.hull.helm.mode = mode
	run.hull.helm.sandbox_torque = sandbox_run and sandbox_torque and not dive_survey_run and not sluice_run
	run.hull.sandbox_recharge = sandbox_run and sandbox_recharge and not dive_survey_run and not sluice_run
	run.hull.sandbox_duration = (sandbox_run and sandbox_duration) or dive_survey_run
	run.hull.sandbox_dive = (sandbox_run and sandbox_dive) or dive_survey_run or sluice_run
	for near: bool in [false,true]:
		var art := BoatArt.new()
		art.boat = run.hull
		art.near = near
		art.z_index = 2 if near else -1
		run.hull.add_child(art)
	back = Water.new()
	back.z_index = -3
	run.add_child(back)
	back.setup(run,false)
	spray = Water.new()
	spray.z_index = 4
	run.add_child(spray)
	spray.setup(run,true)
	outboard_gibs = OutboardGibs.new()
	outboard_gibs.enabled = show_outboard_gibs
	outboard_gibs.z_index = 100
	outboard_gibs.water = run.sea.height
	run.add_child(outboard_gibs)
	if run.has_signal("outboard_strike"):
		run.connect("outboard_strike", outboard_gibs.burst)
		run.connect("robot_cable_snap", outboard_gibs.burst)
	spray.set_water_effects(water_effects)
	_throw_input = 0
	_throw_aim = Vector2.ZERO
	precision_throttle = false
	salvage = PhysicalThrow.new()
	salvage.z_index = 8
	run.add_child(salvage)
	if _record and not menu:
		_file = FileAccess.open("user://drive.csv",FileAccess.WRITE)
		if _file: _file.store_line("tick,x,y,vx,vy,angle,omega,air,wet,impact,aboard,neutral,gain,step_us,elapsed_us,fps,wall_elapsed_us")
	print("INLET ",route," ",boat," ",mode," ",pilot," ",menu)
	_started = Time.get_ticks_usec()
	_camera(1.0)
	if not dock: sound.cue("start")

# Old "rides" entries cannot distinguish demo takeovers from solo attempts.
# Preserve that data on disk, but only use provenance-checked rides in the HUD.
const SOLO_RECORDS := "solo_rides_v1"
const SPLIT_RECORDS := "solo_splits_v1"
const CLEARANCES := "course_clearances_v1"

func _record_key() -> String:
	var key := "%d_%d_%d"%[route,boat,mode]
	if route==Hazard.CINDER_FERRY: return key+"_acid_pass_v2"
	return key+"_amber_reef_v2" if route==Sea.MOORING_ROUTE else key

# Invalid individual fields must neither unlock courses nor suppress a new PB.
# Leave raw records intact until ordinary successful gameplay explicitly saves.
func best() -> float:
	var value: Variant = records.get_value(SOLO_RECORDS,_record_key(),0.0)
	if not (value is float or value is int): return 0.0
	var seconds := float(value)
	return seconds if is_finite(seconds) and seconds>0.0 else 0.0

func clearance(course: int) -> int:
	var value: Variant = records.get_value(CLEARANCES,str(course),0)
	return value if value is int and value>=0 and value<=3 else 0

func _valid_reference_splits() -> Array:
	var value: Variant = records.get_value(SPLIT_RECORDS,_record_key(),[])
	var seconds := best()
	# Crossing records exactly three gates on a ranked HOME. Multiple gates
	# may legitimately share a tick; never coerce arbitrary Variant values.
	if not value is Array or value.size()!=3 or seconds<=0.0: return []
	var previous := 0
	for tick: Variant in value:
		if not tick is int or tick<=0 or tick<previous or float(tick)/60.0>seconds+0.5/60.0:
			return []
		previous = tick
	return value.duplicate()

func cleared_count() -> int:
	var count := 0
	for course in Sea.NAMES.size():
		if clearance(course)>0: count += 1
	return count

func sector() -> int:
	return route / PER_SECTOR

# Fast native rehearsal of the sheltered approach; normal retry keeps current choice.
func heavy_rehearsal_available() -> bool:
	return not menu and heavy_crew_run and is_instance_valid(run) and not run.done.is_empty() and not result_inspect and _finish_wait<=0.0

func next_dock_available() -> bool:
	return not menu and run.done=="HOME" and _campaign_course_run() and not result_inspect and _finish_wait<=0.0

func next_cargo_job_available() -> bool:
	return not menu and cargo_run and not lee_tow and not twin_freight_run and run.done=="CARGO DELIVERED" and not result_inspect and _finish_wait<=0.0

func sheltered_cargo_available() -> bool:
	return not menu and cargo_run and lee_tow and run.done in ["TOW LINE PARTED", "SPARE LINE PARTED", "CARGO LOST", "CRATE NOT RECOVERED", "BERTH MISSED"] and not result_inspect and _finish_wait<=0.0

func next_survey_available() -> bool:
	return not menu and dive_survey_run and not deep_survey_run and run.done=="SURVEY COMPLETE" and not result_inspect and _finish_wait<=0.0

func next_course() -> int:
	for offset in range(1,Sea.NAMES.size()):
		var candidate := posmod(route+offset,Sea.NAMES.size())
		if clearance(candidate)==0: return candidate
	# An exhibition finish can leave this route as the only outstanding clearance.
	if clearance(route)==0: return route
	return posmod(route+1,Sea.NAMES.size())

func _sample_active_time(now: int) -> void:
	if _active_anchor >= 0:
		_active_us += maxi(0,now-_active_anchor)
	_active_anchor = now

func rescue_practice_offer() -> bool:
	if menu or not _ranked_origin() or result_inspect or _finish_wait>0.0: return false
	return run.done in ["CAPSIZED","TOWED"] or (run.done=="HOME" and run.crew.aboard()<run.crew.total())

func rescue_practice_leg() -> int:
	# A delayed capsize can occur several waves after the first crew loss.
	# Crossing records losses before any same-tick split, so start on the
	# earlier side of a split if both happened in the same physics tick.
	if run.first_loss_tick < 0: return clampi(run.split,0,3)
	var before_loss := 0
	for at: int in run.split_ticks:
		if at >= run.first_loss_tick: break
		before_loss += 1
	return clampi(before_loss,0,3)

func _ranked_origin() -> bool:
	return _campaign_course_run() and not demo_run

func _campaign_course_run() -> bool:
	return not null_trial_run and not palm_trial_run and not sling_run and not still_mooring_run and not cinder_sample_run and not cape_reserve_run and not intercept_run and not cargo_run and not dive_survey_run and not sluice_run and not outer_bar_run and not sandbox_run and not practice_run

func _eligible_for_best() -> bool:
	return _ranked_origin() and run.done=="HOME" and run.crew.aboard()==2

func _end() -> void:
	_capture_stunt_debrief()
	var wall_elapsed := (Time.get_ticks_usec() - _started)*0.000001
	var race_seconds := run.tick/60.0
	print("FINISH ",JSON.stringify({"result":run.done,"aboard":run.crew.aboard(),"ticks":run.tick,
		"speed":run.fastest,"max_air":run.max_air,"slam":run.worst,"angle":run.peak,"stars":run.stars,
		"seconds":race_seconds,"active_wall_seconds":_active_us*0.000001,
		"wall_seconds":wall_elapsed,"record_eligible":_eligible_for_best(),"demo_origin":demo_run,"practice":practice_run,"sandbox":sandbox_run,"dive_survey":dive_survey_run,"outer_bar":outer_bar_run,"heavy_crew":heavy_crew_run,"cargo_job":cargo_run,"lee_tow":lee_tow,"fowl_intercept":intercept_run and not heroic_run and not fume_wing_run,"fume_wing":fume_wing_run,"heroic":heroic_run,"heroic_dual":heroic_dual_run,
		"split_ticks":run.split_ticks,"first_loss_tick":run.first_loss_tick,"loss_cause":run.loss_cause,
		"shots":salvage.throw_count,"physical_throw_hits":salvage.hit_count,"emitters_disabled":run.hazards.wrecks.size() if run.hazards!=null else 0,"bow_swats":run.hazards.swats if run.hazards!=null else 0,"physical_contacts":run.hazards.contacts if run.hazards!=null else 0,
		"outboard_strikes":run.outboard_contacts.size(),
		"drive_us":_micros/maxi(_ticks,1)}))
	_close()
	var save := false
	if _ranked_origin() and run.done=="HOME" and run.stars>clearance(route):
		records.set_value(CLEARANCES,str(route),run.stars)
		save = true
	if _eligible_for_best() and (best()==0.0 or best()>race_seconds):
		records.set_value(SOLO_RECORDS,_record_key(),race_seconds)
		records.set_value(SPLIT_RECORDS,_record_key(),run.split_ticks.duplicate())
		save = true
	if save and SafeConfig.save_config(SLOT,records)!=OK:
		push_warning("Course record could not be saved.")
	sound.cue("win" if run.done in ["HOME","SURVEY COMPLETE","CARGO DELIVERED","INTERCEPT COMPLETE"] else "loss")
	_finish_wait = 1.0

func _pad_shoulder(boost: bool) -> int:
	return JOY_BUTTON_RIGHT_SHOULDER if boost != pad_swap_shoulders else JOY_BUTTON_LEFT_SHOULDER

func _raw_boost() -> bool:
	return Input.is_key_pressed(KEY_SHIFT) or bool(_pad_buttons.get(_pad_shoulder(true),false))

## Report which input is holding the rocket ignition edge open.
func jet_rearm_hint() -> String:
	var keyboard := Input.is_key_pressed(KEY_SHIFT)
	var shoulder := _pad_shoulder(true)
	var pad_held := bool(_pad_buttons.get(shoulder,false))
	if keyboard and pad_held: return "RELEASE BOTH"
	if keyboard: return "RELEASE SHIFT"
	if pad_held: return "RELEASE RB" if shoulder == JOY_BUTTON_RIGHT_SHOULDER else "RELEASE LB"
	return ""


func _pad_connection(device: int, connected: bool) -> void:
	if connected or device != pad_device: return
	pad_device = -1
	pad_prompt = false
	_pad_motion = Vector3.ZERO
	_pad_stunt_reverse_guard = false
	_pad_buttons.clear()
	_pad_survey_dive = false
	_pad_precision_live = false
	_pad_astern_live = false
	if is_instance_valid(run) and not menu and run.done=="" and pilot=="": _pause(true)
	if is_instance_valid(hud): hud.queue_redraw()

func brace_toggle_active() -> bool:
	# Survey Tap Helm already latches Space. Do not route it twice.
	return toggle_brace and not ((deep_survey_run or sluice_run) and survey_tap_helm)

func _pad_axis(value: float) -> float:
	return signf(value)*maxf(absf(value)-.18,0.)/.82

# Godot actions use standard face positions. Do not guess Xbox letters
# for an unrecognised controller or for a synthetic device.
static func face_caption_for(name: String, button: int) -> String:
	var xbox := "xbox" in name.to_lower() or "xinput" in name.to_lower()
	match button:
		JOY_BUTTON_A: return "A" if xbox else "BOTTOM"
		JOY_BUTTON_B: return "B" if xbox else "RIGHT"
		JOY_BUTTON_X: return "X" if xbox else "LEFT"
		JOY_BUTTON_Y: return "Y" if xbox else "TOP"
	return ""

func face_caption(button: int) -> String:
	return face_caption_for(pad_prompt_device_name, button)

func _pad_event(event: InputEvent) -> void:
	if event is InputEventJoypadMotion and event.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]: return
	if pad_device>=0 and event.device!=pad_device: return
	if event is InputEventJoypadMotion and is_zero_approx(_pad_axis(event.axis_value)) and pad_device<0: return
	if event is InputEventJoypadButton and not event.pressed and pad_device<0: return
	if pad_device != event.device:
		pad_prompt_device_name = Input.get_joy_name(event.device)
		pad_device = event.device
	if event is InputEventJoypadMotion:
		var value := _pad_axis(event.axis_value)
		var before := _pad_motion
		if menu and show_stunt_board: return
		match event.axis:
			JOY_AXIS_LEFT_X: _pad_motion.x = value
			JOY_AXIS_TRIGGER_RIGHT: _pad_motion.y = maxf(value,0.)
			JOY_AXIS_TRIGGER_LEFT:
				_pad_motion.z = maxf(value,0.)
				if _pad_stunt_reverse_guard:
					_pad_motion.z = 0.
					if value<=.01: _pad_stunt_reverse_guard = false
					return
				if menu and not show_help and before.z<.65 and value>=.65 and route in [STILL_MOOR_ROUTE,CAPE_RESERVE_ROUTE,Hazard.CINDER_FERRY,Hazard.FUME_BANK]:
					_pad_motion.z = 0.
					_pad_stunt_reverse_guard = true
					pad_prompt = true
					_key(KEY_Z if route==CAPE_RESERVE_ROUTE else KEY_X)
					return
		# Pairing and prompt choice are separate: the same pad can take over again.
		# Ignore neutral drift, mere releases and unchanged reports from a held axis.
		if absf(value)>.01 and before.distance_squared_to(_pad_motion)>.0001:
			pad_prompt = true
		if not menu and not frozen and run.done=="" and absf(value)>.01:
			_take_helm()
			var new_throttle: bool = event.axis==JOY_AXIS_TRIGGER_RIGHT and before.y<=.01 and _pad_motion.y>.01
			var new_reverse: bool = event.axis==JOY_AXIS_TRIGGER_LEFT and before.z<=.01 and _pad_motion.z>.01
			if new_throttle or new_reverse:
				assist=false
				careful_cruise=false
	elif event is InputEventJoypadButton:
		var prior := bool(_pad_buttons.get(event.button_index,false))
		_pad_buttons[event.button_index]=event.pressed
		if event.button_index==JOY_BUTTON_Y and not event.pressed: _pad_survey_dive = false
		if event.button_index==JOY_BUTTON_LEFT_STICK and not event.pressed:
			_pad_precision_live = false
		if event.button_index==JOY_BUTTON_RIGHT_STICK and not event.pressed:
			_pad_astern_live = false
		if not event.pressed or prior: return
		pad_prompt = true
		if menu and show_stunt_board:
			match event.button_index:
				JOY_BUTTON_A: _key(KEY_ENTER)
				JOY_BUTTON_B: _key(KEY_ESCAPE)
				JOY_BUTTON_DPAD_LEFT: _key(KEY_LEFT)
				JOY_BUTTON_DPAD_RIGHT: _key(KEY_RIGHT)
				JOY_BUTTON_DPAD_UP: _key(KEY_UP)
				JOY_BUTTON_DPAD_DOWN: _key(KEY_DOWN)
				JOY_BUTTON_Y: _key(KEY_ESCAPE)
				JOY_BUTTON_X: _key(KEY_F8)
				JOY_BUTTON_LEFT_SHOULDER: _key(KEY_PAGEUP)
				JOY_BUTTON_RIGHT_SHOULDER: _key(KEY_PAGEDOWN)
			return
		if menu:
			match event.button_index:
				JOY_BUTTON_A: _key(KEY_ENTER)
				JOY_BUTTON_X: _key(KEY_F5 if show_help else KEY_TAB)
				JOY_BUTTON_DPAD_LEFT: _key(KEY_LEFT)
				JOY_BUTTON_DPAD_RIGHT: _key(KEY_RIGHT)
				JOY_BUTTON_LEFT_SHOULDER: _key(KEY_BRACKETLEFT)
				JOY_BUTTON_RIGHT_SHOULDER: _key(KEY_BRACKETRIGHT)
				JOY_BUTTON_DPAD_UP: _key(KEY_UP if show_help else KEY_B)
				JOY_BUTTON_DPAD_DOWN: _key(KEY_DOWN if show_help else KEY_F3)
				JOY_BUTTON_BACK: _key(KEY_F8 if route==Hazard.FUME_BANK and not show_help else KEY_F4)
				JOY_BUTTON_START: _key(KEY_F7 if show_help else KEY_F9)
				JOY_BUTTON_Y: _key(KEY_I)
				JOY_BUTTON_B:
					if show_help: _key(KEY_ESCAPE)
					else: _key(KEY_O)
				JOY_BUTTON_RIGHT_STICK: _key(KEY_F10)
				JOY_BUTTON_LEFT_STICK: _key(KEY_F11)
		elif run.done!="":
			if event.button_index==JOY_BUTTON_A: _key(KEY_ENTER)
			elif event.button_index==JOY_BUTTON_B: _key(KEY_TAB)
			elif event.button_index==JOY_BUTTON_Y: _key(KEY_I)
			elif event.button_index==JOY_BUTTON_DPAD_RIGHT: _key(KEY_N)
			elif event.button_index==JOY_BUTTON_X and rescue_practice_offer(): _key(KEY_B)
		elif frozen and event.button_index==JOY_BUTTON_B: _key(KEY_ESCAPE)
		elif frozen and event.button_index==JOY_BUTTON_X: _key(KEY_R)
		elif event.button_index==JOY_BUTTON_START: _key(KEY_P)
		elif not frozen:
			if event.button_index==JOY_BUTTON_DPAD_RIGHT and (sling_run or heroic_run or (cargo_run and not lee_tow)) and not run.launched:
				_key(KEY_N)
				return
			if event.button_index==JOY_BUTTON_Y and (dive_survey_run or sluice_run) and not survey_tap_helm:
				_pad_survey_dive = true
				_take_helm()
			if event.button_index==JOY_BUTTON_LEFT_STICK: _pad_precision_live = true
			if event.button_index==JOY_BUTTON_RIGHT_STICK: _pad_astern_live = true
			if event.button_index==JOY_BUTTON_Y and cinder_sample_run: _key(KEY_E)
			if event.button_index==JOY_BUTTON_X: _key(KEY_E if cargo_run or sluice_run else KEY_X)
			elif event.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
				_take_helm()
				if brace_toggle_active() and event.button_index == _pad_shoulder(false):
					_brace_latched = not _brace_latched
	hud.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if _quitting: return
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_pad_event(event)
		return
	if pad_prompt and ((event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed)):
		pad_prompt = false
		hud.queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var choice: int = hud.click(event.position)
		if choice: _key(choice)
		elif not menu and not frozen and run.done=="" and not intercept_run:
			_take_helm()
			_throw_input = 2
			_throw_aim = get_canvas_transform().affine_inverse() * event.position
	if event is InputEventKey and event.pressed and not event.echo: _key(event.keycode)

func _pause(enable: bool) -> void:
	if enable != frozen:
		if enable:
			_pad_survey_dive = false
			_pad_precision_live = false
			_pad_astern_live = false
			look_astern = false
			_brace_latched = false
			_throw_input = 0
			_want_cargo = false
			_survey_clear_latches()
		else:
			run.hull.sync_stern_boost_input(_raw_boost())
		var now := Time.get_ticks_usec()
		if enable and _active_anchor >= 0:
			_sample_active_time(now)
		_active_anchor = now if not enable and run.launched else -1
	frozen = enable
	get_tree().paused = enable
	hud.queue_redraw()

func _key(key: int) -> void:
	if _quitting: return
	if menu and key==KEY_F7:
		show_stunt_board = not show_stunt_board
		hud.targets.clear()
		_pad_motion = Vector3.ZERO
		show_help = false
		hud.queue_redraw()
		return
	if menu and show_stunt_board:
		match key:
			KEY_ESCAPE,KEY_I:
				show_stunt_board = false
				hud.targets.clear()
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8:
				_launch_stunt_board_job(stunt_page()*STUNT_PAGE_SIZE+key-KEY_1)
			KEY_ENTER: _launch_stunt_board_job(stunt_cursor)
			KEY_F8: show_stunt_log = not show_stunt_log
			KEY_UP: _shift_stunt_row(-2)
			KEY_DOWN: _shift_stunt_row(2)
			KEY_PAGEUP: _shift_stunt_page(-1)
			KEY_PAGEDOWN: _shift_stunt_page(1)
			KEY_LEFT,KEY_RIGHT: _shift_stunt_column()
		hud.queue_redraw()
		return
	if menu and (key in [KEY_I,KEY_F1] or (show_help and key==KEY_ESCAPE)):
		show_help = not show_help
		hud.queue_redraw()
		return
	if show_help:
		if menu and key==KEY_F5: _begin_intercept(true)
		elif menu and key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			match key:
				KEY_LEFT: route = STILL_MOOR_ROUTE
				KEY_RIGHT: route = CAPE_RESERVE_ROUTE
				KEY_UP: route = 0
				KEY_DOWN: route = Hazard.FUME_BANK
			show_help = false
			_build(true)
		return
	if menu and key==KEY_F11:
		toggle_brace = not toggle_brace
		_brace_latched = false
		_save_options()
		hud.queue_redraw()
		return
	if menu and key==KEY_F10:
		pad_swap_shoulders = not pad_swap_shoulders
		_save_options()
		hud.queue_redraw()
		return
	if key==KEY_SEMICOLON:
		show_outboard_gibs = not show_outboard_gibs
		_saved_gibs = show_outboard_gibs
		outboard_gibs.set_effect_enabled(show_outboard_gibs)
		_save_options()
		hud.queue_redraw()
		return
	if key==KEY_F2:
		water_effects = not water_effects
		_save_options()
		spray.set_water_effects(water_effects)
		hud.queue_redraw()
		return
	if key==KEY_M:
		muted = not muted
		_save_options()
		sound.set_muted(muted)
		hud.queue_redraw()
		return
	if key==KEY_ESCAPE:
		if menu: _request_quit()
		else:
			pilot = ""
			_build(true)
		return
	if key==KEY_R and not menu:
		if frozen or run.done!="": pilot = ""
		_build(false)
		return
	if key==KEY_C:
		zoomed = not zoomed
		_save_options()
	if key==KEY_P and not menu and run.done=="":
		_pause(not frozen)
		return
	if frozen: return
	if stunt_retry_helm_wait: return
	if menu:
		if key==KEY_F8 and route==Hazard.FUME_BANK:
			_begin_fume_wing()
			return
		if key==KEY_V and route==STILL_MOOR_ROUTE:
			_begin_sling()
			return
		if key==KEY_X and route in [Hazard.CINDER_FERRY,Hazard.FUME_BANK]:
			_begin_cinder_sample()
			return
		if key==KEY_X and route==STILL_MOOR_ROUTE:
			_begin_still_mooring()
			return
		if key==KEY_Z and route==CAPE_RESERVE_ROUTE:
			_begin_cape_reserve()
			return
		sound.cue("switch")
		if key==KEY_0:
			sandbox_torque = false
			sandbox_recharge = false
			sandbox_duration = false
			sandbox_dive = false
			hud.queue_redraw()
			return
		if key in [KEY_K, KEY_J, KEY_L, KEY_U]:
			match key:
				KEY_K: sandbox_torque = not sandbox_torque
				KEY_J: sandbox_recharge = not sandbox_recharge
				KEY_L: sandbox_duration = not sandbox_duration
				KEY_U: sandbox_dive = not sandbox_dive
			hud.queue_redraw()
			return
		match key:
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6: route = sector()*PER_SECTOR+key-KEY_1
			KEY_Q: route = posmod(sector()*PER_SECTOR-PER_SECTOR,Sea.NAMES.size())
			KEY_E: route = posmod(sector()*PER_SECTOR+PER_SECTOR,Sea.NAMES.size())
			KEY_LEFT: route = posmod(route-1,Sea.NAMES.size())
			KEY_RIGHT: route = posmod(route+1,Sea.NAMES.size())
			KEY_TAB: boat = (boat+1)%3
			KEY_H: mode = (mode+1)%4
			KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
				practice_slot = posmod(practice_slot+(-1 if key==KEY_BRACKETLEFT else 1),4)
				hud.queue_redraw()
				return
			KEY_Y:
				_begin_outer_bar()
				return
			KEY_T:
				_begin_outer_bar(true)
				return
			KEY_F5:
				_begin_intercept(true)
				return
			KEY_F4:
				_begin_intercept()
				return
			KEY_F12:
				_begin_cargo(true)
				return
			KEY_F3:
				_begin_cargo()
				return
			KEY_O:
				_begin_dive_survey()
				return
			KEY_F6:
				_begin_dive_survey(true)
				return
			KEY_F9:
				_begin_sluice()
				return
			KEY_B:
				practice_run = true
				pilot = ""
				_build(false)
				return
			KEY_ENTER, KEY_SPACE, KEY_W, KEY_UP, KEY_F, KEY_G:
				pilot = "full" if key==KEY_F else ("care" if key==KEY_G else "")
				_build(false)
				return
			_: return
		_build(true)
	elif run.done!="":
		if key == KEY_I and _finish_wait<=0.0:
			result_inspect = not result_inspect
			hud.queue_redraw()
		elif key == KEY_B and rescue_practice_offer():
			practice_slot = rescue_practice_leg()
			practice_run = true
			pilot = ""
			_build(false)
		elif key == KEY_ENTER:
			pilot = ""
			_build(false)
		elif key == KEY_TAB:
			pilot = ""
			_build(true)
		elif key == KEY_N and heroic_run:
			heroic_dual_run = not heroic_dual_run
			pilot = ""
			_build(false)
		elif key == KEY_N and sling_run:
			stern_sling_run = not stern_sling_run
			pilot = ""
			_build(false)
		elif key == KEY_N and heavy_rehearsal_available():
			heavy_lee_rehearsal = not heavy_lee_rehearsal
			pilot = ""
			_build(false)
		elif key == KEY_N and deep_retake_available():
			_resume_deep_retake()
		elif key == KEY_N and next_survey_available():
			# Keep the original dock return point.
			deep_survey_run = true
			pilot = ""
			_build(false)
		elif key == KEY_N and sheltered_cargo_available():
			# Keep the same dock origin; replace the exposed tow with a fresh sheltered job.
			lee_tow = false
			pilot = ""
			_build(false)
		elif key == KEY_N and next_cargo_job_available():
			# Keep the original dock return point from Cargo Recovery.
			lee_tow = true
			pilot = ""
			_build(false)
		elif key == KEY_N and next_dock_available():
			route = next_course()
			pilot = ""
			_build(true)
	elif cargo_run and not lee_tow and not run.launched and key==KEY_N:
		twin_freight_run = not twin_freight_run
		_build(false)
	elif heroic_run and not run.launched and key==KEY_N:
		heroic_dual_run = not heroic_dual_run
		_build(false)
	elif sling_run and not run.launched and key==KEY_N:
		stern_sling_run = not stern_sling_run
		_build(false)
	elif sluice_run and key==KEY_E:
		sluice.request()
	elif (deep_survey_run or sluice_run) and key==KEY_F7:
		survey_tap_helm = not survey_tap_helm
		_brace_latched = false
		_survey_clear_latches()
		hud.queue_redraw()
	elif (deep_survey_run or sluice_run) and survey_tap_helm and key in SURVEY_LATCH_KEYS:
		_survey_held[key] = not _survey_held.get(key,false)
		assist = false
		careful_cruise = false
	elif deep_survey_run and survey_tap_helm and key==KEY_F8:
		# Match the short first pulse and sustained second dive. Early presses do not queue.
		var duration := DEEP_SECOND_BURN_TICKS if dive_survey_leg==1 else DEEP_FIRST_BURN_TICKS
		_survey_dive_ticks = duration if _survey_dive_ticks==0 and run.hull.stern_boost_ready and not _raw_boost() else 0
	elif cinder_sample_run and key==KEY_E:
		_take_helm()
		cinder_sample.toggle_net()
	elif cargo_run and key==KEY_E:
		_want_cargo = true
	elif key in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_SHIFT,KEY_SPACE,KEY_X,KEY_Z,KEY_F]:
		_take_helm()
		if intercept_run and key in [KEY_X,KEY_F,KEY_Z]: return
		if key==KEY_SPACE and brace_toggle_active():
			_brace_latched = not _brace_latched
		elif key==KEY_X:
			_throw_input = 1
		elif key==KEY_F:
			assist = not assist
			careful_cruise = false
		elif key==KEY_Z:
			careful_cruise = not careful_cruise
			assist = false
		elif key in [KEY_W,KEY_UP,KEY_S,KEY_DOWN]:
			assist = false
			careful_cruise = false

func _request_quit() -> void:
	if _quitting: return
	_quitting = true
	# Runtime-only mute; let the mixer retire voices before tearing down.
	sound.set_muted(true)
	var tree := get_tree()
	tree.paused = true
	await tree.create_timer(AUDIO_QUIT_DRAIN_SECONDS, true, false, true).timeout
	tree.quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(run) and not menu and run.done=="" and pilot=="": _pause(true)

func _take_helm() -> void:
	if pilot != "":
		pilot = ""
		run.say("YOU HAVE THE HELM",1.2)

func salvage_status_text() -> String:
	if not is_instance_valid(salvage):
		return "NO SALVAGE"
	var outcome := salvage.feedback_text()
	if not outcome.is_empty(): return outcome
	return "THROW READY" if salvage.can_throw() else "THROW WAIT"

func _take_throw_input() -> bool:
	var requested := _throw_input
	_throw_input = 0
	match requested:
		1: return salvage.throw_forward(run.hull)
		2: return salvage.throw_towards(run.hull, _throw_aim)
	return false

func _physics_process(delta: float) -> void:
	if _quitting or frozen or not run: return
	if run.done!="":
		if _finish_wait>0.0:
			_finish_wait -= delta
			# Keep the hull and any ejected riders moving through the splash.
			run.hull.sail(run.sea,delta,0,0,false)
			run.crew.tick(delta,false)
			if is_instance_valid(sling): sling.hold_line()
			if cargo_run:
				cargo_job.step(run.sea,run.tick,false)
				if twin_freight_run and cargo_job!=twin_freight_first: twin_freight_first.idle_step(run.sea)
			run.splash = run.crew.splash_positions()
			spray.tick(delta)
			outboard_gibs.tick(delta)
			if _finish_wait<=0.0:
				_finish_wait = 0.0
				get_tree().paused = true
				hud.queue_redraw()
		return
	var gas := 0.0
	var steer := 0.0
	var brace := false
	if not menu:
		brace = _brace_latched if brace_toggle_active() else _helm_key(KEY_SPACE)
		gas = float(_helm_key(KEY_W) or _helm_key(KEY_UP))-float(_helm_key(KEY_S) or _helm_key(KEY_DOWN))
		steer = float(_helm_key(KEY_D) or _helm_key(KEY_RIGHT))-float(_helm_key(KEY_A) or _helm_key(KEY_LEFT))
		if not ((deep_survey_run or sluice_run) and survey_tap_helm):
			if is_zero_approx(gas): gas = _pad_motion.y-_pad_motion.z
			if is_zero_approx(steer): steer = _pad_motion.x
			if not brace_toggle_active(): brace = brace or bool(_pad_buttons.get(_pad_shoulder(false),false))
		if assist: gas = 0.72
		if careful_cruise: gas = 0.36
		if pilot == "full": gas = 1.0
		elif pilot == "care":
			gas = run.hazards.care_throttle(run.hull.position.x) if run.hazards != null else 0.70
			steer = clampf((-0.1-run.hull.rotation)*2.0-run.hull.angular_velocity*0.4,-1.0,1.0)
			brace = true
	precision_throttle = not menu and pilot == "" and (_helm_key(KEY_CTRL) or (_pad_precision_live and not ((deep_survey_run or sluice_run) and survey_tap_helm)))
	if precision_throttle:
		gas *= 0.48
	var t := Time.get_ticks_usec()
	var n := run.crew.aboard()
	var old_gate := run.split
	var rising := run.hull.air_time
	var boost_allowed := not menu and pilot == ""
	var raw_boost := _raw_boost()
	if stunt_retry_helm_wait:
		stunt_retry_helm_wait = _stunt_helm_active()
		gas = 0.0
		steer = 0.0
		brace = false
		assist = false
		careful_cruise = false
		_brace_latched = false
		_throw_input = 0
		_want_cargo = false
		_survey_clear_latches()
		boost_allowed = false
	var survey_dive := _survey_dive_ticks>0 and (deep_survey_run or sluice_run) and survey_tap_helm and not raw_boost
	_survey_dive_ticks = maxi(0,_survey_dive_ticks-1) if survey_dive else 0
	var boost := boost_allowed and (raw_boost or survey_dive)
	var old_hits := salvage.hit_count
	var threw := boost_allowed and not intercept_run and _take_throw_input()
	if not menu and run.launched: salvage.harvest_contacts(run.hazards, true)
	var reserve_x := run.hull.position.x
	var palm_takeoff := (boost and brace and not Input.is_key_pressed(KEY_G) and palm_bell_active()
		and absf(reserve_x-PALM_BELL_X)<=25.0 and _palm_face_ready())
	var old_boosts := run.hull.stern_boost_count
	var pad_dive := (dive_survey_run or sluice_run) and not survey_tap_helm and _pad_survey_dive and bool(_pad_buttons.get(_pad_shoulder(true),false))
	run.step(gas,steer,brace,threw,boost,boost and not intercept_run and (survey_dive or pad_dive or Input.is_key_pressed(KEY_G)))
	_step_palm_jump(palm_takeoff and run.hull.stern_boost_count>old_boosts)
	if (null_trial_run or palm_trial_run) and not run.done.is_empty(): run.stars = 0
	_step_soft_deck()
	_step_return_passage()
	_step_still_mooring()
	if cinder_sample_run:
		cinder_sample.step(run)
		if not run.done.is_empty(): run.stars=0
	if sling_run:
		if run.done.is_empty(): sling.step()
		else:
			sling.finish()
			run.stars = 0
	if run.sea.outer_return:
		if run.split>=2 and run.crew.aboard()==1: sling.watch_overboard()
		if outer_sling_active():
			if run.done.is_empty(): sling.step()
			else: sling.finish()
	if cape_reserve_run:
		sling.watch_overboard()
		if run.done.is_empty(): sling.step()
		elif sling.rider!=null: sling.finish()
		if cape_reserve_ignition_x<0.0 and run.hull.stern_boost_count>0: cape_reserve_ignition_x = reserve_x
		if is_instance_valid(cape_beacon): cape_beacon.step(run,cape_reserve_ignition_x,CAPE_RESERVE_OPEN,CAPE_RESERVE_CLOSE)
		if not run.done.is_empty(): run.stars = 0
	if sluice_run:
		sluice.step(run.sea,run.tick,run.braced)
		if run.done=="HOME":
			run.stars=0
			if run.crew.aboard()!=2: run.done="CREW SHORT"
			elif sluice.through.is_empty() or (sluice.prior_wet and not sluice.recovered): run.done="PASSAGE INCOMPLETE"
	if not menu and dive_survey_run: _step_dive_survey()
	if not menu and fume_wing_run:
		fume_wing.step(run)
		if not run.done.is_empty(): run.stars=0
	elif not menu and heroic_run: _step_heroic()
	elif not menu and intercept_run: _step_intercept()
	if not menu and cargo_run:
		if twin_freight_run:
			var waiting = twin_freight_second if cargo_job==twin_freight_first else twin_freight_first
			waiting.idle_step(run.sea)
		if cargo_job.step(run.sea,run.tick,_want_cargo): sound.cue("gate",0.75)
		_want_cargo = false
		if twin_freight_run and cargo_job==twin_freight_first and run.done.is_empty() and cargo_job.berth_lane_clearance(run.sea):
			# Keep both original rigid bodies alive. Only the active control
			# target changes; the first berth stays physically latched.
			cargo_job = twin_freight_second
			run.say("FIRST CRATE HELD / SECOND STOP",1.0)
		elif not cargo_job.outcome.is_empty() or not run.done.is_empty():
			run.done = cargo_job.outcome if not cargo_job.outcome.is_empty() else "JOB ABORTED"
			if twin_freight_run and run.done=="CARGO DELIVERED":
				run.done = "TWIN FREIGHT DELIVERED" if twin_freight_first.custody_valid(run.sea) and twin_freight_second.custody_valid(run.sea) and run.crew.aboard()==2 else "TWIN FREIGHT INCOMPLETE"
			run.stars = 0
	if not boost_allowed:
		run.hull.sync_stern_boost_input(raw_boost)
	if not menu and run.launched:
		salvage.step(run.hazards, false)
		if threw: sound.cue("pulse",0.32)
		if salvage.hit_count != old_hits: sound.cue("break",0.68)
	if not menu:
		if run.hazards!=null and route==4 and run.hazards.dock_lock_entered:
			sound.cue("field_live",0.66)
		elif run.hazards!=null and run.hazards.event_phase==1 and run.hazards.event_kind>=0:
			sound.cue(["shark_alert","gull_alert","beam_alert"][run.hazards.event_kind],0.83)
		elif run.hazards!=null and route!=4 and run.hazards.event_phase==2:
			sound.cue("field_live",0.66)
		if n>run.crew.aboard(): sound.cue("overboard")
		if old_gate!=run.split:
			sound.cue("gate")
			if _ranked_origin() and run.split>0 and run.split<=_reference_splits.size():
				var diff := (run.tick-int(_reference_splits[run.split-1]))/60.0
				run.split_delta_text = "SPLIT %s%.2fS"%["-" if diff < 0.0 else "+",absf(diff)]
				if run.hazards==null or run.hazards.active<0:
					run.say(run.split_delta_text,0.95)
		if run.hull.impact>0.32: sound.cue("splash",minf(run.hull.impact*0.8,1))
		if rising<0.25 and run.hull.air_time>=0.25: sound.cue("air")
		if not run.splash.is_empty(): sound.cue("splash",0.65)
	spray.tick(delta)
	var step := Time.get_ticks_usec()-t
	outboard_gibs.tick(delta)
	if menu or not run.launched: return
	_sample_active_time(t+step)
	_ticks+=1
	_micros+=step
	var b := run.hull
	if b.impact>0.64: _shake = minf(4.8,3.0*b.impact)
	if _file:
		_file.store_line("%d,%.4f,%.4f,%.3f,%.3f,%.4f,%.3f,%.3f,%.3f,%.3f,%d,%.3f,%.3f,%d,%d,%.0f,%d"%[
			run.tick,b.position.x,b.position.y,b.linear_velocity.x,b.linear_velocity.y,b.rotation,b.angular_velocity,
			b.air_time,b.wet,b.impact,run.crew.aboard(),b.helm.datum,b.helm.authority,step,_active_us,Engine.get_frames_per_second(),t-_started])
	if run.done!="": _end()

func _camera(dt: float) -> void:
	var b := run.hull
	var z := (1.46 if menu else (1.42 if zoomed else 1.04))
	var follow := 0.40 if menu else 0.36
	var dive_frame := sluice_run and is_instance_valid(sluice) and not menu
	var envelope := Rect2()
	var mix := 0.0
	if dive_frame:
		envelope = sluice.vessel_envelope().grow(5.0)
		var water: float = run.sea.height(b.position.x)
		# Treat the local waterline as part of the shot while the hull descends.
		mix = smoothstep(10.0,75.0,b.position.y-water)
		if mix>0.0:
			envelope = envelope.expand(Vector2(b.position.x,water-10.0))
			z = minf(lerpf(z,minf(z,1.15),mix),232.0/maxf(envelope.size.y,1.0))
			follow = lerpf(follow,0.94,mix)
	var alpha := 1.0 if not _camera_ready else 1.0-exp(-dt*lerpf(6.0,10.0,mix))
	_zoom = lerpf(_zoom,z,alpha)
	look_astern = not menu and (Input.is_key_pressed(KEY_V) or Input.is_key_pressed(KEY_F10) or _pad_astern_live)
	var anchor := 260.0 if menu else 234.0-clampf(b.linear_velocity.x/6.0,-21.0,39.0)
	if look_astern:
		anchor = 456.0
	_x = lerpf(_x,b.position.x-anchor/_zoom,alpha)
	var vertical_anchor := 215.0 if menu else lerpf(224.0,201.0,mix)
	_y = lerpf(_y,Sea.LEVEL+(b.position.y-Sea.LEVEL)*follow-vertical_anchor/_zoom,alpha)
	if dive_frame:
		# Clamp the *current* shot after easing, so a fast drop cannot outrun the camera.
		# Buffers include pixel rounding and the largest gameplay shake.
		_zoom = minf(_zoom,minf(232.0/maxf(envelope.size.y,1.0),548.0/maxf(envelope.size.x,1.0)))
		_x = clampf(_x,envelope.end.x-594.0/_zoom,envelope.position.x-46.0/_zoom)
		_y = clampf(_y,envelope.end.y-302.0/_zoom,envelope.position.y-70.0/_zoom)
	_camera_ready = true
	_shake = maxf(0.0,_shake-dt*17.0)
	var shift := Vector2(-_x,-_y)*_zoom+Vector2(sin(timer*113),cos(timer*74))*_shake
	get_viewport().canvas_transform = Transform2D(0.0,Vector2.ONE*_zoom,0.0,shift.round())
	var skyline := 167.0 if menu else 171.0+(Sea.LEVEL-_y-224.0/_zoom)*_zoom*0.23
	coast.advance(_x+320.0/_zoom,skyline,timer)
	for w in [back,spray]:
		w.left = floorf(_x)-1
		w.horizon = (skyline+1.0-shift.y)/_zoom
		w.clock = timer
		w.queue_redraw()
	hud.queue_redraw()

func _process(dt: float) -> void:
	sound.mix_drive(run.hull.pilot.throttle,absf(run.hull.linear_velocity.x),run.hull.grip,not frozen and not menu and run.done=="")
	if frozen: return
	timer+=dt
	_camera(dt)
	if null_trial_run or soft_deck_enabled() or heavy_crew_run or still_mooring_run or cape_reserve_run or dive_survey_run or intercept_run or (route==0 and not menu): queue_redraw()
	if _record and not menu and run.tick!=_last_write and ((run.tick%60==0 and run.done=="") or (run.done!="" and _finish_wait==0.0)):
		_last_write = run.tick
		var t := run.tick
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://inlet_%05d.png"%t)
