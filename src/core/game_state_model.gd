class_name GameStateModel
extends RefCounted
signal changed
var battle_results: Dictionary = {}
var inventory: Dictionary = {}
var applied_effect_ids: Dictionary = {}
var cabinet_open: bool = false
var cabinet_loot_taken: bool = false
var cabinet_method: String = ""
var scene_id: String = "tavern"
var spawn_id: String = "default"
var clerk_briefed: bool = false
var gate_resolved: bool = false
var gate_method: String = ""
var quest_completed: bool = false

func reset() -> void:
	battle_results.clear()
	gate_resolved = false
	gate_method = ""
	quest_completed = false
	scene_id = "tavern"
	spawn_id = "default"
	clerk_briefed = false
	inventory.clear()
	applied_effect_ids.clear()
	cabinet_open = false
	cabinet_loot_taken = false
	cabinet_method = ""
	changed.emit()

func record_battle_result(encounter: String, outcome: String) -> bool:
	if encounter != "office_deadline" or outcome not in ["victory","defeat"] or battle_results.has(encounter):
		return false
	battle_results[encounter] = outcome
	changed.emit()
	return true

func has_item(item_id: String) -> bool:
	return inventory.get(item_id, 0) == 1

func grant_item_once(item_id: String, source_id: String) -> bool:
	var sources: Dictionary = {"barkeep_key": "cabinet_key", "toolbox_crowbar": "crowbar", "noticeboard_sign": "closed_sign"}
	if sources.get(source_id, "") != item_id or item_id.is_empty():
		return false
	if applied_effect_ids.has(source_id) or has_item(item_id):
		return false
	inventory[item_id] = 1
	applied_effect_ids[source_id] = true
	changed.emit()
	return true

func try_open_cabinet(method: String) -> bool:
	var required: Dictionary = {"key": "cabinet_key", "crowbar": "crowbar"}
	if cabinet_open or not required.has(method) or not has_item(required[method]):
		return false
	cabinet_open = true
	cabinet_method = method
	changed.emit()
	return true

func collect_form() -> bool:
	if not cabinet_open or cabinet_loot_taken:
		return false
	inventory["blank_form"] = 1
	cabinet_loot_taken = true
	applied_effect_ids["cabinet_form"] = true
	changed.emit()
	return true

func brief_clerk() -> bool:
	if clerk_briefed:
		return false
	clerk_briefed = true
	changed.emit()
	return true

func set_location(new_scene_id: String, new_spawn_id: String) -> bool:
	if new_scene_id not in ["tavern", "street", "office"] or new_spawn_id.is_empty():
		return false
	scene_id = new_scene_id
	spawn_id = new_spawn_id
	changed.emit()
	return true

func issue_permit() -> bool:
	if quest_completed or not has_item("blank_form") or has_item("stamped_permit"):
		return false
	inventory.erase("blank_form")
	inventory["stamped_permit"] = 1
	applied_effect_ids["clerk_permit"] = true
	changed.emit()
	return true

func resolve_gate(method: String) -> bool:
	var required: Dictionary = {"permit": "stamped_permit", "closed_sign": "closed_sign"}
	if quest_completed or gate_resolved or not required.has(method) or not has_item(required[method]):
		return false
	if method == "closed_sign":
		inventory.erase("closed_sign")
	gate_method = method
	gate_resolved = true
	changed.emit()
	return true

func complete_game() -> bool:
	if not gate_resolved or quest_completed:
		return false
	quest_completed = true
	changed.emit()
	return true

const SAVE_FIELDS = ["cabinet_open", "cabinet_loot_taken", "clerk_briefed", "gate_resolved", "quest_completed"]
const SAVE_SPAWNS = {"tavern":["default","from_street"], "street":["default","from_tavern","from_office"], "office":["default","from_street"]}
const SAVE_SOURCES = {"barkeep_key":"cabinet_key","toolbox_crowbar":"crowbar","cabinet_form":"blank_form","clerk_permit":"stamped_permit","noticeboard_sign":"closed_sign"}

