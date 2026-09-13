extends RefCounted
const Status = preload("res://src/rpg/status_service.gd")
# Preview every operation on a private candidate. Any hard error rejects the whole item.
static func preview(effects: Array, hp: int, maximum: int, state: RefCounted, definitions: Dictionary, source: String, context: String) -> Dictionary:
	var candidate: RefCounted = state.copy()
	var next_hp := hp
	var changed := false
	var messages: Array[String] = []
	for effect in effects:
		if not effect is Dictionary:
			return {"code":"INVALID_DATA"}
		match effect.get("op"):
			"heal_flat":
				if not Status.integer(effect.get("amount"),1,1000000):
					return {"code":"INVALID_DATA"}
				var healed := mini(maximum-next_hp,int(effect.amount))
				next_hp += healed
				changed = changed or healed > 0
				if healed > 0:
					messages.append("HP +%d" % healed)
			"apply_status":
				if not definitions.has(effect.get("status_id")) or (context != "battle" and definitions[effect.status_id].duration_unit == "owner_turns"):
					return {"code":"INVALID_DATA"}
				var code: String = candidate.apply(definitions,effect.status_id,source)
				if code not in ["OK","NO_EFFECT"]:
					return {"code":code}
				changed = changed or code == "OK"
				if code == "OK":
					messages.append("获得 / 延长："+definitions[effect.status_id].name)
			"remove_status_by_tag":
				if effect.get("tag") != "harmful" or context != "battle":
					return {"code":"INVALID_DATA"}
				var removed: Array = candidate.remove_tag(definitions,effect.tag)
				changed = changed or not removed.is_empty()
				if not removed.is_empty():
					messages.append("解除："+"、".join(removed))
			_:
				return {"code":"INVALID_DATA"}
	return {"code":"OK" if changed else "NO_EFFECT","hp":next_hp,"healed":next_hp-hp,"statuses":candidate.instances,"serial":candidate.serial,"message":"；".join(messages)}
