extends RefCounted
const Catalog=preload("res://src/content/authoring_catalog.gd")
const FIXTURES=["new_game","has_form","permit_issued","wits_insufficient","wits_sufficient","reward_available","reward_claimed"]
static func configure(model: RefCounted,support: Dictionary,fixture: String) -> String:
 if fixture not in FIXTURES:return "非法预设"
 for kind in ["checks","objectives","rewards"]:
  var additions=support.get(kind,{})
  if not additions is Dictionary:return "非法样例目录"
  for id in additions:
   if not (str(id).begins_with("dev_") or str(id).begins_with("objective:dev_")) or model.registry.get(kind).has(id):return "制作目录身份冲突"
  model.registry.get(kind).merge(additions.duplicate(true),false)
 var error=model.registry.validate_objective_content()
 if not error.is_empty():return error
 if fixture in ["has_form","permit_issued"]:
  model.grant_item_once("cabinet_key","barkeep_key");model.try_open_cabinet("key");model.collect_form()
  if fixture=="permit_issued":model.issue_permit()
 if fixture=="wits_sufficient":
  # Existing legal status grants exactly +2 wits; no arbitrary stat/XP mutation.
  model.grant_status_supplies()
  model.try_use_item("mint_tea","exploration","preview:tea")
 if fixture=="reward_claimed":
  var r=model.try_resolve_objective("dev_intro_reward","claim","preview:initial_reward")
  if not r.ok:return r.message
 return model.normalize_save(model.to_save_dict(),model.registry).error
static func support() -> Dictionary:
 var data={}
 for kind in ["checks","objectives","rewards"]:data[kind]=Catalog.read("res://examples/content_authoring/dialogue_support/"+kind+".json")
 return data
