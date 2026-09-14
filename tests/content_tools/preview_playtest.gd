extends SceneTree
const Harness = preload("res://tests/f12_5_tests.gd")
const Repo = preload("res://src/content/content_repository.gd")
var passed := 0
var failed := 0
func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> void:
 if ok:passed+=1
 else:failed+=1
 print("PASS " if ok else "FAIL ",label)
func run() -> void:
 var context=root.get_node("GameState").context
 check(context.active and context.valid,"F126G-08 context validated before world/save construction")
 if not context.valid:quit(1);return
 var watched=["user://save/slot.json",OS.get_executable_path().get_base_dir()+"/save/slot.json"]
 var hashes={}
 for path in watched:hashes[path]=Repo.hash_file(path)
 var h=Harness.new();h.tree=self;h.report=check
 h.world=preload("res://src/world/world.tscn").instantiate()
 root.add_child(h.world)
 await h.frames(20)
 check(h.world.menu.service.directory==ProjectSettings.globalize_path(context.session_dir+"/saves"),"F126A-24 explicit session save path beats portable flag")
 check(h.world.model.inventory.is_empty() and h.world.model.xp_total==0,"F126G-08 preview starts fresh rather than production save")
 var initial=context.room_id
 var rooms=context.rooms.keys()
 var shots="res://artifacts/content-preview"
 DirAccess.make_dir_recursive_absolute(shots)
 for route_index in 3:
  var room=h.world.room
  check(room.room_id==context.room_id,"F126A-19 data catalog routes actual room")
  var npc=null
  var exit=null
  for child in room.get_children():
   if child.get("npc_id")!=null and npc==null:npc=child
   if child.get("target_room_id")!=null:exit=child
  check(npc!=null and exit!=null,"F126A-13 UI-created room contains real NPC and exit")
  if npc==null or exit==null:quit(1);return
  var before=h.world.model.to_save_dict()
  await h.walk_target(npc.interaction_id)
  await h.tap(KEY_E)
  check(h.world.modal.visible,"F126A-03 actual NPC conversation")
  await h.tap(KEY_ESCAPE)
  if route_index==0:
   var collision=npc.get_node("Base/CollisionShape2D").shape
   var original_position=npc.position
   npc.visible=false;await h.frames(3);await h.tap(KEY_E)
   check(not h.world.modal.visible and h.world.selector.target!=npc,"F126A-12 hidden focused NPC cannot interact")
   npc.visible=true;await h.frames(3)
   var twin=preload("res://src/world/templates/npc_actor.tscn").instantiate()
   twin.npc_id=npc.npc_id;twin.definition_path=npc.definition_path;twin.placement_id="runtime_twin";twin.interaction_id="runtime_twin";twin.position=Vector2(900,580)
   room.add_child(twin);await h.frames(3)
   await h.walk_target(twin.interaction_id);await h.tap(KEY_E)
   check(h.world.modal.visible,"F126A-03 second instance shares definition but opens independent conversation")
   await h.tap(KEY_ESCAPE);twin.queue_free();await h.frames(3)
   await h.walk_target(npc.interaction_id);await h.tap(KEY_E)
   check(h.world.modal.visible and npc.position==original_position and npc.get_node("Base/CollisionShape2D").shape==collision,"F126A-03 first instance still works after twin removed")
   await h.tap(KEY_ESCAPE)
   if not npc.access_anchor.is_empty():
    check(h.world.player.position.distance_to(npc.get_access_points()[0])<npc.radius,"F126A-09 actual counter-front marker interaction")
    await h.walk_point(Vector2(380,460));await h.tap(KEY_E)
    check(not h.world.modal.visible,"F126A-09 counter blocks far-side interaction")
    await h.walk_target(npc.interaction_id)
  check(h.world.model.to_save_dict()==before,"F126A-32 sample greeting grants no production rewards")
  for size in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
   root.size=size;await h.frames(3)
   if DisplayServer.get_name()!="headless":
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(shots+"/"+str(route_index)+"-"+str(size.x)+".png")
  await h.walk_point(Vector2(600,610))
  check(h.world.player.position.y>600,"F126A-14 actual route around front of table")
  await h.walk_target(exit.interaction_id)
  await h.tap(KEY_E)
  var wanted=exit.target_room_id
  await h.choose("authoring_travel")
  for i in 90:
   if not h.world.router.transitioning:break
   await h.frames(1)
  check(context.room_id==wanted and not h.world.player.input_locked,"F126A-13 actual E door transition restores exploration")
  check(h.world.room.is_safe_foot_position(h.world.player.position),"F126A-17 safe spawn after route")
 # Use original reward transaction inside this private model; game save schema remains unchanged.
 var reward=h.world.model.grant_supplies()
 check(reward.ok,"F126G-08 original reward transaction executes only in preview model")
 var saved=h.world.menu.save_current()
 check(saved.ok and FileAccess.file_exists(context.session_dir+"/saves/slot.json"),"F126G-08 save creates only session slot")
 check(h.world.menu.service.load_save().ok,"F126G-06 preview save reuses real save validator")
 check(Repo.Catalog.read("res://content/rooms.json").keys()==["tavern","street","office"],"F126A-32 production catalog excludes sample rooms")
 for path in watched:check(Repo.hash_file(path)==hashes[path],"F126G-08 reward/save leaves formal path unchanged "+path)
 h.world.queue_free();await h.frames()
 print("SUMMARY passed=",passed," failed=",failed)
 quit(1 if failed else 0)
