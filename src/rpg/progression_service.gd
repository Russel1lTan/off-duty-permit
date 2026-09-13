extends RefCounted
static func level_for_xp(xp: int, thresholds: Array = [0,12,32,62,102]) -> int:
	var level := 1
	for i in range(1,thresholds.size()):
		if xp < thresholds[i]:
			break
		level = i+1
	return level

static func view(xp: int, allocated: Dictionary, learned: Dictionary, definitions: Dictionary, thresholds: Array) -> Dictionary:
	var level := level_for_xp(xp,thresholds)
	var spent_attributes := 0
	var spent_skills := 0
	for amount in allocated.values():
		spent_attributes += int(amount)
	for id in learned:
		if not definitions.has(id):
			continue
		for rank in int(learned[id]):
			spent_skills += int(definitions[id].rank_point_costs[rank])
	var floor_xp := int(thresholds[level-1])
	var ceiling := int(thresholds[level]) if level < thresholds.size() else floor_xp
	return {"level":level,"xp_total":xp,"attribute_points":level-1-spent_attributes,"skill_points":level-1-spent_skills,
		"earned":level-1,"next_xp":ceiling,"remaining_xp":maxi(0,ceiling-xp),
		"progress":1.0 if ceiling == floor_xp else float(xp-floor_xp)/float(ceiling-floor_xp),"at_cap":level==thresholds.size()}

static func passive_modifiers(learned: Dictionary, definitions: Dictionary) -> Array:
	var modifiers: Array = []
	for id in learned:
		if not definitions.has(id):
			continue
		var definition: Dictionary = definitions[id]
		if definition.kind == "passive":
			modifiers.append({"source_id":"skill:"+id,"stat_id":definition.scale_stat,"add":int(definition.rank_offsets[int(learned[id])-1])})
	return modifiers

static func skill_raw(definition: Dictionary, rank: int, fighter: RefCounted) -> int:
	return int(fighter.get(definition.scale_stat)) + int(definition.rank_offsets[rank-1])
