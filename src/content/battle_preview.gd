@tool
extends RefCounted
const Repo = preload("res://src/content/content_repository.gd")
const Contract = preload("res://src/content/combat_contract.gd")
const Registry = preload("res://src/rpg/content_registry.gd")
static func bundle() -> Dictionary:
	var data := {}
	for kind in ["enemies","encounters","arenas","objectives","rewards","checks"]:
		data[kind] = Repo.Catalog.read("res://content/"+kind+".json")
		data[kind].merge(Repo.Catalog.read(Contract.DEV+kind+".json"),true)
	return data
static func configure(model: RefCounted, data: Dictionary) -> String:
	if data.size() != 6: return "战斗快照字段错误"
	var registry = Registry.new()
	for kind in ["enemies","encounters","arenas","objectives","rewards","checks"]:
		if not data.get(kind) is Dictionary: return "战斗快照缺少 "+kind
		registry.set(kind,data[kind].duplicate(true))
	registry.install_encounter_rewards()
	var error = registry.validate_objective_content()
	if not error.is_empty(): return error
	model.registry = registry
	return ""
static func prepare(request: Dictionary, launch: bool = true) -> Dictionary:
	if not OS.has_feature("editor") or request.size() != 5 or request.get("mode") != "battle" or request.get("fixture") != "new_game" or not request.get("bundle") is Dictionary or not request.get("room") is String or not request.get("target") is String:
		return Repo.result(false,"PREVIEW_UNSAFE","非法战斗预览请求")
	var candidate = preload("res://src/core/game_state_model.gd").new()
	var error = configure(candidate,request.bundle)
	if not error.is_empty() or not candidate.registry.encounters.has(request.target): return Repo.result(false,"PREVIEW_UNSAFE","内容无效："+error)
	var rooms = Repo.Catalog.read(Repo.Catalog.ROOMS)
	rooms.merge(Repo.Catalog.read(Repo.DEV+"rooms.json"),false)
	if not rooms.has(request.room): return Repo.result(false,"PREVIEW_UNSAFE","房间未注册")
	var id = "battle_"+str(Time.get_ticks_usec())+"_"+str(randi())
	var directory = "res://.godot/content_tools/sessions/"+id
	if not Repo.safe_path(directory): return Repo.result(false,"PREVIEW_UNSAFE","不安全路径")
	for folder in ["overlay","saves","logs"]:
		if DirAccess.make_dir_recursive_absolute(directory+"/"+folder) != OK: return Repo.result(false,"IO_ERROR","无法创建会话")
	var token = (id+str(Time.get_unix_time_from_system())+str(randi())).sha256_text()
	var writer = Repo.new()
	var frozen = request.bundle.duplicate(true)
	for enemy_id in frozen.enemies:
		var source: String = frozen.enemies[enemy_id].get("visual_scene","")
		if source.is_empty(): continue
		var destination = directory+"/overlay/visual_"+enemy_id+".tscn"
		if not freeze_scene(source,destination): return Repo.result(false,"IO_ERROR","无法冻结自定义视觉")
		frozen.enemies[enemy_id].visual_scene = destination
	for arena_id in frozen.arenas:
		var source: String = frozen.arenas[arena_id].scene
		var destination = directory+"/overlay/arena_"+arena_id+".tscn"
		if not freeze_scene(source,destination): return Repo.result(false,"IO_ERROR","无法冻结舞台")
		frozen.arenas[arena_id].scene = destination
	var frozen_rooms := {}
	for room_id in rooms:
		var destination = directory+"/overlay/room_"+room_id+".tscn"
		if not freeze_scene(rooms[room_id],destination): return Repo.result(false,"IO_ERROR","无法冻结房间")
		frozen_rooms[room_id] = destination
	var payload = {"mode":"battle","fixture":"new_game","session_id":id,"target":request.target,"room":request.room,"catalog":directory+"/overlay/rooms.json","battle_catalog":directory+"/overlay/battle.json","seed":0,"token":token}
	for entry in [["overlay/rooms.json",frozen_rooms],["overlay/battle.json",frozen],["owner.json",{"token":token,"editor_pid":OS.get_process_id()}],["request.json",payload]]:
		if not writer._write(directory+"/"+entry[0],JSON.stringify(entry[1])): return Repo.result(false,"IO_ERROR","无法写入冻结数据")
	var pid = 0
	if launch:
		pid = OS.create_process(OS.get_executable_path(),PackedStringArray(["--path",ProjectSettings.globalize_path("res://"),"--resolution","1280x720","--log-file",ProjectSettings.globalize_path(directory+"/logs/runtime.log"),"--","--content-preview="+directory+"/request.json"]))
		if pid <= 0: return Repo.result(false,"IO_ERROR","预览未启动")
	return Repo.result(true,"OK","隔离战斗预览已准备",{"session_id":id,"pid":pid,"directory":directory,"token":token})
static func freeze_scene(source: String, destination: String) -> bool:
	if not Repo.safe_path(destination) or not ResourceLoader.exists(source,"PackedScene"): return false
	var scene = ResourceLoader.load(source,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE).instantiate()
	var packed = PackedScene.new()
	var ok = packed.pack(scene) == OK
	scene.free()
	return ok and ResourceSaver.save(packed,destination) == OK
static func read_context(context: RefCounted) -> void:
	var r: Dictionary = context.request
	var directory: String = context.session_dir
	var owner = Repo.Catalog.read(directory+"/owner.json")
	if r.size() != 9 or r.get("fixture") != "new_game" or r.get("session_id") != directory.get_file() or not Repo.Catalog.valid_id(r.get("session_id","")) or r.get("seed") != 0 or r.get("catalog") != directory+"/overlay/rooms.json" or r.get("battle_catalog") != directory+"/overlay/battle.json" or owner.get("token","") != r.get("token","") or str(r.get("token","")).length() < 16:
		context.valid = false; context.error = "PREVIEW_UNSAFE: 非法战斗会话"; return
	context.rooms = Repo.Catalog.read(r.catalog)
	context.support = Repo.Catalog.read(r.battle_catalog)
	if not context.rooms.has(r.get("room","")) or not context.support.get("encounters",{}).has(r.get("target","")):
		context.valid = false; context.error = "PREVIEW_UNSAFE: 缺失目标"; return
	for path in context.rooms.values():
		if not path is String or not path.begins_with(directory+"/overlay/") or not Repo.safe_path(path):
			context.valid = false; context.error = "PREVIEW_UNSAFE: 非会话房间"; return
	for arena in context.support.get("arenas",{}).values():
		if not arena is Dictionary or not arena.get("scene") is String or not arena.scene.begins_with(directory+"/overlay/") or not Repo.safe_path(arena.scene):
			context.valid = false; context.error = "PREVIEW_UNSAFE: 非会话舞台"; return
	for enemy in context.support.get("enemies",{}).values():
		if not enemy is Dictionary: context.valid = false; context.error = "PREVIEW_UNSAFE: 非法敌人"; return
		var visual = enemy.get("visual_scene","")
		if not visual is String or (not visual.is_empty() and (not visual.begins_with(directory+"/overlay/") or not Repo.safe_path(visual))):
			context.valid = false; context.error = "PREVIEW_UNSAFE: 非会话视觉"; return
	context.room_id = r.room
	context.spawn_id = "default" if r.room in ["tavern","street","office"] else "default_safe"
