extends SceneTree
const Safe := preload("res://scripts/inlet/safe_config.gd")
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
const OPT := "user://breakwater-options.cfg"
var count := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, label: String) -> void:
	count += 1
	if not value:
		failures += 1
		print("FAIL ",label)

func put(path: String, content: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(content)
		file.close()

func load_value(path: String, section: String, key: String, default_value: Variant) -> Variant:
	var config := ConfigFile.new()
	if Safe.load_config(path, config) != OK:
		return default_value
	return config.get_value(section,key,default_value)

func run() -> void:
	if "--isolated-safe-config" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT) or FileAccess.file_exists(OPT):
		quit(2)
		return
	check(load_value(SLOT,"solo_rides_v1","example",0.0)==0.0,"fresh slot")
	put(SLOT,"[solo_rides_v1]\nexample=19.0\n")
	put(SLOT+".pending","[solo_rides_v1]\nexample=1.0\n")
	check(load_value(SLOT,"solo_rides_v1","example",0.0)==19.0,"uncommitted write ignored")
	var cfg := ConfigFile.new()
	check(Safe.load_config(SLOT,cfg)==OK,"legacy config readable")
	cfg.set_value("solo_rides_v1","example",12.0)
	cfg.set_value("heroic_test","retained",100)
	check(Safe.save_config(SLOT,cfg)==OK,"first write over legacy")
	check(load_value(SLOT,"_breakwater","schema",0)==1,"schema upgraded")
	check(load_value(SLOT+".previous","solo_rides_v1","example",0.0)==19.0,"legacy previous retained")
	check(DirAccess.make_dir_absolute(SLOT+".previous.pending")==OK,"fixture blocks backup staging")
	cfg.set_value("solo_rides_v1","example",7.0)
	check(Safe.save_config(SLOT,cfg)!=OK,"interrupted backup does not publish")
	check(load_value(SLOT,"solo_rides_v1","example",0.0)==12.0,"untouched committed active after failure")
	check(DirAccess.remove_absolute(SLOT+".previous.pending")==OK,"fixture unblocks staging")
	check(Safe.save_config(SLOT,cfg)==OK,"replace both files on Windows")
	check(load_value(SLOT+".previous","heroic_test","retained",0)==100,"unknown existing data retained")
	put(SLOT,"[_breakwater]\nschema=\"damaged\"\n")
	check(load_value(SLOT,"solo_rides_v1","example",0.0)==12.0,"damaged active recovers known-good generation")
	check(Safe.save_config(SLOT,cfg)==OK,"recover and write again")
	check(load_value(SLOT+".previous","solo_rides_v1","example",0.0)==12.0,"damaged active cannot overwrite previous")
	put(SLOT,"[_breakwater]\nschema=99\n")
	var payload := FileAccess.get_file_as_string(SLOT)
	check(Safe.load_config(SLOT,ConfigFile.new())==ERR_FILE_UNRECOGNIZED,"newer schema not downgraded")
	check(Safe.save_config(SLOT,cfg)==ERR_FILE_UNRECOGNIZED and FileAccess.get_file_as_string(SLOT)==payload,"newer save never replaced")
	var mixed := "user://mixed-schema-test.cfg"
	put(mixed,"[_breakwater]\nschema=1\n[solo_rides_v1]\nexample=31.0\n")
	put(mixed+".previous","[_breakwater]\nschema=99\n")
	var active_bytes := FileAccess.get_file_as_string(mixed)
	var newer_backup := FileAccess.get_file_as_string(mixed+".previous")
	check(load_value(mixed,"solo_rides_v1","example",0.0)==31.0,"readable active generation still loads")
	check(Safe.save_config(mixed,cfg)==ERR_FILE_UNRECOGNIZED,"refuse writes over newer previous generation")
	check(FileAccess.get_file_as_string(mixed)==active_bytes,"readable active generation untouched")
	check(FileAccess.get_file_as_string(mixed+".previous")==newer_backup,"newer previous generation untouched")
	check(not FileAccess.file_exists(mixed+".pending"),"no mixed-schema write staged")
	put(OPT,"[display]\nclose_camera=false\n[audio]\nmuted=true\n")
	var game: Node = Game.instantiate()
	root.add_child(game)
	check(game.muted and not game.zoomed,"normal entry loads old settings")
	game.zoomed = true
	game._save_options()
	check(load_value(OPT,"display","close_camera",false)==true,"normal settings writer saves")
	check(load_value(OPT+".previous","display","close_camera",true)==false,"settings get independent recovery")
	check(FileAccess.get_file_as_string(SLOT)==payload,"settings leave records alone")
	root.remove_child(game)
	game.queue_free()
	await process_frame
	print("SAFE CONFIG ",count-failures,"/",count)
	quit(0 if failures==0 else 1)
