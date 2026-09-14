@tool
extends RefCounted
const Catalog = preload("res://src/content/authoring_catalog.gd")
const DEV = "res://examples/content_authoring/"
var fault := "" # Dependency fault injection used only by isolated authoring tests.
static func result(ok: bool,code: String,message: String,payload: Dictionary = {},issues: Array = [],changed: bool = false) -> Dictionary:
 return {"ok":ok,"code":code,"message":message,"changed":changed,"issues":issues,"payload":payload}
static func safe_path(path: String) -> bool:
 if not path.begins_with("res://") or ".." in path or "\\" in path: return false
 if not (path.begins_with("res://content/") or path.begins_with(DEV) or path.begins_with("res://.godot/content_tools/")): return false
 var absolute = ProjectSettings.globalize_path(path)
 var current = absolute
 while current.length() >= ProjectSettings.globalize_path("res://").trim_suffix("/").length():
  var dir = DirAccess.open(current.get_base_dir())
  if dir != null and dir.is_link(current.get_file()): return false
  var parent = current.get_base_dir()
  if parent == current: break
  current = parent
 return true
static func hash_file(path: String) -> String:
 return FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""
func load_document(path: String) -> Dictionary:
 if not safe_path(path): return result(false,"PREVIEW_UNSAFE","路径不在内容域")
 if not FileAccess.file_exists(path): return result(false,"IO_ERROR","文件不存在："+path)
 var raw = FileAccess.get_file_as_string(path)
 var parser = JSON.new()
 if parser.parse(raw) != OK or not parser.data is Dictionary: return result(false,"INVALID_VALUE","JSON错误（行%d）："%parser.get_error_line()+parser.get_error_message())
 var duplicate=duplicate_json_key(raw)
 if not duplicate.is_empty():return result(false,"DUPLICATE_ID","JSON重复键："+duplicate)
 return result(true,"OK","已读取",{"path":path,"source_hash":hash_file(path),"data":parser.data,"format":"json","dirty":false})
func validate_document(document: Dictionary) -> Array:
 var path: String = document.get("path","")
 var data = document.get("data",{})
 if not data is Dictionary: return [Catalog.issue("INVALID_VALUE",path,"","data","需要JSON对象")]
 if "/dialogues/" in path: return preload("res://src/content/dialogue_contract.gd").validate(data,path)
 if path.get_file().get_basename() in ["enemies","encounters","arenas"]: return preload("res://src/content/combat_contract.gd").validate(data,path)
 if path.get_file() == "rooms.json": return validate_rooms(data,path)
 return Catalog.npc_issues(data,path)
func validate_rooms(rooms: Dictionary,path: String,definitions_seen: Dictionary = {}) -> Array:
 var issues := []
 var loaded := {}
 var encounter_placements := {}
 var encounter_catalog = preload("res://src/content/combat_contract.gd").catalog_for("res://content/encounters.json",Catalog.read("res://content/encounters.json")) if path == Catalog.ROOMS else preload("res://src/content/combat_contract.gd").catalog_for(DEV+"combat/encounters.json",Catalog.read(DEV+"combat/encounters.json"))
 for id in rooms:
  var resource = rooms[id]
  if not Catalog.valid_id(id) or not resource is String or not resource.begins_with("res://") or ".." in resource or not ResourceLoader.exists(resource,"PackedScene"):
   issues.append(Catalog.issue("MISSING_REFERENCE",path,id,"scene","房间ID或场景无效"));continue
  if path == Catalog.ROOMS and (id.begins_with("dev_") or resource.begins_with(DEV)):
   issues.append(Catalog.issue("PREVIEW_UNSAFE",path,id,"scene","制作样例不能发布正式目录"));continue
  var room = ResourceLoader.load(resource,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE).instantiate()
  loaded[id] = room
  if not room.has_method("find_spawn") or not room.has_method("is_safe_foot_position"):
   issues.append(Catalog.issue("INVALID_VALUE",resource,id,"root","缺少地面房间契约"));continue
  var production: bool = resource.begins_with("res://src/world/rooms/")
  if not production and room.get("room_id") != id: issues.append(Catalog.issue("INVALID_VALUE",resource,id,"room_id","场景与注册ID不一致"))
  if room.find_spawn("default" if production else "default_safe") == null: issues.append(Catalog.issue("INVALID_VALUE",resource,id,"Entrances/default_safe","缺少安全默认入口"))
  var placements := {}
  for child in room.get_children():
   if child.get("encounter_id") != null:
    var encounter_id: String=child.encounter_id
    if not encounter_catalog.encounters.has(encounter_id):issues.append(Catalog.issue("MISSING_REFERENCE",resource,str(child.name),"encounter_id","遭遇未注册"))
    if encounter_placements.has(encounter_id) and not (encounter_placements[encounter_id] and child.shared_encounter):issues.append(Catalog.issue("DUPLICATE_ID",resource,str(child.name),"encounter_id","重复遭遇入口需要双方显式shared"))
    encounter_placements[encounter_id]=child.shared_encounter
   if child.get("placement_id") != null:
    var placement: String = child.placement_id
    if not Catalog.valid_id(placement) or placements.has(placement): issues.append(Catalog.issue("DUPLICATE_ID",resource,placement,"placement_id","摆放ID为空/非法/重复"))
    placements[placement] = true
   if child.has_method("get_access_points") and child.get("interaction_id") != "":
    for anchor in child.get_access_points():
     if not room.is_safe_foot_position(anchor): issues.append(Catalog.issue("INVALID_VALUE",resource,str(child.name),"Access","接近点在底座或地面外"))
   if child.get("npc_id") != null:
    if not safe_path(child.definition_path) or (path==Catalog.ROOMS and child.definition_path.begins_with(DEV)):
     issues.append(Catalog.issue("PREVIEW_UNSAFE",resource,str(child.name),"definition_path","定义路径不安全或正式场景引用制作内容"));continue
    if definitions_seen.has(child.npc_id) and definitions_seen[child.npc_id] != child.definition_path:
     issues.append(Catalog.issue("DUPLICATE_ID",resource,child.npc_id,"definition_path","同一NPC ID来自不同定义文件"))
    definitions_seen[child.npc_id] = child.definition_path
    var definitions = Catalog.read(child.definition_path)
    if not definitions.has(child.npc_id): issues.append(Catalog.issue("MISSING_REFERENCE",resource,str(child.name),"npc_id","角色定义不存在"))
    issues.append_array(Catalog.npc_issues(definitions,child.definition_path))
  var entrances = room.get_node_or_null("Entrances")
  if entrances != null:
   for marker in entrances.get_children():
    if not marker is Marker2D or not room.is_safe_foot_position(marker.position): issues.append(Catalog.issue("INVALID_VALUE",resource,str(marker.name),"position","非法出生点"))
 for id in loaded:
  var room = loaded[id]
  for child in room.get_children():
   if child.get("target_room_id") == null: continue
   if child.entry_condition not in ["always","gate_resolved"]:issues.append(Catalog.issue("UNSUPPORTED_OPERATION",rooms[id],str(child.name),"entry_condition","未知出口条件"))
   var target: String = child.target_room_id
   if not loaded.has(target) or not loaded[target].has_method("find_spawn") or loaded[target].find_spawn(child.target_spawn_id) == null:
    issues.append(Catalog.issue("MISSING_REFERENCE",rooms[id],str(child.name),"target_room_id/target_spawn_id","出口未连接或目标入口无效"))
 for room in loaded.values(): room.free()
 return issues
