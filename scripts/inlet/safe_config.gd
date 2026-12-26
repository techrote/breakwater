extends RefCounted
## Preserve the last readable generation. An unfinished .pending file is never a save.
const SCHEMA := 1

static func _read(path: String, config: ConfigFile) -> Error:
	var err := config.load(path)
	if err != OK:
		config.clear()
		return err
	var version: Variant = config.get_value("_breakwater", "schema", 0)
	if typeof(version) != TYPE_INT or version < 0:
		config.clear()
		return ERR_FILE_CORRUPT
	if version > SCHEMA:
		config.clear()
		return ERR_FILE_UNRECOGNIZED
	return OK

static func load_config(path: String, config: ConfigFile) -> Error:
	var err := _read(path, config)
	if err in [OK, ERR_FILE_UNRECOGNIZED]:
		return err
	return _read(path + ".previous", config)

static func save_config(path: String, config: ConfigFile) -> Error:
	var active := ConfigFile.new()
	var active_status := _read(path, active)
	if active_status == ERR_FILE_UNRECOGNIZED:
		return active_status
	var previous := ConfigFile.new()
	# Even readable active data must not replace a newer backup generation.
	if _read(path + ".previous", previous) == ERR_FILE_UNRECOGNIZED:
		return ERR_FILE_UNRECOGNIZED
	var pending := path + ".pending"
	config.set_value("_breakwater", "schema", SCHEMA)
	var err := config.save(pending)
	if err != OK:
		return err
	var check := ConfigFile.new()
	err = _read(pending, check)
	if err != OK:
		return err
	if active_status == OK:
		var backup_pending := path + ".previous.pending"
		if DirAccess.dir_exists_absolute(backup_pending):
			return ERR_FILE_CANT_WRITE
		err = DirAccess.copy_absolute(path, backup_pending)
		if err != OK:
			return err
		err = DirAccess.rename_absolute(backup_pending, path + ".previous")
		if err != OK:
			return err
	return DirAccess.rename_absolute(pending, path)
