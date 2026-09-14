extends SceneTree
func _initialize() -> void:
 var exists = ResourceLoader.exists("res://src/content/content_repository.gd")
 print("PASS repository exists" if exists else "FAIL F126A-20 protected authoring repository missing")
 quit(0 if exists else 1)
