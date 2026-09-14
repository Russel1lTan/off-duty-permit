extends "res://src/core/save_service.gd"
var context
func _init(session_context) -> void:
 context = session_context
 super(context.session_dir+"/saves")
 validation_catalog=context.registry
func save_snapshot(data: Dictionary) -> Dictionary:
 var result = super.save_snapshot(data)
 if result.ok:
  var file = FileAccess.open(directory.path_join("location.json"),FileAccess.WRITE)
  if file != null:
   file.store_string(JSON.stringify({"room_id":context.room_id,"spawn_id":context.spawn_id}));file.close()
 return result
func load_save() -> Dictionary:
 var result = super.load_save()
 if result.ok:
  var location = preload("res://src/content/authoring_catalog.gd").read(directory.path_join("location.json"))
  if context.rooms.has(location.get("room_id","")):
   context.room_id = location.room_id
   context.spawn_id = location.get("spawn_id","default_safe")
 return result
