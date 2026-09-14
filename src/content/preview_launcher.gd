@tool
extends RefCounted
const Repo = preload("res://src/content/content_repository.gd")
var sessions := {}
func start(request: Dictionary) -> Dictionary:
 if request.get("mode","")=="battle":
  var result=preload("res://src/content/battle_preview.gd").prepare(request)
  if result.ok:sessions[result.payload.session_id]=result.payload
  return result
 var dialogue_mode=request.get("mode","")=="dialogue"
 if dialogue_mode:return start_dialogue(request)
 if not OS.has_feature("editor") or request.keys().size() != 3 or request.get("mode","") != "room" or request.get("fixture","") != "new_game": return Repo.result(false,"PREVIEW_UNSAFE","仅允许已注册房间/新游戏夹具")
 var catalog = Repo.Catalog.read(Repo.DEV+"rooms.json")
 if not catalog.has(request.get("target","")): return Repo.result(false,"PREVIEW_UNSAFE","目标未注册")
 var issues = Repo.new().validate_rooms(catalog,Repo.DEV+"rooms.json")
 if not issues.is_empty(): return Repo.result(false,"PREVIEW_UNSAFE","房间校验失败",{},issues)
 var id = "preview_"+str(Time.get_ticks_usec())+"_"+str(randi())
 var directory = "res://.godot/content_tools/sessions/"+id
 if not Repo.safe_path(directory): return Repo.result(false,"PREVIEW_UNSAFE","会话路径包含链接或越界")
 for child in ["overlay","saves","logs"]:
  if DirAccess.make_dir_recursive_absolute(directory+"/"+child) != OK: return Repo.result(false,"IO_ERROR","无法创建会话")
 var token = (id+str(Time.get_unix_time_from_system())+str(randi())).sha256_text()
 var overlay := {}
 var writer = Repo.new()
 # Freeze NPC documents and room layouts per session; code is shared, data is not live-linked.
 var frozen_definitions := {}
 for room_id in catalog:
  var room=ResourceLoader.load(catalog[room_id],"PackedScene",ResourceLoader.CACHE_MODE_IGNORE).instantiate()
  for child in room.get_children():
   if child.get("definition_path")==null:continue
   var source: String=child.definition_path
   if not frozen_definitions.has(source):
    var target=directory+"/overlay/npcs_"+source.sha256_text().substr(0,16)+".json"
    if not writer._write(target,FileAccess.get_file_as_string(source)):
     room.free();return Repo.result(false,"IO_ERROR","无法冻结角色定义")
    frozen_definitions[source]=target
   child.definition_path=frozen_definitions[source]
  var packed=PackedScene.new()
  var target=directory+"/overlay/"+room_id+".tscn"
  var packed_ok=packed.pack(room)==OK
  room.free()
  if not packed_ok or ResourceSaver.save(packed,target)!=OK:return Repo.result(false,"IO_ERROR","无法冻结场景")
  overlay[room_id]=target
 var payload = {"mode":"room","fixture":"new_game","session_id":id,"target":request.target,"catalog":directory+"/overlay/rooms.json","seed":0,"token":token}
 if not writer._write(payload.catalog,JSON.stringify(overlay)) or not writer._write(directory+"/owner.json",JSON.stringify({"token":token,"editor_pid":OS.get_process_id()})) or not writer._write(directory+"/request.json",JSON.stringify(payload)):
  return Repo.result(false,"IO_ERROR","请求写入失败")
 var args = PackedStringArray(["--path",ProjectSettings.globalize_path("res://"),"--resolution","1280x720","--log-file",ProjectSettings.globalize_path(directory+"/logs/runtime.log"),"--","--content-preview="+directory+"/request.json"])
 var pid = OS.create_process(OS.get_executable_path(),args)
 if pid <= 0: return Repo.result(false,"IO_ERROR","进程未启动")
 sessions[id] = {"session_id":id,"pid":pid,"directory":directory,"token":token}
 return Repo.result(true,"OK","制作预览已启动",sessions[id].duplicate(true),[],true)
