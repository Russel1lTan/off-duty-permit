extends RefCounted
const Preview = preload("res://src/content/battle_preview.gd")
static func bundle() -> Dictionary:
	var data = Preview.bundle()
	data.enemies.dev_paper_dummy = {"id":"dev_paper_dummy","name":"纸包练习员","hp":24,"attack_power":4,"defense":0,"visual_id":"paper_dummy","status_actions":[]}
	for i in [1,2]:
		var id = "dev_lab_dummy_0%d" % i
		data.encounters[id] = {"id":id,"name":"纸包挑战%d"%i,"enemy_id":"dev_paper_dummy","arena_id":"office","condition":"always","reward_mode":"standalone_once","reward_source":"encounter:"+id+":v1","victory_resolution":{},"reward":{"xp":7 if i == 1 else 11,"drops":[{"item_id":"cool_tea","min_qty":1,"max_qty":1,"chance_bp":10000}]}}
	data.encounters.dev_practice = {"id":"dev_practice","enemy_id":"dev_paper_dummy","arena_id":"office","reward_mode":"practice","reward_source":"","victory_resolution":{}}
	data.encounters.dev_gate_battle = {"id":"dev_gate_battle","enemy_id":"dev_paper_dummy","arena_id":"office","reward_mode":"objective","reward_source":"","victory_resolution":{"kind":"objective","objective_id":"dev_gate_objective","method_id":"combat"}}
	data.objectives.dev_gate_objective = {"id":"dev_gate_objective","name":"制作目标","description":"独立制作夹具","success_text":"已解决","completed_text":"已领取","resolution_id":"objective:dev_gate_objective:v1","methods":{
		"persuade":{"id":"persuade","kind":"interaction","text":"说服","check_id":"","conditions":[],"item_costs":[],"effects":[]},
		"combat":{"id":"combat","kind":"combat","text":"战斗","check_id":"","encounter_id":"dev_gate_battle","conditions":[],"item_costs":[],"effects":[]}}}
	data.rewards["objective:dev_gate_objective:v1"] = {"xp":5,"drops":[{"item_id":"admin_staples","min_qty":1,"max_qty":1,"chance_bp":10000}]}
	return data
