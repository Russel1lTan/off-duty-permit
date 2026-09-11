class_name GameStateModel
extends RefCounted
signal changed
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
