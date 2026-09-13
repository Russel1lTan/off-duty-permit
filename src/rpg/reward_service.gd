extends RefCounted
const Registry = preload("res://src/rpg/content_registry.gd")
var roll_calls: int = 0
static func stable_seed(text: String) -> int:
	var value: int = 2166136261
	for byte in text.to_utf8_buffer():
		value = ((value ^ byte) * 16777619) & 0xffffffff
	return value
func calculate(definition: Dictionary,items: Dictionary,run_seed: int,source: String,rolls: Array = [],quantities: Array = []) -> Dictionary:
	var reason := Registry.validate_reward(definition,items)
	if not reason.is_empty():
		return {"ok":false,"error":reason}
	var rng := RandomNumberGenerator.new()
	rng.seed = stable_seed(str(run_seed) + ":" + source + ":loot:v1")
	var receipt := {"status":"granted","items":{},"xp":int(definition.xp)}
	var ri := 0
	var qi := 0
	for row in definition.drops:
		if row.chance_bp == 0:
			continue
		if row.chance_bp < 10000:
			var roll: Variant = rolls[ri] if ri < rolls.size() else rng.randi_range(0,9999)
			if not Registry.integer(roll,0,9999):
				return {"ok":false,"error":"无效概率样本。"}
			ri += 1
			roll_calls += 1
			if roll >= row.chance_bp:
				continue
		var qty: Variant = quantities[qi] if qi < quantities.size() else rng.randi_range(int(row.min_qty),int(row.max_qty))
		qi += 1
		if not Registry.integer(qty,int(row.min_qty),int(row.max_qty)):
			return {"ok":false,"error":"无效数量样本。"}
		receipt.items[row.item_id] = receipt.items.get(row.item_id,0) + int(qty)
	return {"ok":true,"receipt":receipt}

static func prepare(receipt: Dictionary, items: Dictionary, inventory: Dictionary, xp_total: int) -> Dictionary:
	if receipt.get("status") != "granted" or not receipt.get("items") is Dictionary or not Registry.integer(receipt.get("xp"),0,Registry.MAX_XP):
		return {"ok":false,"error":"奖励收据无效。"}
	var candidate: Dictionary = inventory.duplicate()
	for id in receipt.items:
		var qty: Variant = receipt.items[id]
		if not items.has(id) or not Registry.integer(qty,1,Registry.MAX_COUNT):
			return {"ok":false,"error":"奖励含无效物品。"}
		var cap: int = 1 if items[id].unique else Registry.MAX_COUNT
		if not Registry.integer(candidate.get(id,0),0,cap) or int(candidate.get(id,0)) + qty > cap:
			return {"ok":false,"error":"物品数量达到上限；奖励尚未提交。"}
		candidate[id] = int(candidate.get(id,0)) + int(qty)
	if xp_total + receipt.xp > Registry.MAX_XP:
		return {"ok":false,"error":"经验总量超出范围。"}
	return {"ok":true,"inventory":candidate,"xp_total":xp_total+int(receipt.xp)}
