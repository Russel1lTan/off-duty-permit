@tool
extends RefCounted
const NPCS = "res://content/npcs.json"
const ROOMS = "res://content/rooms.json"
const CONDITIONS = ["always","has_blank_form","has_stamped_permit","has_closed_sign","clerk_briefed","gate_resolved","gate_closed","cabinet_open"]
static func read(path: String) -> Dictionary:
 var value = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
 return value if value is Dictionary else {}
static func valid_id(id: String) -> bool:
 var r = RegEx.new()
 r.compile("^[a-z][a-z0-9_]*$")
 return r.search(id) != null
static func condition(id: String, model) -> bool:
 if id == "always": return true
 if model == null: return false
 if id.begins_with("has_"): return model.has_item(id.trim_prefix("has_"))
 if id == "gate_closed": return not model.gate_resolved
 return id in CONDITIONS and model.get(id) == true
static func issue(code: String, file: String, object_id: String, field: String, message: String) -> Dictionary:
 return {"severity":"error","code":code,"file":file,"object_id":object_id,"field":field,"message":message}
static func npc_issues(data: Dictionary, path: String) -> Array:
 var issues := []
 for id in data:
  var d = data[id]
  if not valid_id(id) or not d is Dictionary:
   issues.append(issue("INVALID_VALUE",path,id,"npc_id","ID必须为小写英文/数字/下划线")); continue
  for forbidden in ["current_hp","inventory","quest_completed","dialogue_cursor","position","foot_position","access_anchor"]:
   if d.has(forbidden): issues.append(issue("INVALID_VALUE",path,id,forbidden,"定义不能保存空间或运行状态"))
  if not d.get("display_name",null) is String or d.get("display_name","").strip_edges().is_empty(): issues.append(issue("INVALID_VALUE",path,id,"display_name","缺少名字"))
  var visual = d.get("visual_scene","")
  if not visual is String or not visual.begins_with("res://") or ".." in visual or not ResourceLoader.exists(visual,"PackedScene"):
   issues.append(issue("MISSING_REFERENCE",path,id,"visual_scene","视觉场景不存在"))
  if path.begins_with("res://content/") and str(visual).begins_with("res://examples/"): issues.append(issue("PREVIEW_UNSAFE",path,id,"visual_scene","正式定义不能引用制作样例"))
  var dialogue = d.get("dialogue_id","")
  if not dialogue is String or (not dialogue.is_empty() and not valid_id(dialogue)):
   issues.append(issue("INVALID_VALUE",path,id,"dialogue_id","非法对话ID")); continue
  var dialogue_root = "res://examples/content_authoring/dialogues/" if dialogue.begins_with("dev_") and not path.begins_with("res://content/") else "res://content/dialogues/"
  var nodes := read(dialogue_root+dialogue+".json") if not dialogue.is_empty() else {}
  if not dialogue.is_empty() and nodes.is_empty(): issues.append(issue("MISSING_REFERENCE",path,id,"dialogue_id","对话不存在"))
  var rules = d.get("entry_rules",[{"condition":"always","node":"start"}])
  if not rules is Array or rules.is_empty():
   issues.append(issue("INVALID_VALUE",path,id,"entry_rules","入口必须含默认项")); continue
  for rule in rules:
   if not rule is Dictionary or rule.get("condition","") not in CONDITIONS:
    issues.append(issue("UNSUPPORTED_OPERATION",path,id,"entry_rules","未知条件")); continue
   if rule.has("legacy") and rule.legacy not in ["gatekeeper"]: issues.append(issue("UNSUPPORTED_OPERATION",path,id,"entry_rules","未知既有事务"))
   if not dialogue.is_empty() and not rule.has("legacy") and not nodes.has(rule.get("node","")): issues.append(issue("MISSING_REFERENCE",path,id,"entry_rules","对话节点不存在"))
  if not rules[-1] is Dictionary or rules[-1].get("condition","") != "always": issues.append(issue("INVALID_VALUE",path,id,"entry_rules","末项必须无条件"))
  if d.get("visibility_condition","always") not in CONDITIONS: issues.append(issue("UNSUPPORTED_OPERATION",path,id,"visibility_condition","未知显示条件"))
  var parts = d.get("parts",{})
  if not parts is Dictionary: issues.append(issue("INVALID_VALUE",path,id,"parts","外观必须是字段对象"))
  else:
   if not parts.get("glasses",false) is bool:issues.append(issue("INVALID_VALUE",path,id,"parts.glasses","眼镜必须是布尔值"))
   for key in ["head","hat","held"]:
    var options = {"head":["round","hair"],"hat":["none","cap"],"held":["none","paper","cup"]}[key]
    if parts.get(key,options[0]) not in options: issues.append(issue("INVALID_VALUE",path,id,"parts."+key,"未知视觉部件"))
 return issues
