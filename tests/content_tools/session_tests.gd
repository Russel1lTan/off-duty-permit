extends SceneTree
const Launcher=preload("res://src/content/preview_launcher.gd")
const Repo=preload("res://src/content/content_repository.gd")
var failed:=0
var passed:=0
func _initialize():call_deferred("run")
func check(ok: bool,label: String):
 if ok:passed+=1
 else:failed+=1
 print("PASS " if ok else "FAIL ",label)
func run():
 var target="dev_indoor_room"
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--target="):target=arg.trim_prefix("--target=")
 var watched=["user://save/slot.json",OS.get_executable_path().get_base_dir()+"/save/slot.json","res://content/rooms.json","res://content/npcs.json"]
 var hashes={}
 for path in watched:hashes[path]=Repo.hash_file(path)
 var launcher=Launcher.new()
 var first=launcher.start({"mode":"room","target":target,"fixture":"new_game"})
 var second=launcher.start({"mode":"room","target":target,"fixture":"new_game"})
 check(first.ok and second.ok,"F126A-24 two real preview processes launched")
 if not first.ok or not second.ok:print(first,second);quit(1);return
 var one=first.payload;var two=second.payload
 check(one.session_id!=two.session_id and one.pid!=two.pid,"F126A-24 sessions and process IDs unique")
 for i in 120:
  if FileAccess.file_exists(one.directory+"/running.json") and FileAccess.file_exists(two.directory+"/running.json"):break
  await create_timer(0.1).timeout
 for s in [one,two]:
  var owner=Repo.Catalog.read(s.directory+"/running.json")
  check(owner.get("pid",0)==s.pid and owner.get("token","")==s.token,"F126G-08 private world owns exact process and token")
  check(not FileAccess.file_exists(s.directory+"/saves/slot.json"),"F126G-08 fresh preview never autosaves production fixture")
 check(launcher.stop(one.session_id).ok,"F126A-24 cooperative close first session")
 await create_timer(1.2).timeout
 check(not OS.is_process_running(one.pid) and OS.is_process_running(two.pid),"F126A-24 stopping one leaves other alive")
 var owner=Repo.Catalog.read(two.directory+"/running.json")
 if owner.get("pid",0)==two.pid and owner.get("token","")==two.token:
  OS.kill(two.pid)
 await create_timer(0.3).timeout
 check(not OS.is_process_running(two.pid),"F126G-08 owned preview crash injected")
 for path in watched:check(Repo.hash_file(path)==hashes[path],"F126G-08 untouched production/portable "+path)
 var request=Repo.Catalog.read(one.directory+"/request.json")
 var file=FileAccess.open("res://artifacts/last-preview-request.txt",FileAccess.WRITE);file.store_string(one.directory+"/request.json");file.close()
 print("SESSION_ONE ",JSON.stringify(one));print("SESSION_TWO ",JSON.stringify(two))
 print("SUMMARY passed=",passed," failed=",failed)
 quit(1 if failed else 0)
