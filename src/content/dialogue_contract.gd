@tool
extends RefCounted
const Catalog = preload("res://src/content/authoring_catalog.gd")
const ROOTS = ["res://content/dialogues/", "res://examples/content_authoring/dialogues/"]
const ACTIONS = ["close","goto","borrow_key","brief_clerk","issue_permit","show_permit","hang_sign","supplies","rest","work_kit","organize_supplies","open_bonus_hint","objective","encounter"]
const CONDITIONS = ["always","has_blank_form","has_stamped_permit","has_closed_sign","clerk_briefed","gate_resolved","gate_closed","cabinet_open"]
static func paths() -> Array:
 var found=[]
 for root in ROOTS:
  for name in DirAccess.get_files_at(root) if DirAccess.dir_exists_absolute(root) else []:
   if name.ends_with(".json"):found.append(root+name)
 return found
static func documents(overlay: Dictionary = {}) -> Dictionary:
 var all={}
 for path in paths():all[path]=Catalog.read(path)
 all.merge(overlay,true)
 return all
static func target_path(current: String, id: String) -> String:
 if ":" not in id:return current
 var name=id.get_slice(":",0)
 return ROOTS[1]+name+".json" if name.begins_with("dev_") else ROOTS[0]+name+".json"
static func target_node(id: String) -> String:
 return id.get_slice(":",1) if ":" in id else id
static func tables(dev: bool) -> Dictionary:
 var data={}
 for kind in ["checks","objectives","items","skills","encounters"]:
  data[kind]=Catalog.read("res://content/"+kind+".json")
  if dev and kind in ["checks","objectives"]:data[kind].merge(Catalog.read("res://examples/content_authoring/dialogue_support/"+kind+".json"),false)
  if dev and kind=="encounters":data[kind].merge(Catalog.read("res://examples/content_authoring/combat/encounters.json"),false)
 return data
static func references(path: String,node: String,overlay: Dictionary = {}) -> Array:
 var result=[]
 for source in documents(overlay):
  var data=documents(overlay)[source]
  for id in data:
   var n=data[id]
   if not n is Dictionary:continue
   var edges=n.get("options",[]).duplicate() if n.get("options",[]) is Array else []
   if n.has("next"):edges.append({"next":n.next})
   for i in edges.size():
    var edge=edges[i]
    if edge is Dictionary and edge.get("next","") is String and target_path(source,edge.get("next",""))==path and target_node(edge.get("next",""))==node:
     result.append(Catalog.issue("REFERENCED_NODE",source,id,"options[%d].next"%i,"对白入边"))
 for source in [Catalog.NPCS,"res://examples/content_authoring/npcs.json"]:
  var npcs=Catalog.read(source)
  for id in npcs:
   var npc=npcs[id]
   if not npc is Dictionary or npc.get("dialogue_id","")!=path.get_file().get_basename():continue
   for rule in npc.get("entry_rules",[]):
    if rule is Dictionary and rule.get("node","")==node:result.append(Catalog.issue("REFERENCED_NODE",source,id,"entry_rules","NPC入口"))
 for source in ["res://content/objectives.json","res://content/encounters.json","res://examples/content_authoring/dialogue_support/objectives.json"]:
  scan_followups(Catalog.read(source),source,"",path.get_file().get_basename()+":"+node,result)
 return result
static func scan_followups(value: Variant,file: String,field: String,target: String,out: Array) -> void:
 if value is Dictionary:
  if value.get("op","")=="goto_dialogue" and value.get("id","")==target:out.append(Catalog.issue("REFERENCED_NODE",file,"",field,"事务后续对白"))
  for key in value:
   if key in ["followup_dialogue","dialogue_node"] and value[key]==target:out.append(Catalog.issue("REFERENCED_NODE",file,"",field+"."+key,"遭遇后续对白"))
   scan_followups(value[key],file,field+"."+str(key),target,out)
 elif value is Array:
  for i in value.size():scan_followups(value[i],file,field+"[%d]"%i,target,out)
