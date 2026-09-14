@tool
extends RefCounted
const Repo = preload("res://src/content/content_repository.gd")
var sessions := {}
func start(request: Dictionary) -> Dictionary:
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
