extends SceneTree
const Game:=preload("res://breakwater.tscn")
const SLOT:="user://inlet-times.cfg"
const OPTS:="user://breakwater-options.cfg"
var checks:=0
var failed:=0
func _initialize()->void: main.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failed+=1
		push_error(label)
func tap(code:Key)->void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=true
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	e=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=false
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func held(code:Key,pressed:bool)->void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func main()->void:
	if not OS.get_cmdline_user_args().has("--isolated-record-fields") or FileAccess.file_exists(SLOT) or FileAccess.file_exists(OPTS):
		quit(2)
		return
	var cfg:=ConfigFile.new()
	cfg.set_value("_breakwater","schema",1)
	cfg.set_value("solo_rides_v1","0_0_3",-2.0)
	cfg.set_value("solo_splits_v1","0_0_3",[100,"bad",300])
	cfg.set_value("course_clearances_v1","0",99)
	cfg.set_value("solo_rides_v1","1_0_3",12.5)
	cfg.set_value("solo_splits_v1","1_0_3",[100,320,600])
	cfg.set_value("course_clearances_v1","1",2)
	cfg.set_value("solo_rides_v1","2_0_3",INF)
	cfg.set_value("solo_splits_v1","2_0_3",{"wrong":"type"})
	cfg.set_value("course_clearances_v1","2","3")
	cfg.set_value("solo_rides_v1","3_0_3",12.5)
	cfg.set_value("solo_splits_v1","3_0_3",[100,90,600])
	cfg.set_value("course_clearances_v1","3",0)
	cfg.set_value("solo_rides_v1","4_0_3",12.5)
	cfg.set_value("solo_splits_v1","4_0_3",[100,320,760])
	cfg.set_value("solo_rides_v1","5_2_3",-3.0)
	cfg.set_value("solo_splits_v1","5_2_3",["invalid"])
	cfg.set_value("course_clearances_v1","5",42)
	cfg.set_value("solo_rides_v1","6_0_3",20.0)
	cfg.set_value("solo_splits_v1","6_0_3",[100,100,900])
	cfg.set_value("unrelated_legacy","note","keep")
	check(cfg.save(SLOT)==OK,"Disposable fixture written")
	var opts:=ConfigFile.new()
	opts.set_value("_breakwater","schema",1)
	opts.set_value("display","water",0)
	opts.set_value("display","close_camera",99)
	opts.set_value("audio","muted",1)
	opts.set_value("controller","swap_shoulders",true)
	check(opts.save(OPTS)==OK,"Disposable options written")
	var slot_bytes:=FileAccess.get_file_as_bytes(SLOT)
	var opt_bytes:=FileAccess.get_file_as_bytes(OPTS)
	var game:=Game.instantiate()
	root.add_child(game)
	await process_frame
	check(game.menu and game.route==0,"Actual ordinary dock spawned")
	check(game.best()==0.0,"Negative PB must not block a future valid record")
	check(game.clearance(0)==0,"Out-of-range clearance cannot award medals")
	check(game.clearance(2)==0,"String clearance cannot award medals")
	check(game._reference_splits.is_empty(),"Malformed split row refused")
	check(game.water_effects and not game.zoomed and not game.muted and game.pad_swap_shoulders,"Malformed options default individually; valid boolean retained")
	check(game.cleared_count()==1,"Only valid clearance counted")
	# Test fixture only: retire audio voices before accelerated headless play.
	game.sound.set_muted(true)
	tap(KEY_RIGHT)
	await process_frame
	check(game.route==1 and game.best()==12.5 and game.clearance(1)==2,"Valid previous record stays intact")
	check(game._reference_splits==[100,320,600],"Valid native split receipt retained")
	tap(KEY_RIGHT)
	await process_frame
	check(game.route==2 and game.best()==0.0 and game._reference_splits.is_empty(),"Nonfinite PB and wrong split type refused without blocking new dock")
	tap(KEY_RIGHT)
	await process_frame
	check(game.route==3 and game.best()==12.5 and game._reference_splits.is_empty(),"Descending split receipt refused without discarding valid PB")
	tap(KEY_RIGHT)
	await process_frame
	check(game.route==4 and game._reference_splits.is_empty(),"Split later than finish refused")
	tap(KEY_RIGHT)
	tap(KEY_RIGHT)
	await process_frame
	check(game.route==6 and game.best()==20.0 and game._reference_splits==[100,100,900],"Same-tick multiple native gates remain valid")
	check(FileAccess.get_file_as_bytes(SLOT)==slot_bytes and FileAccess.get_file_as_bytes(OPTS)==opt_bytes,"Reading/navigating leaves exact saved bytes alone")
	# Actual legitimate campaign finish may replace only its own rejected fields.
	tap(KEY_LEFT)
	tap(KEY_TAB)
	tap(KEY_TAB)
	await process_frame
	check(game.route==5 and game.boat==2 and game.best()==0.0 and game.clearance(5)==0,"Malformed Still Reach row absent from ordinary dock")
	tap(KEY_ENTER)
	await process_frame
	held(KEY_SPACE,true)
	held(KEY_W,true)
	for i in 2500:
		if not game.run.done.is_empty(): break
		await physics_frame
	held(KEY_W,false)
	held(KEY_SPACE,false)
	check(game.run.done=="HOME" and game.run.crew.aboard()==2 and game._eligible_for_best(),"Actual legitimate campaign finish, two aboard")
	var reloaded:=ConfigFile.new()
	check(reloaded.load(SLOT)==OK,"Ordinary record reopened")
	check(float(reloaded.get_value("solo_rides_v1","5_2_3",0.0))>0.0 and reloaded.get_value("solo_splits_v1","5_2_3",[]).size()==3 and int(reloaded.get_value("course_clearances_v1","5",0)) in [1,2,3],"Legitimate result replaces invalid PB and clearance")
	check(reloaded.get_value("unrelated_legacy","note","")=="keep" and reloaded.get_value("solo_rides_v1","1_0_3",0.0)==12.5 and reloaded.get_value("solo_rides_v1","0_0_3",0.0)==-2.0,"Unrelated valid and invalid legacy rows preserved")
	check(FileAccess.get_file_as_bytes(SLOT+".previous")==slot_bytes,"Prior full readable generation retained verbatim")
	print("RECORD REPLACEMENT ",game.run.done," crew=",game.run.crew.aboard()," tick=",game.run.tick," best=",game.best()," clearance=",game.clearance(5))
	root.remove_child(game)
	game.queue_free()
	await process_frame
	print("BREAKWATER RECORD FIELDS ",checks-failed,"/",checks)
	quit(0 if failed==0 else 1)