static func validate(data: Dictionary,path: String,overlay: Dictionary = {}) -> Array:
 var issues=[]
 var combined=overlay.duplicate(true);combined[path]=data
 var all=documents(combined)
 var dev=not path.begins_with(ROOTS[0])
 var catalog=tables(dev)
 if data.is_empty():issues.append(Catalog.issue("INVALID_VALUE",path,"","nodes","对白不能为空"))
 for id in data:
  var n=data[id]
  if not Catalog.valid_id(id) or not n is Dictionary:
   issues.append(Catalog.issue("INVALID_VALUE",path,str(id),"node","需要合法节点ID和对象"));continue
  for field in ["speaker","text"]:
   if not n.get(field) is String or (field=="speaker" and n[field].is_empty()):issues.append(Catalog.issue("INVALID_VALUE",path,id,field,"需要文字"))
  if n.has("speaker_id") and not Catalog.read(Catalog.NPCS).has(n.speaker_id) and not (dev and Catalog.read("res://examples/content_authoring/npcs.json").has(n.speaker_id)):issues.append(Catalog.issue("MISSING_REFERENCE",path,id,"speaker_id","角色不存在"))
  if n.has("next"):issues.append(Catalog.issue("UNSUPPORTED_OPERATION",path,id,"next","不支持自动跳转；请使用玩家选项，避免自动循环"))
  if not n.get("options") is Array:
   issues.append(Catalog.issue("INVALID_VALUE",path,id,"options","选项必须为数组"));continue
  var ids=[]
  for i in n.options.size():
   var o=n.options[i];var at="options[%d]"%i
   if not o is Dictionary:
    issues.append(Catalog.issue("INVALID_VALUE",path,id,at,"选项必须为对象"));continue
   if o.has("id"):
    if not Catalog.valid_id(o.id) or o.id in ids:issues.append(Catalog.issue("DUPLICATE_ID",path,id,at+".id","选项ID非法或重复"))
    ids.append(o.id)
   if not o.get("text") is String:issues.append(Catalog.issue("INVALID_VALUE",path,id,at+".text","需要选项文字"))
   if o.get("action","") not in ACTIONS or o.has("actions") or o.has("script") or o.has("effects"):
    issues.append(Catalog.issue("UNSUPPORTED_OPERATION",path,id,at+".action","仅允许一个已有事务或纯跳转/关闭"))
   var next=o.get("next","")
   if not next is String:
    issues.append(Catalog.issue("INVALID_VALUE",path,id,at+".next","跳转必须为节点ID"));continue
   if not next.is_empty():
    var destination=target_path(path,next)
    if (not dev and destination.begins_with(ROOTS[1])) or not all.get(destination,{}).has(target_node(next)):
     issues.append(Catalog.issue("MISSING_REFERENCE",path,id,at+".next","目标节点不存在或正式引用样例"))
   if o.get("action","") in ["goto","borrow_key","brief_clerk"] and next.is_empty():issues.append(Catalog.issue("MISSING_REFERENCE",path,id,at+".next","此动作需要后续节点"))
   if o.get("action","")=="close" and not next.is_empty():issues.append(Catalog.issue("INVALID_VALUE",path,id,at,"关闭与跳转冲突"))
   if o.get("action","")=="encounter" and (not catalog.encounters.has(o.get("encounter_id","")) or not next.is_empty()):issues.append(Catalog.issue("MISSING_REFERENCE",path,id,at+".encounter_id","开战需要已注册遭遇；后续对白在遭遇中设置"))
   if o.get("condition","always") not in CONDITIONS:issues.append(Catalog.issue("UNSUPPORTED_OPERATION",path,id,at+".condition","未知条件"))
   for pair in [["check_id","checks"],["item_id","items"],["skill_id","skills"],["objective_id","objectives"],["encounter_id","encounters"]]:
    if o.has(pair[0]) and not str(o[pair[0]]).is_empty() and not catalog[pair[1]].has(o[pair[0]]):issues.append(Catalog.issue("MISSING_REFERENCE",path,id,at+"."+pair[0],"引用未注册"))
   if o.get("action","")=="objective":
    var objective=catalog.objectives.get(o.get("objective_id",""),{})
    var method=objective.get("methods",{}).get(o.get("method_id",""),{})
    if method.get("kind","")!="interaction":issues.append(Catalog.issue("MISSING_REFERENCE",path,id,at+".method_id","请选择现有非战斗原子目标解法"))
 # Validate incoming external edges too: deleting a referenced node cannot save.
 var previous=Catalog.read(path)
 for deleted in previous:
  if not data.has(deleted):issues.append_array(references(path,deleted,combined))
 return issues
static func available(o: Dictionary,model: RefCounted) -> Dictionary:
 if o.get("action","") not in ACTIONS:return {"ok":false,"reason":"未知动作，拒绝执行"}
 if not Catalog.condition(o.get("condition","always"),model):return {"ok":false,"reason":"尚未满足："+o.get("condition","")}
 if not o.get("check_id","").is_empty():
  var check=model.preview_check(o.check_id)
  if not check.passed:return {"ok":false,"reason":check.reason}
 if not o.get("skill_id","").is_empty() and not model.skills.has(o.skill_id):return {"ok":false,"reason":"尚未学会此技能"}
 if o.get("action","")=="objective":
  var r=model.preview_objective(o.get("objective_id",""),o.get("method_id",""))
  return {"ok":r.ok,"reason":r.message}
 if o.get("action","")=="encounter":
  var id=o.get("encounter_id","")
  var practice=model.registry.encounters.get(id,{}).get("reward_mode","")=="practice"
  return {"ok":model.battle_available(id,practice),"reason":"" if model.battle_available(id,practice) else "遭遇已完成或条件未满足"}
 return {"ok":true,"reason":""}
