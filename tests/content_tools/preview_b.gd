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
 var c=root.get_node("GameState").context
 check(c.active and c.valid and c.request.mode=="dialogue","B28 valid dialogue context before world")
 if not c.valid:quit(1);return
 var watched=["user://save/slot.json",OS.get_executable_path().get_base_dir()+"/save/slot.json",c.request.target]
 var hashes={}
 for p in watched:hashes[p]=Repo.hash_file(p)
 var h=Harness.new();h.tree=self;h.report=check;h.world=preload("res://src/world/world.tscn").instantiate();root.add_child(h.world);await h.frames(20)
 var w=h.world;var m=w.model
 check(w.modal.visible and w.dialogue_id=="dev_frontdesk","B28 original runtime displays frozen draft")
 check(w.modal.body.text==c.dialogues.dev_frontdesk.start.text,"B28 exact overlay text")
 check(w.menu.service.directory==ProjectSettings.globalize_path(c.session_dir+"/saves"),"G08 portable cannot override private path")
 check(not w.menu.save_current().ok,"B33 dialogue blocks save")
 var foot=w.player.position
 await h.tap(KEY_D);await h.tap(KEY_E)
 check(w.player.position==foot and w.modal.visible,"B35 editor preview modal locks exploration")
 var observe=null
 var reward=null
 for b in w.modal.options_box.get_children():
  if "观察" in b.text:observe=b
  if "领取凉茶" in b.text:reward=b
 check(observe!=null and reward!=null,"B29 real conditional and reward buttons")
 check(observe.disabled==(m.get_effective_stats().effective.wits<3),"B15 actual button uses existing check")
 check(reward.disabled==m.objective_resolutions.has("dev_intro_reward"),"B29 actual claimed state")
 var shots="res://artifacts/b-preview/"+c.request.fixture;DirAccess.make_dir_recursive_absolute(shots)
 for size in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
  root.size=size;await h.frames(3)
  if DisplayServer.get_name()!="headless":
   await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(shots+"/"+str(size.x)+".png")
 if not reward.disabled:
  reward.grab_focus();await h.tap(KEY_ENTER);await h.frames(3)
  # Stale real button signal cannot repeat the transaction.
  if is_instance_valid(reward):reward.pressed.emit()
  check(m.get_item_count("cool_tea")==1 and m.xp_total==0,"B12/13 actual UI reward once XP0")
  await h.tap(KEY_ESCAPE)
  w.show_dialogue("start","dev_frontdesk");await h.frames()
  for b in w.modal.options_box.get_children():
   if "领取凉茶" in b.text:check(b.disabled,"B13 another entry sees existing source")
 await h.tap(KEY_ESCAPE)
 check(not w.player.input_locked,"B16 close restores exploration")
 # Stale conditions are checked again at confirmation, before any mutation.
 var d={"speaker":"测试","text":"状态改变测试","options":[{"id":"guarded","text":"观察","action":"goto","next":"start","check_id":"dev_observe_wits3"}]}
 m.statuses= m.Status.new();m.grant_status_supplies();m.try_use_item("mint_tea","exploration","stale:tea")
 w.dialogues.stale={"start":d};w.show_dialogue("start","stale");await h.frames()
 var old=m.to_save_dict();m.statuses=m.Status.new();m.refresh_stats()
 var stale=w.modal.options_box.get_child(0)
 if not stale.disabled:
  stale.grab_focus();await h.tap(KEY_ENTER)
  check("条件已变化" in w.modal.heading.text,"B14 execution rechecks changed stats")
 await h.tap(KEY_ESCAPE)
 var saved=w.menu.save_current()
 check(saved.ok,"B30 real preview save after close "+str(saved))
 check(w.menu.service.load_save().ok,"B30 reload private source ledger")
 for p in watched:check(Repo.hash_file(p)==hashes[p],"G08 original unchanged "+p)
 var f=FileAccess.open(c.session_dir+"/logs/test-result.json",FileAccess.WRITE);f.store_string(JSON.stringify({"passed":passed,"failed":failed,"fixture":c.request.fixture,"save":c.session_dir+"/saves/slot.json","pid":OS.get_process_id(),"token":c.request.token}));f.close()
 w.queue_free();await h.frames()
 print("B_PREVIEW_RESULT passed=",passed," failed=",failed)
 quit(1 if failed else 0)
