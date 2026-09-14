@tool
extends RefCounted
const Repo = preload("res://src/content/content_repository.gd")
const TEMPLATES = {"柜台":"res://src/world/templates/counter.tscn","NPC":"res://src/world/templates/npc_actor.tscn","交互家具":"res://src/world/templates/prop_actor.tscn","阻挡家具":"res://src/world/templates/blocking_prop.tscn","装饰":"res://src/world/templates/decoration.tscn","出口":"res://src/world/templates/exit_actor.tscn"}
var repository = Repo.new()
func create_npc_definition(request: Dictionary) -> Dictionary:
 var path: String = request.get("path",Repo.DEV+"npcs.json")
 var id: String = request.get("npc_id","")
 if not Repo.Catalog.valid_id(id): return Repo.result(false,"INVALID_VALUE","非法NPC ID")
 var loaded=repository.load_document(path) if FileAccess.file_exists(path) else Repo.result(true,"OK","new",{"data":{}})
 if not loaded.ok:return loaded
 var data=loaded.payload.data
 for domain in [Repo.Catalog.NPCS,Repo.DEV+"npcs.json"]:
  if Repo.Catalog.read(domain).has(id): return Repo.result(false,"DUPLICATE_ID","NPC ID已存在："+id)
 data[id] = request.get("definition",{}).duplicate(true)
 return repository.save_document({"path":path,"data":data},Repo.hash_file(path),not FileAccess.file_exists(path))
func _new_room_path(request: Dictionary) -> Dictionary:
 var id: String = request.get("room_id","")
 var path: String = request.get("path","")
 if not Repo.Catalog.valid_id(id) or not Repo.safe_path(path) or not path.ends_with(".tscn") or not (path.begins_with(Repo.DEV) or path.begins_with("res://content/rooms/")):
  return Repo.result(false,"INVALID_VALUE","房间ID或路径无效")
 if FileAccess.file_exists(path): return Repo.result(false,"EXTERNAL_CONFLICT","目标文件已存在，不覆盖")
 for domain in [Repo.Catalog.ROOMS,Repo.DEV+"rooms.json"]:
  if Repo.Catalog.read(domain).has(id): return Repo.result(false,"DUPLICATE_ID","房间ID已存在")
 return Repo.result(true,"OK","新路径合法")
func create_room(request: Dictionary) -> Dictionary:
 var valid = _new_room_path(request)
 if not valid.ok: return valid
 var source: String = request.get("copy_from","res://src/world/rooms/ground_room_template.tscn")
 if not ResourceLoader.exists(source,"PackedScene"): return Repo.result(false,"MISSING_REFERENCE","底板不存在")
 var room = load(source).instantiate()
 room.room_id = request.room_id
 room.display_name = request.get("display_name",request.room_id)
 room.name = request.room_id
 if not request.has("copy_from"):
  for child in room.get_children():
   if child.has_method("ground_rect"):
    room.remove_child(child);child.free()
  room.get_node("Background").set("room_style","street" if request.get("style","indoor") == "outdoor" else "tavern")
  room.get_node("GroundVisual").street_texture = request.get("style","indoor") == "outdoor"
 for child in room.get_children():
  if child.get("placement_id") != null:
   child.placement_id = request.room_id+"_"+str(child.name).to_snake_case()
   if child.get("npc_id") != null or child.get("target_room_id") != null: child.interaction_id = child.placement_id
  if child.get("target_room_id") != null: child.target_room_id = ""
 var packed = PackedScene.new()
 var packed_error = packed.pack(room)
 room.free()
 if packed_error != OK: return Repo.result(false,"IO_ERROR","房间打包失败")
 if DirAccess.make_dir_recursive_absolute(request.path.get_base_dir()) != OK: return Repo.result(false,"IO_ERROR","无法创建目录")
 if FileAccess.file_exists(request.path): return Repo.result(false,"EXTERNAL_CONFLICT","目标刚被创建")
 if ResourceSaver.save(packed,request.path) != OK: return Repo.result(false,"IO_ERROR","场景保存失败")
 return Repo.result(true,"OK","已创建未注册草稿；设置出口后发布候选目录",{"path":request.path},[],true)
func make_placement(kind: String,id: String,npc: String = "",definition_path: String = Repo.Catalog.NPCS) -> Node2D:
 if not TEMPLATES.has(kind) or not Repo.Catalog.valid_id(id): return null
 var node = load(TEMPLATES[kind]).instantiate()
 node.placement_id = id
 node.name = id
 if kind in ["NPC","出口"]: node.interaction_id = id
 if kind == "NPC":
  node.npc_id = npc
  node.definition_path = definition_path
 if kind in ["阻挡家具","交互家具"]:
  node.footprint = Rect2(-60,-32,120,32)
  node.get_node("Base/CollisionShape2D").shape = RectangleShape2D.new()
  node.get_node("Base/CollisionShape2D").shape.size = Vector2(120,32)
  node.get_node("Base/CollisionShape2D").position = Vector2(0,-16)
 node.position = Vector2(1100,428) if kind == "出口" else (Vector2(380,500) if kind == "NPC" else Vector2(600,550))
 return node
func publish_rooms(candidates: Dictionary,path: String,expected_hash: String) -> Dictionary:
 var loaded=repository.load_document(path) if FileAccess.file_exists(path) else Repo.result(true,"OK","new",{"data":{}})
 if not loaded.ok:return loaded
 var merged=loaded.payload.data
 for id in candidates:
  if merged.has(id) and merged[id] != candidates[id]: return Repo.result(false,"DUPLICATE_ID","房间ID对应不同场景")
  merged[id] = candidates[id]
 return repository.save_document({"path":path,"data":merged},expected_hash,not FileAccess.file_exists(path))
