extends SceneTree
const Safe = preload("res://scripts/inlet/safe_config.gd")
const Game = preload("res://breakwater.tscn")
const SLOT = "user://inlet-times.cfg"
const OPT = "user://breakwater-options.cfg"
const KEY = "0_2_3"
var checks := 0
var fails := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		printerr("CHECK FAILED ", label)

func put(path: String, s: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	check(file != null, "can write controlled fixture")
	if file:
		file.store_string(s)
		file.flush()
		file.close()

func raw(k: Key,p: bool) -> void:
	var e := InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=p
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func press(k: Key) -> void:
	raw(k,true)
	raw(k,false)

func finish_route(g: Node) -> Dictionary:
	raw(KEY_SPACE,true)
	raw(KEY_W,true)
	for i in range(3600):
		await physics_frame
		if not g.run.done.is_empty():
			break
	raw(KEY_W,false)
	raw(KEY_SPACE,false)
	await physics_frame
	await physics_frame
	return {"done": g.run.done,"ticks":g.run.tick,"split":g.run.split_ticks.duplicate(),"riders":g.run.crew.aboard(),"ranked":g._eligible_for_best()}

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var profile := OS.get_environment("BREAKWATER_CRASH_PROFILE").replace("\\","/").simplify_path()
	var user_dir := OS.get_user_data_dir().replace("\\","/").simplify_path()
	if not "--isolated-crash-recovery" in args or profile.is_empty() or not user_dir.to_lower().begins_with(profile.to_lower()+"/"):
		printerr("Isolated disposable profile required: ", user_dir)
		quit(2)
		return
	if "--write-and-wait" in args:
		if FileAccess.file_exists(SLOT) or FileAccess.file_exists(OPT):
			quit(2)
			return
		var record := ConfigFile.new()
		record.set_value("solo_rides_v1",KEY,999.0)
		record.set_value("solo_splits_v1",KEY,[100,200,300])
		check(Safe.save_config(SLOT,record)==OK,"old generation")
		record.set_value("solo_rides_v1",KEY,888.0)
		record.set_value("solo_splits_v1",KEY,[110,210,310])
		check(Safe.save_config(SLOT,record)==OK,"new generation")
		record.set_value("solo_rides_v1",KEY,0.1)
		check(record.save(SLOT+".pending")==OK,"unpublished record candidate")
		put(SLOT,"[_breakwater]\nschema=\"broken active fixture\"\n")
		var opt := ConfigFile.new()
		opt.set_value("audio","muted",false)
		opt.set_value("display","close_camera",true)
		check(Safe.save_config(OPT,opt)==OK,"old settings")
		opt.set_value("audio","muted",true)
		opt.set_value("display","close_camera",false)
		check(Safe.save_config(OPT,opt)==OK,"new settings")
		opt.set_value("audio","muted",false)
		opt.set_value("display","close_camera",true)
		check(opt.save(OPT+".pending")==OK,"unpublished options candidate")
		if fails > 0:
			quit(1)
			return
		put("user://writer-ready","ready")
		# Remain alive for the harness to terminate this exact disposable process.
		return

	var g := Game.instantiate()
	root.add_child(g)
	await physics_frame
	press(KEY_TAB)
	press(KEY_TAB)
	check(g._record_key()==KEY,"same actual dock selection")
	check(g.muted and not g.zoomed,"committed options override older and pending")
	if "--read-after-ranked" in args:
		var record := ConfigFile.new()
		check(Safe.load_config(SLOT,record)==OK,"ranked write reopens")
		check(g.best()>2.0 and g.best()<999.0,"ranked personal best persisted")
		check((record.get_value("solo_splits_v1",KEY,[]) as Array).size()==3,"ranked splits persisted")
		check(g.clearance(0)>0,"ranked clearance persisted")
	else:
		check(g.best()==999.0,"reopen uses previous record not pending or corrupt active")
		var ref := ConfigFile.new()
		check(Safe.load_config(SLOT,ref)==OK and ref.get_value("solo_splits_v1",KEY,[])==[100,200,300],"previous split witness reopens")
		var old := FileAccess.get_file_as_bytes(SLOT)
		var prior := FileAccess.get_file_as_bytes(SLOT+".previous")
		var intent := FileAccess.get_file_as_bytes(SLOT+".pending")
		press(KEY_K)
		press(KEY_ENTER)
		check(g.sandbox_run and not g._ranked_origin(),"driver starts in Lab")
		press(KEY_K)
		check(g.sandbox_run and not g._ranked_origin(),"mid-run K cannot clear Lab rank provenance")
		var old_rid: RID = g.run.hull.get_rid()
		press(KEY_R)
		check(g.run.hull.get_rid()!=old_rid and g.sandbox_run and not g._ranked_origin(),"Retry creates a new hull but keeps Lab provenance")
		var lab: Dictionary = await finish_route(g)
		check(lab.done=="HOME" and lab.riders==2 and not lab.ranked,"actual Lab Retry course finishes, unranked")
		check(old==FileAccess.get_file_as_bytes(SLOT) and prior==FileAccess.get_file_as_bytes(SLOT+".previous") and intent==FileAccess.get_file_as_bytes(SLOT+".pending"),"Lab finish cannot touch any record generation")
		press(KEY_ESCAPE)
		check(g.menu,"return to dock")
		press(KEY_K)
		press(KEY_ENTER)
		check(not g.sandbox_run and g._ranked_origin(),"only a clean new dock attempt can rank")
		var stock: Dictionary = await finish_route(g)
		check(stock.done=="HOME" and stock.riders==2 and stock.ranked,"actual stock course finishes eligible")
		check(stock.split.size()==3 and stock.split==lab.split and stock.ticks==lab.ticks,"matched raw route and checkpoint ticks")
		check(is_equal_approx(g.best(),float(stock.ticks)/60.0),"stock finish writes actual physics time")
		check(prior==FileAccess.get_file_as_bytes(SLOT+".previous"),"valid backup survives after replacing corrupt active")
		print("RECOVERY_ROUTE ",JSON.stringify({"lab":lab,"stock":stock}))
	g.queue_free()
	await process_frame
	print("PROCESS CRASH RECOVERY ",checks-fails,"/",checks)
	quit(int(fails>0))