func stop(session_id: String) -> Dictionary:
 if not sessions.has(session_id): return Repo.result(false,"PREVIEW_UNSAFE","不是本工具拥有的会话")
 var s = sessions[session_id]
 if not Repo.safe_path(s.directory) or Repo.Catalog.read(s.directory+"/owner.json").get("token","") != s.token: return Repo.result(false,"PREVIEW_UNSAFE","会话所有权不匹配")
 # Cooperative stop: never kill a PID that may have been reused by another application.
 if not Repo.new()._write(s.directory+"/stop.json",JSON.stringify({"token":s.token})): return Repo.result(false,"IO_ERROR","无法停止会话")
 return Repo.result(true,"OK","已请求本会话安全退出",s)

func start_dialogue(request: Dictionary, launch: bool = true) -> Dictionary:
 var Contract=preload("res://src/content/dialogue_contract.gd")
 if not OS.has_feature("editor") or request.keys().size()!=6 or request.get("fixture","") not in preload("res://src/content/dialogue_preview.gd").FIXTURES or request.get("entry","") not in ["当前节点","正式NPC入口"] or not request.get("data") is Dictionary or request.get("target","") not in Contract.paths() or not Repo.safe_path(request.target):return Repo.result(false,"PREVIEW_UNSAFE","非法对白预览请求")
 var issues=Contract.validate(request.data,request.target)
 if not issues.is_empty() or not request.data.has(request.get("node","")):return Repo.result(false,"PREVIEW_UNSAFE","对白入口或草稿无效",{},issues)
 var id="dialogue_"+str(Time.get_ticks_usec())+"_"+str(randi())
 var directory="res://.godot/content_tools/sessions/"+id
 if not Repo.safe_path(directory):return Repo.result(false,"PREVIEW_UNSAFE","不安全会话路径")
 for child in ["overlay","saves","logs"]:
  if DirAccess.make_dir_recursive_absolute(directory+"/"+child)!=OK:return Repo.result(false,"IO_ERROR","不能创建会话")
 var writer=Repo.new();var rooms={}
 for room_id in Repo.Catalog.read(Repo.Catalog.ROOMS):
  var source=Repo.Catalog.read(Repo.Catalog.ROOMS)[room_id]
  var room=ResourceLoader.load(source,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE).instantiate()
  var packed=PackedScene.new();var ok=packed.pack(room)==OK;room.free()
  var target=directory+"/overlay/"+room_id+".tscn"
  if not ok or ResourceSaver.save(packed,target)!=OK:return Repo.result(false,"IO_ERROR","不能冻结房间")
  rooms[room_id]=target
 var nodes={}
 for path in Contract.paths():nodes[path.get_file().get_basename()]=Repo.Catalog.read(path)
 nodes[request.target.get_file().get_basename()]=request.data.duplicate(true)
 var token=(id+str(randi())+str(Time.get_unix_time_from_system())).sha256_text()
 var payload={"mode":"dialogue","fixture":request.fixture,"session_id":id,"target":request.target,"catalog":directory+"/overlay/rooms.json","seed":0,"token":token,"node":request.node,"entry":request.entry,"dialogue_catalog":directory+"/overlay/dialogues.json"}
 var frozen={"documents":nodes,"support":preload("res://src/content/dialogue_preview.gd").support(),"npcs":Repo.Catalog.read(Repo.Catalog.NPCS)}
 if not writer._write(payload.catalog,JSON.stringify(rooms)) or not writer._write(payload.dialogue_catalog,JSON.stringify(frozen)) or not writer._write(directory+"/owner.json",JSON.stringify({"token":token,"editor_pid":OS.get_process_id()})) or not writer._write(directory+"/request.json",JSON.stringify(payload)):return Repo.result(false,"IO_ERROR","冻结请求失败")
 var args=PackedStringArray(["--path",ProjectSettings.globalize_path("res://"),"--resolution","1280x720","--log-file",ProjectSettings.globalize_path(directory+"/logs/runtime.log"),"--","--content-preview="+directory+"/request.json"])
 if not launch:return Repo.result(true,"OK","会话已冻结，尚未启动",{"session_id":id,"directory":directory,"token":token,"args":args})
 var pid=OS.create_process(OS.get_executable_path(),args)
 if pid<=0:return Repo.result(false,"IO_ERROR","预览启动失败")
 sessions[id]={"session_id":id,"pid":pid,"directory":directory,"token":token}
 return Repo.result(true,"OK","真实对白隔离预览已启动",sessions[id],[],true)
