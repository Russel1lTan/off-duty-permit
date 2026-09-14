extends RefCounted
const Model = preload("res://src/core/game_state_model.gd")
var directory: String
var validation_catalog: RefCounted

func _init(save_directory: String = "user://save") -> void:
	directory = ProjectSettings.globalize_path(save_directory)

func _error(message: String) -> Dictionary:
	return {"ok":false, "error":message}

func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return _error("没有存档。")
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _error("无法读取存档（权限或文件访问错误）。")
	var parser := JSON.new()
	var raw_text := file.get_as_text()
	var code := parser.parse(raw_text)
	file.close()
	if code != OK:
		return _error("存档 JSON 损坏。")
	var reason: String = Model.normalize_save(parser.data,validation_catalog).error
	if not reason.is_empty():
		return _error(reason)
	# Endings are intentionally not a stable exploration save point.
	if parser.data.quest_completed:
		return _error("结尾状态不能作为探索存档。")
	var canonical := Model.new()
	if validation_catalog != null:canonical.registry=validation_catalog
	canonical.load_from_dict(parser.data)
	return {"ok":true, "data":canonical.to_save_dict(), "error":"", "backup":false, "raw":raw_text, "legacy":parser.data.version < 6, "source_version":int(parser.data.version)}

func load_save() -> Dictionary:
	var current := _read(directory.path_join("slot.json"))
	if current.ok:
		return current
	var backup := _read(directory.path_join("slot.bak"))
	if backup.ok:
		backup.backup = true
		backup.error = current.error + " 可以恢复上一次有效备份。"
		return backup
	return current

func _write(path: String, text: String) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	file.flush()
	var code := file.get_error()
	file.close()
	return code

func _replace(from: String, to: String) -> Error:
	return DirAccess.rename_absolute(from, to)

func save_snapshot(data: Dictionary) -> Dictionary:
	var reason: String = Model.normalize_save(data,validation_catalog).error
	if not reason.is_empty() or data.get("quest_completed",false):
		return _error("无法保存当前快照。" + reason)
	var ancestor := directory
	while not ancestor.is_empty():
		if FileAccess.file_exists(ancestor):
			return _error("存档目录被同名文件占用，原存档保留。")
		var parent := ancestor.get_base_dir()
		if parent == ancestor:
			break
		ancestor = parent
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		return _error("无法创建存档目录，请检查写入权限。")
	var slot := directory.path_join("slot.json")
	var temporary := directory.path_join("slot.tmp")
	if _write(temporary, JSON.stringify(data)) != OK:
		return _error("临时存档写入失败，原存档保留。")
	if not _read(temporary).ok:
		return _error("临时存档验证失败，原存档保留。")
	var previous := _read(slot)
	if previous.ok:
		if previous.legacy:
			var legacy_path := directory.path_join("slot.f07.original.json" if previous.source_version == 1 else ("slot.f08.original.json" if previous.source_version == 2 else ("slot.f09.original.json" if previous.source_version == 3 else ("slot.f10.original.json" if previous.source_version == 4 else "slot.f11.original.json"))))
			if not FileAccess.file_exists(legacy_path):
				if _write(legacy_path,previous.raw) != OK or FileAccess.get_file_as_string(legacy_path) != previous.raw:
					return _error("旧档原件备份失败；没有覆盖原档。")
		var backup_temp := directory.path_join("backup.tmp")
		if _write(backup_temp, JSON.stringify(previous.data)) != OK or not _read(backup_temp).ok:
			return _error("备份写入失败，原存档保留。")
		if _replace(backup_temp, directory.path_join("slot.bak")) != OK:
			return _error("备份替换失败，原存档保留。")
	if _replace(temporary, slot) != OK:
		return _error("存档替换失败，原存档和备份保留。")
	return {"ok":true, "error":"", "data":data.duplicate(true)}
