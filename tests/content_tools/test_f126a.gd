extends SceneTree
const Repo = preload("res://src/content/content_repository.gd")
const Factory = preload("res://src/content/template_factory.gd")
const NPC = preload("res://src/world/templates/npc_actor.tscn")
const Launcher = preload("res://src/content/preview_launcher.gd")
var passed := 0
var failed := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
 if ok: passed+=1
 else: failed+=1
 print("PASS " if ok else "FAIL ",label)
func run() -> void:
 var repo=Repo.new()
 check(Repo.Catalog.npc_issues(Repo.Catalog.read(Repo.Catalog.NPCS),Repo.Catalog.NPCS).is_empty(),"F126A-10 original NPC definitions valid")
 check(repo.validate_rooms(Repo.Catalog.read(Repo.Catalog.ROOMS),Repo.Catalog.ROOMS).is_empty(),"F126A-10/27 production scene bindings and spatial references")
 var path="res://.godot/content_tools/tests/"+str(Time.get_ticks_usec())+"/npcs.json"
 var original=Repo.Catalog.read(Repo.Catalog.NPCS)
 var doc={"path":path,"data":original.duplicate(true)}
 var created=repo.save_document(doc,"",true)
 check(created.ok,"F126A-20 safe initial definition save")
 if not created.ok: print(created);quit(1);return
 var hash=Repo.hash_file(path)
 check(not repo.save_document(doc,"",true).ok and hash==Repo.hash_file(path),"F126A-20 occupied path never overwritten")
 doc.data.barkeep.extra_metadata={"unknown":[1,"kept"]}
 var saved=repo.save_document(doc,hash)
 check(saved.ok and saved.payload.data.barkeep.extra_metadata.unknown[0]==1 and saved.payload.data.barkeep.extra_metadata.unknown[1]=="kept","F126G-02 unknown metadata survives protected save")
 hash=Repo.hash_file(path)
 repo._write(path,JSON.stringify(original))
 check(repo.save_document(doc,hash).code=="EXTERNAL_CONFLICT","F126G-02 external byte conflict preserves draft")
 hash=Repo.hash_file(path)
 repo.fault="write";check(repo.save_document(doc,hash).code=="IO_ERROR" and Repo.hash_file(path)==hash,"F126G-02 temporary write failure leaves original")
 repo.fault="replace";check(repo.save_document(doc,hash).code=="IO_ERROR" and Repo.hash_file(path)==hash,"F126G-02 replacement failure leaves original")
 repo.fault=""
 for bad in ["res://content/../save/npcs.json","user://save/slot.json","C:/outside/npcs.json"]:check(not Repo.safe_path(bad),"F126A-29 reject path "+bad)
 for field in ["position","foot_position","access_anchor","current_hp","inventory"]:
  var invalid=original.duplicate(true);invalid.barkeep[field]=99
  check(not Repo.Catalog.npc_issues(invalid,path).is_empty(),"F126A-28 definition rejects "+field)
 for field in ["visual_scene","dialogue_id","visibility_condition"]:
  var invalid=original.duplicate(true);invalid.barkeep[field]="unknown_reference"
  check(not Repo.Catalog.npc_issues(invalid,path).is_empty(),"F126A-25 reject bad "+field)
 for bad in [null,17,"invalid",[],[null],[12],[{}]]:
  var invalid=original.duplicate(true);invalid.barkeep.entry_rules=bad
  check(not Repo.Catalog.npc_issues(invalid,path).is_empty(),"F126A-20 malformed entry rules rejected without runtime error")
 var broken_path=path.get_base_dir()+"/broken.json"
 repo._write(broken_path,"{broken")
 var broken_hash=Repo.hash_file(broken_path)
 check(not Factory.new().create_npc_definition({"path":broken_path,"npc_id":"new_person","definition":original.barkeep}).ok and Repo.hash_file(broken_path)==broken_hash,"F126A-20 broken existing JSON never replaced with empty catalog")
 var empty=original.duplicate(true);empty.barkeep.dialogue_id=""
 check(Repo.Catalog.npc_issues(empty,path).is_empty(),"F126A-25 empty dialogue valid inspect-only")
 var factory=Factory.new()
 check(factory.create_npc_definition({"npc_id":"barkeep","definition":{}}).code=="DUPLICATE_ID","F126A-04 duplicate definition identity blocked globally")
 check(factory.create_room({"room_id":"bad","path":"res://src/world/rooms/tavern.tscn"}).ok==false,"F126A-20 cannot overwrite production room")
 var one=NPC.instantiate();var two=NPC.instantiate()
 one.placement_id="first";two.placement_id="second"
 root.add_child(one);root.add_child(two)
 await process_frame;await process_frame
 check(one.definition==two.definition and one.definition!= {},"F126A-03 shared static definition")
 one.definition["temporary_probe"]=true
 check(not two.definition.has("temporary_probe"),"F126A-03 deep independent loaded snapshot")
 var private_def=original.duplicate(true);private_def.barkeep.visibility_condition="gate_resolved"
 repo._write(path,JSON.stringify(private_def));one.definition_path=path
 var state=GameStateModel.new();one.bind_state(state)
 check(not one.visible and not one.enabled,"F126A-12 definition condition hides and disables NPC")
 private_def.barkeep.visibility_condition="always";repo._write(path,JSON.stringify(private_def));one.bind_state(state)
 check(one.visible and one.enabled,"F126A-12 reappearing definition restores interaction")
 var p=one.position;var shape=one.get_node("Base/CollisionShape2D").shape;var access=one.get_node("Access").position
 one.initial_facing=1;one.refresh_definition()
 check(one.position==p and one.get_node("Base/CollisionShape2D").shape==shape and one.get_node("Access").position==access,"F126A-07 flip only visual")
 check(shape!=two.get_node("Base/CollisionShape2D").shape,"F126A-15 foot shape local to instance")
 var count=one.get_child_count()
 for i in 5:one.refresh_definition();await process_frame
 check(one.get_child_count()==count and one.npc_id=="barkeep" and one.placement_id=="first","F126A-05 refresh no duplicated visuals or ID mutation")
 var packed=PackedScene.new();packed.pack(one)
 var roundtrip=packed.instantiate()
 check(roundtrip.npc_id==one.npc_id and roundtrip.get_node_or_null("VisualRoot")==null,"F126A-02 transient visual never serialized")
 roundtrip.free();one.queue_free();two.queue_free();await process_frame
 var malformed={"dev_bad":"res://src/world/templates/npc_actor.tscn"}
 check(not repo.validate_rooms(malformed,path).is_empty(),"F126A-16 non-room registration rejected")
 var deleted_hash=Repo.hash_file(path)
 DirAccess.rename_absolute(path,path+".test_deleted")
 check(repo.save_document(doc,deleted_hash).code=="EXTERNAL_CONFLICT","F126G-02 externally deleted file not recreated")
 var launcher=Launcher.new()
 for request in [{},{"mode":"battle","fixture":"new_game","target":"tavern"},{"mode":"room","fixture":"new_game","target":"does_not_exist"}]:
  check(launcher.start(request).code=="PREVIEW_UNSAFE","F126A-29 invalid preview never starts production")
 check(launcher.stop("not_owned").code=="PREVIEW_UNSAFE","F126A-24 foreign session stop rejected")
 var room=preload("res://src/world/rooms/ground_room_template.tscn").instantiate()
 room.room_id="dev_space_probe"
 for child in room.get_children():
  if child.has_method("ground_rect"):room.remove_child(child);child.free()
 var table=factory.make_placement("阻挡家具","table_one")
 var table2=factory.make_placement("阻挡家具","table_two")
 table2.position=Vector2(800,550);room.add_child(table);room.add_child(table2);table.owner=room;table2.owner=room
 table.get_node("Base/CollisionShape2D").shape.size=Vector2(170,40)
 check(table.ground_rect().size==Vector2(170,40) and table2.ground_rect().size==Vector2(120,32),"F126A-15 modified actual shape affects only local obstacle")
 check(not room.is_safe_foot_position(table.position) and not room.is_safe_foot_position(Vector2(2,2)),"F126A-17 base and off-ground spawn rejected")
 var temp_scene=path.get_base_dir()+"/room.tscn"
 var scene=PackedScene.new();scene.pack(room);ResourceSaver.save(scene,temp_scene);room.free()
 var rooms={"dev_space_probe":temp_scene}
 check(repo.validate_rooms(rooms,path).is_empty(),"F126A-16 safe template is valid")
 var copy_path="res://examples/content_authoring/test_copy_"+str(Time.get_ticks_usec())+".tscn"
 var copied=factory.create_room({"room_id":"dev_copy_probe","path":copy_path,"copy_from":temp_scene})
 check(copied.ok,"F126A-18 explicit room copy succeeds")
 if copied.ok:
  var copied_room=load(copy_path).instantiate()
  check(copied_room.room_id=="dev_copy_probe" and copied_room.get_node("table_one").placement_id=="dev_copy_probe_table_one","F126A-18 room copy gives explicit new placement identities")
  copied_room.free();DirAccess.remove_absolute(copy_path)
 print("SUMMARY passed=",passed," failed=",failed)
 quit(1 if failed else 0)
