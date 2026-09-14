extends SceneTree
func _initialize():call_deferred("run")
func run():
 var context=root.get_node("GameState").context
 var service=preload("res://src/content/preview_save_service.gd").new(context)
 var r=service.load_save()
 var m=root.get_node("GameState").model
 var ok=r.ok and m.load_from_dict(r.data) and m.get_item_count("cool_tea")==1 and m.xp_total==0 and m.objective_resolutions.has("dev_intro_reward")
 print("B_CROSS_PROCESS_RESTORE ","PASS" if ok else "FAIL",r.get("error",""))
 quit(0 if ok else 1)
