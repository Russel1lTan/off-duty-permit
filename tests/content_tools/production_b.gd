extends SceneTree
const Harness=preload("res://tests/f12_5_tests.gd")
const Repo=preload("res://src/content/content_repository.gd")
var passed=0
var failed=0
func check(ok:bool,label:String):
 if ok:passed+=1
 else:failed+=1
 print("PASS " if ok else "FAIL ",label)
func _initialize():call_deferred("run")
func run():
 var h=Harness.new();h.tree=self;h.report=check
 h.world=preload("res://src/world/world.tscn").instantiate();h.world.start_with_title=false
 h.world.save_directory="res://artifacts/b-production-save";root.add_child(h.world);await h.frames(12)
 var w=h.world;var m=w.model
 await h.walk_target("barkeep");await h.tap(KEY_E);await h.choose("goto")
 check("柜子比老板还准时上锁" in w.modal.body.text,"B32 real NPC shows UI-authored prose")
 var path="res://content/dialogues/barkeep.json";var raw=FileAccess.get_file_as_string(path)
 var old=w.modal.body.text;var d=Repo.Catalog.read(path)
 # Only allowed in our isolated editor QA copy; never edit the user's live dialogue concurrently.
 if "F12_6B" in ProjectSettings.globalize_path("res://") and "/artifacts/" in ProjectSettings.globalize_path("res://"):
  d.why.text="下一次交谈才读取的新文字。";Repo.new()._write(path,JSON.stringify(d))
  await h.frames(5);check(w.modal.body.text==old,"B31 live dialogue snapshot unchanged by external save")
  await h.tap(KEY_ESCAPE);await h.tap(KEY_E);await h.choose("goto")
  check(w.modal.body.text==d.why.text,"B31 next actual conversation reloads authority")
  Repo.new()._write(path,raw)
 await h.tap(KEY_ESCAPE);await h.tap(KEY_E);await h.choose("borrow_key")
 check(m.has_item("cabinet_key"),"B32 original borrow transaction")
 await h.tap(KEY_ESCAPE);await h.tap(KEY_E);await h.choose("supplies")
 check(m.get_item_count("cool_tea")==2,"B32 original supplies transaction")
 await h.tap(KEY_ESCAPE);await h.tap(KEY_E);await h.choose("rest")
 check(m.player.hp==m.player.max_hp,"B32 original rest")
 await h.tap(KEY_ESCAPE)
 var shots="res://artifacts/b-production";DirAccess.make_dir_recursive_absolute(shots)
 await h.tap(KEY_E);await h.choose("goto")
 for size in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
  root.size=size;await h.frames(3)
  if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(shots+"/"+str(size.x)+".png")
 await h.tap(KEY_ESCAPE)
 check(w.menu.save_current().ok,"B33 production save remains root6 schema5")
 w.queue_free();await h.frames();print("B_PRODUCTION_RESULT passed=",passed," failed=",failed);quit(1 if failed else 0)
