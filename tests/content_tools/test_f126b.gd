extends SceneTree
const Repo=preload("res://src/content/content_repository.gd")
const Contract=preload("res://src/content/dialogue_contract.gd")
const Doc=preload("res://addons/project_content_tools/dialogue/document.gd")
const Preview=preload("res://src/content/dialogue_preview.gd")
const Model=preload("res://src/core/game_state_model.gd")
var passed=0
var failed=0
func check(ok:bool,label:String):
 if ok:passed+=1
 else:failed+=1
 print("PASS " if ok else "FAIL ",label)
func _initialize():call_deferred("run")
func run():
 var repo=Repo.new()
 for path in Contract.paths():check(Contract.validate(Repo.Catalog.read(path),path).is_empty(),"B05 original editable "+path)
 var path="res://.godot/content_tools/tests/b_"+str(Time.get_ticks_usec())+"/dialogues/dev_test.json"
 var data={"start":{"speaker":"老板","text":"中文\n第二行","unknown":{"x":[1,"keep"]},"options":[{"id":"ask","text":"问","action":"goto","next":"about"},{"id":"again","text":"再问","action":"goto","next":"about"}]},"about":{"speaker":"文员","text":"手续","options":[{"id":"back","text":"回去","action":"goto","next":"start"}]}}
 check(repo.save_document({"path":path,"data":data},"",true).ok,"B03 create protected document")
 var d=Doc.new();check(d.open(path).ok,"B01 open UTF8")
 var hash=Repo.hash_file(path)
 check(d.delete_node().code=="REFERENCED_NODE","B08 refuse referenced node")
 d.selected="about"
 check(d.delete_node("start").ok and d.data.start.options[0].next=="start" and d.data.start.options[1].next=="start","B07 redirect two inbound edges")
 d.undo.undo();check(d.data.has("about") and d.data.start.options[1].next=="about","B06 undo restores complete graph")
 d.undo.redo();check(not d.data.has("about") and Repo.hash_file(path)==hash,"B06 redo changes memory only")
 d.undo.undo();d.selected="start"
 check(d.new_node("unused").ok,"B03 new stable node")
 check(d.delete_node().ok,"B06 unreferenced delete")
 d.undo.undo();d.selected="start";d.add_choice()
 var choice=d.data.start.options.back().duplicate(true)
 d.move_choice(-1);check(d.data.start.options[1]==choice,"B04 ordering preserves ID/action")
 d.delete_choice();d.undo.undo();check(d.data.start.options[1]==choice,"B06 choice undo")
 var next=d.data.duplicate(true);next.start.text="多行正文\n保持元字段";d.edit(next,"edit")
 check(d.save().ok and d.state()=="CLEAN","B01 save and own hash CLEAN")
 var saved_hash=Repo.hash_file(path);d.undo.undo()
 check(d.state()=="DIRTY" and Repo.hash_file(path)==saved_hash,"B26 save then undo leaves disk")
 d.undo.redo();check(d.data.start.unknown.x[1]=="keep","B11 unknown roundtrip")
 for field in ["action","next","condition","check_id","item_id","objective_id"]:
  var bad=d.data.duplicate(true);bad.start.options[0][field]="unknown_or_script()"
  check(not repo.save_document({"path":path,"data":bad},saved_hash).ok and Repo.hash_file(path)==saved_hash,"B10/18/19 invalid "+field+" preserves bytes")
 var bad=d.data.duplicate(true);bad.start.next="start";check(not Contract.validate(bad,path).is_empty(),"B18 reject automatic loop")
 check(Contract.validate(data,path).is_empty(),"B17 player-choice loops allowed")
 check(not Contract.references("res://content/dialogues/clerk.json","start").is_empty(),"B08 NPC entry references indexed")
 repo._write(path,JSON.stringify(data));var external=Repo.hash_file(path)
 check(d.save().code=="EXTERNAL_CONFLICT" and Repo.hash_file(path)==external,"B20 external conflict retains both")
 check(d.save_as(path.get_base_dir()+"/dev_copy.json").ok,"B20 conflict save as new")
 d.recover();var d2=Doc.new();d2.open(path);check(d2.restore().ok and d2.state()=="CONFLICT","B27 recovery retains original hash")
 d2.dispose()
 d.source_hash=external
 for fault in ["write","replace"]:
  d.repo.fault=fault;check(d.save().code=="IO_ERROR" and Repo.hash_file(path)==external,"B23/24 "+fault+" failure")
 d.repo.fault=""
 DirAccess.remove_absolute(path)
 check(d.save().code=="EXTERNAL_CONFLICT" and not FileAccess.file_exists(path),"B22 deleted target not recreated")
 var a=Doc.new();a.open("res://content/dialogues/barkeep.json");var a_text=a.data.start.text
 var changed=a.data.duplicate(true);changed.start.text="A";a.edit(changed,"A")
 var b=Doc.new();b.open("res://content/dialogues/clerk.json");changed=b.data.duplicate(true);changed.start.text="B";b.edit(changed,"B")
 a.undo.undo();check(a.data.start.text==a_text and b.data.start.text=="B","B25 independent histories")
 a.dispose();b.dispose();d.dispose()
 for fixture in Preview.FIXTURES:
  var model=Model.new();var error=Preview.configure(model,Preview.support(),fixture)
  check(error.is_empty(),"B29 legal fixture "+fixture+" "+error)
  var wits=model.get_effective_stats().effective.wits
  if fixture=="wits_sufficient":check(wits==4 and model.preview_check("dev_observe_wits3").passed,"B15 wits4 threshold3")
  if fixture=="wits_insufficient":check(wits==2 and not model.preview_check("dev_observe_wits3").passed,"B15 wits2 threshold3")
  if fixture=="has_form":check(model.has_item("blank_form"),"B09 form state")
  if fixture=="permit_issued":check(model.has_item("stamped_permit") and not model.has_item("blank_form"),"B09 issued state")
  if fixture=="reward_claimed":check(model.get_item_count("cool_tea")==1 and model.xp_total==0,"B13 claimed fixture")
 var model=Model.new();Preview.configure(model,Preview.support(),"reward_available")
 check(model.try_resolve_objective("dev_intro_reward","claim","one").ok,"B13 reward actual transaction")
 check(not model.try_resolve_objective("dev_intro_reward","claim","two").ok and model.get_item_count("cool_tea")==1 and model.xp_total==0,"B13 distinct entry cannot repeat source")
 check(model.normalize_save(model.to_save_dict(),model.registry).ok,"B30 sandbox state validates")
 check(not Model.validate_save(model.to_save_dict()).is_empty(),"G08 production validator refuses dev reward")
 var service=preload("res://src/core/save_service.gd").new(path.get_base_dir()+"/save");service.validation_catalog=model.registry
 check(service.save_snapshot(model.to_save_dict()).ok and service.load_save().ok,"B30 same save service sandbox roundtrip")
 var raw_path=path.get_base_dir()+"/dev_duplicate.json"
 repo._write(raw_path,'{"start":{},"start":{}}')
 check(repo.load_document(raw_path).code=="DUPLICATE_ID","B03 duplicate JSON node ID rejected before collapse")
 repo._write(raw_path,'{"start":')
 check(repo.load_document(raw_path).code=="INVALID_VALUE","B19 malformed JSON has parser location")
 var refs=Contract.references("res://content/dialogues/clerk.json","start",{"res://content/dialogues/barkeep.json":{"test":{"speaker":"x","text":"x","options":[{"text":"cross","action":"goto","next":"clerk:start"}]}}})
 check(refs.any(func(r):return r.file=="res://content/dialogues/barkeep.json"),"B08 cross-file incoming edge discovered")
 var bad_request=preload("res://src/content/preview_launcher.gd").new().start({"mode":"dialogue","target":"res://content/missing.json","node":"start","fixture":"new_game","entry":"当前节点","data":data})
 check(bad_request.code=="PREVIEW_UNSAFE","G08 invalid preview cannot fall back to production")
 repo._write(raw_path,'{"start":{"speaker":"x","text":"x","options":7}}')
 var malformed=Doc.new()
 check(malformed.open(raw_path).code=="INVALID_VALUE","B19 malformed structure cannot crash editor form")
 malformed.dispose()
 print("F126B_RESULT passed=",passed," failed=",failed)
 quit(1 if failed else 0)
