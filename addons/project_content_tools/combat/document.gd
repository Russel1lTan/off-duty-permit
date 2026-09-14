@tool
extends RefCounted
signal changed
const Repo = preload("res://src/content/content_repository.gd")
var repo = Repo.new()
var path := ""
var source_hash := ""
var data := {}
var saved := {}
var selected := ""
var undo = UndoRedo.new()
func dispose() -> void:
	undo.clear_history()
	undo.free()
func open(file: String) -> Dictionary:
	var result = repo.load_document(file) if FileAccess.file_exists(file) else Repo.result(true,"OK","新文档",{"data":{},"source_hash":""})
	if not result.ok: return result
	if not editable_structure(result.payload.data): return Repo.result(false,"INVALID_VALUE","定义结构无法安全编辑，拒绝覆盖坏文件")
	path = file
	source_hash = result.payload.source_hash
	data = result.payload.data.duplicate(true)
	saved = data.duplicate(true)
	selected = data.keys()[0] if not data.is_empty() else ""
	return result
func state() -> String:
	if Repo.hash_file(path) != source_hash: return "CONFLICT"
	return "CLEAN" if data == saved else "DIRTY"
func apply(value: Dictionary, id: String) -> void:
	data = value.duplicate(true)
	selected = id
	recover()
	changed.emit()
func edit(value: Dictionary, label: String, id: String = "") -> void:
	if value == data: return
	undo.create_action(label)
	undo.add_do_method(apply.bind(value,selected if id.is_empty() else id))
	undo.add_undo_method(apply.bind(data.duplicate(true),selected))
	undo.commit_action()
func create(id: String, definition: Dictionary) -> Dictionary:
	if not Repo.Catalog.valid_id(id) or data.has(id): return Repo.result(false,"DUPLICATE_ID","需要未占用的小写ID")
	var other = "res://content/"+path.get_file() if not path.begins_with("res://content/") else "res://examples/content_authoring/combat/"+path.get_file()
	if Repo.Catalog.read(other).has(id): return Repo.result(false,"DUPLICATE_ID","另一注册域已占用此ID")
	var next = data.duplicate(true)
	next[id] = definition.duplicate(true)
	next[id].id = id
	if path.get_file() == "encounters.json" and next[id].get("reward_mode","standalone_once") == "standalone_once": next[id].reward_source = "encounter:"+id+":v1"
	edit(next,"新建定义",id)
	return Repo.result(true,"OK","已加入草稿；保存后生效")
func save() -> Dictionary:
	var result = repo.save_document({"path":path,"data":data},source_hash,source_hash.is_empty() and not FileAccess.file_exists(path))
	if result.ok:
		source_hash = Repo.hash_file(path)
		saved = data.duplicate(true)
	recover(true)
	changed.emit()
	return result
func recovery_path() -> String:
	return "res://.godot/content_tools/drafts/combat_"+path.sha256_text()+".json"
func recover(force: bool = false) -> void:
	if path.is_empty() or (not force and data == saved): return
	DirAccess.make_dir_recursive_absolute(recovery_path().get_base_dir())
	repo._write(recovery_path(),JSON.stringify({"path":path,"source_hash":source_hash,"data":data,"saved":saved,"selected":selected}))
func restore() -> Dictionary:
	var draft = Repo.Catalog.read(recovery_path())
	if draft.get("path") != path or not draft.get("data") is Dictionary or not editable_structure(draft.data) or not draft.get("saved") is Dictionary or not draft.get("source_hash") is String: return Repo.result(false,"INVALID_VALUE","没有合法恢复草稿")
	source_hash = draft.source_hash
	saved = draft.saved
	edit(draft.data,"恢复草稿",draft.get("selected",selected))
	return Repo.result(true,"OK","草稿恢复；"+state()+"；磁盘未改写")
static func editable_structure(value: Dictionary) -> bool:
	for row in value.values():
		if not row is Dictionary or not row.get("id") is String: return false
		for field in ["name","visual_id","visual_scene","reward_source","enemy_id","arena_id","condition","reward_mode"]:
			if row.has(field) and not row[field] is String: return false
		if not row.get("status_actions",[]) is Array: return false
		for rule in row.get("status_actions",[]):
			if not rule is Dictionary: return false
		if not row.get("victory_resolution",{}) is Dictionary: return false
		if row.has("enemy_id") and row.has("reward"):
			if not row.reward is Dictionary or not row.reward.has("xp") or not row.reward.get("drops") is Array: return false
			for drop in row.reward.drops:
				if not drop is Dictionary: return false
	return true