func to_save_dict() -> Dictionary:
	var result := {"version":1, "battle_results":battle_results.duplicate(), "inventory":inventory.duplicate(true), "applied_effect_ids":applied_effect_ids.duplicate(true),
		"scene_id":scene_id, "spawn_id":spawn_id, "cabinet_method":cabinet_method, "gate_method":gate_method}
	for field in SAVE_FIELDS:
		result[field] = get(field)
	return result

static func validate_save(data: Variant) -> String:
	if not data is Dictionary:
		return "存档内容不是对象。"
	if typeof(data.get("version")) not in [TYPE_INT,TYPE_FLOAT] or data.get("version") != 1:
		return "不支持的存档版本。"
	var battles: Variant = data.get("battle_results",{})
	if not battles is Dictionary:
		return "战斗记录类型错误。"
	for encounter in battles:
		if encounter != "office_deadline" or battles[encounter] not in ["victory","defeat"]:
			return "战斗记录无效。"
	for field in SAVE_FIELDS:
		if not data.get(field) is bool:
			return "存档状态类型错误：" + field
	for field in ["scene_id","spawn_id","cabinet_method","gate_method"]:
		if not data.get(field) is String:
			return "存档标识类型错误：" + field
	if not SAVE_SPAWNS.has(data.scene_id) or data.spawn_id not in SAVE_SPAWNS[data.scene_id]:
		return "存档地点或入口无效。"
	if not data.get("inventory") is Dictionary or not data.get("applied_effect_ids") is Dictionary:
		return "存档物品或领取记录类型错误。"
	var inv: Dictionary = data.inventory
	var effects: Dictionary = data.applied_effect_ids
	for item in inv:
		if item not in SAVE_SOURCES.values() or typeof(inv[item]) not in [TYPE_INT,TYPE_FLOAT] or inv[item] != 1:
			return "存档含无效物品或数量。"
	for source in effects:
		if not SAVE_SOURCES.has(source) or not effects[source] is bool or effects[source] != true:
			return "存档含无效领取来源。"
	if data.cabinet_method not in ["","key","crowbar"] or data.gate_method not in ["","permit","closed_sign"]:
		return "存档解法无效。"
	if data.cabinet_open != (data.cabinet_method != "") or (data.cabinet_loot_taken and not data.cabinet_open):
		return "柜子状态矛盾。"
	if data.cabinet_open and not inv.has("cabinet_key" if data.cabinet_method == "key" else "crowbar"):
		return "开柜工具记录缺失。"
	if inv.has("cabinet_key") != effects.has("barkeep_key") or inv.has("crowbar") != effects.has("toolbox_crowbar"):
		return "工具领取记录矛盾。"
	if data.cabinet_loot_taken != effects.has("cabinet_form") or inv.has("stamped_permit") != effects.has("clerk_permit"):
		return "申请表或许可证记录矛盾。"
	if inv.has("blank_form") != (data.cabinet_loot_taken and not effects.has("clerk_permit")) or (effects.has("clerk_permit") and not data.cabinet_loot_taken):
		return "办证消费记录矛盾。"
	if data.gate_resolved != (data.gate_method != "") or (data.quest_completed and not data.gate_resolved):
		return "出口状态矛盾。"
	if data.gate_method == "permit" and not inv.has("stamped_permit"):
		return "放行许可证缺失。"
	if data.gate_method == "closed_sign" and not effects.has("noticeboard_sign"):
		return "挂牌领取记录缺失。"
	if inv.has("closed_sign") != (effects.has("noticeboard_sign") and data.gate_method != "closed_sign"):
		return "停业牌消费记录矛盾。"
	return ""

func load_from_dict(data: Variant) -> bool:
	if not validate_save(data).is_empty():
		return false
	battle_results = data.get("battle_results",{}).duplicate()
	inventory = {}
	for item in data.inventory:
		inventory[item] = 1
	applied_effect_ids = data.applied_effect_ids.duplicate(true)
	scene_id = data.scene_id
	spawn_id = data.spawn_id
	cabinet_method = data.cabinet_method
	gate_method = data.gate_method
	for field in SAVE_FIELDS:
		set(field, data[field])
	changed.emit()
	return true