func _write(path: String,text: String) -> bool:
 if fault == "write": return false
 var file = FileAccess.open(path,FileAccess.WRITE)
 if file == null: return false
 file.store_string(text);file.flush()
 var ok = file.get_error() == OK
 file.close()
 return ok
func _replace(from: String,to: String) -> Error:
 return ERR_CANT_CREATE if fault == "replace" else DirAccess.rename_absolute(from,to)
func save_document(document: Dictionary,expected_hash: String,create: bool = false) -> Dictionary:
 var path: String = document.get("path","")
 if not safe_path(path): return result(false,"PREVIEW_UNSAFE","拒绝不安全路径")
 var issues = validate_document(document)
 if not issues.is_empty(): return result(false,issues[0].code,"校验失败，磁盘未改变",{},issues)
 var current = hash_file(path)
 if (create and FileAccess.file_exists(path)) or (not create and (current.is_empty() or current != expected_hash)):
  return result(false,"EXTERNAL_CONFLICT","磁盘内容已变化；保留草稿，取消／另存／显式重载",{"path":path,"loaded_hash":expected_hash,"current_hash":current})
 var text = JSON.stringify(document.data,"	")+"\n"
 if FileAccess.file_exists(path) and FileAccess.get_file_as_string(path) == text: return result(true,"NO_CHANGE","无变化",document)
 if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK: return result(false,"IO_ERROR","无法创建目录")
 var temp = path+".authoring-"+str(Time.get_ticks_usec())+".tmp"
 if not _write(temp,text) or not JSON.parse_string(FileAccess.get_file_as_string(temp)) is Dictionary:
  return result(false,"IO_ERROR","临时写入失败，原件保留",{"temporary":temp})
 if hash_file(path) != current: return result(false,"EXTERNAL_CONFLICT","替换前检测到外部变化",{"temporary":temp})
 if not current.is_empty():
  var backup_dir = "res://.godot/content_tools/backups"
  DirAccess.make_dir_recursive_absolute(backup_dir)
  var backup = backup_dir.path_join(current+".json")
  if not FileAccess.file_exists(backup) and not _write(backup,FileAccess.get_file_as_string(path)): return result(false,"IO_ERROR","备份失败，原件保留")
 if _replace(temp,path) != OK: return result(false,"IO_ERROR","替换失败，旧文件和草稿保留",{"temporary":temp})
 var saved = load_document(path)
 if not saved.ok or FileAccess.get_file_as_string(path) != text: return result(false,"IO_ERROR","提交后核验失败")
 saved.changed = true
 return saved
func list_ids(kind: String,scope: String = "production") -> Array:
 var path = (DEV if scope == "dev" else "res://content/")+kind+".json"
 return Catalog.read(path).keys()
func find_references(kind: String,id: String) -> Array:
 var found := []
 for path in [Catalog.NPCS,DEV+"npcs.json"]:
  for npc in Catalog.read(path):
   var d = Catalog.read(path)[npc]
   if kind == "dialogue" and d.get("dialogue_id","") == id: found.append({"file":path,"object_id":npc,"field":"dialogue_id"})
 return found

static func duplicate_json_key(raw:String) -> String:
 # JSON.parse has already checked syntax. Preserve escaped key identity before a
 # Dictionary could silently collapse duplicate node/choice fields.
 var objects=[];var i=0
 while i<raw.length():
  var ch=raw[i]
  if ch=="{":objects.append({})
  elif ch=="}":objects.pop_back()
  elif ch=='"':
   var start=i;i+=1
   while i<raw.length():
    if raw[i]=="\\":i+=2;continue
    if raw[i]=='"':break
    i+=1
   var after=i+1
   while after<raw.length() and raw[after] in [" ","\t","\n","\r"]:after+=1
   if after<raw.length() and raw[after]==":" and not objects.is_empty():
    var key=JSON.parse_string(raw.substr(start,i-start+1))
    if objects[-1].has(key):return str(key)
    objects[-1][key]=true
  i+=1
 return ""
