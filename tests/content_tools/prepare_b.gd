extends SceneTree
func _initialize():call_deferred("run")
func run():
 var launcher=preload("res://src/content/preview_launcher.gd").new()
 var target="res://examples/content_authoring/dialogues/dev_frontdesk.json"
 var data=preload("res://src/content/authoring_catalog.gd").read(target)
 var fixture=OS.get_cmdline_user_args()[0]
 var r=launcher.start_dialogue({"mode":"dialogue","target":target,"node":"start","fixture":fixture,"entry":"当前节点","data":data},false)
 if not r.ok:print(r);quit(1);return
 var f=FileAccess.open("res://artifacts/b-request.txt",FileAccess.WRITE);f.store_string(r.payload.directory+"/request.json");f.close()
 print(r.payload.directory);quit()
