extends RefCounted
const ATTRIBUTES = ["body","wits","will"]
const STATS = ["body","wits","will","max_hp","attack_power","skill_power","defense"]
static func calculate(base: Dictionary, allocated: Dictionary, passive: Array, equipment: Array, statuses: Array) -> Dictionary:
	var values := {"body":0,"wits":0,"will":0,"max_hp":0,"attack_power":0,"skill_power":0,"defense":0}
	var sources: Array = []
	for id in ATTRIBUTES:
		for pair in [["base",base],["allocated",allocated]]:
			var amount := int(pair[1].get(id,0))
			values[id] += amount
			sources.append({"source_id":pair[0],"stat_id":id,"add":amount})
	for group in [passive,equipment,statuses]:
		for modifier in group:
			if modifier.stat_id in STATS:
				values[modifier.stat_id] += int(modifier.add)
				sources.append(modifier.duplicate(true))
	for id in ATTRIBUTES:
		values[id] = clampi(values[id],0,99)
	return {"effective":{"body":values.body,"wits":values.wits,"will":values.will},
		"derived":{"max_hp":maxi(1,16+4*values.body+values.max_hp),"attack_power":maxi(1,4+values.body+values.attack_power),
		"skill_power":maxi(1,6+values.will+values.skill_power),"defense":maxi(0,int(values.wits/2)-1+values.defense)},
		"sources":sources}
static func resolve_damage(raw: int, defense: int) -> int:
	return maxi(1,raw-maxi(0,defense))
