extends SceneTree
func _initialize():
 var repo=preload("res://src/content/content_repository.gd")
 var safe=repo.safe_path("res://.godot/content_tools/link_probe/npcs.json")
 print("JUNCTION_REJECTED=",not safe)
 quit(1 if safe else 0)
