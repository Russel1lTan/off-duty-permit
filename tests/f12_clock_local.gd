extends SceneTree
const Status = preload("res://src/rpg/status_service.gd")
const Model = preload("res://src/core/game_state_model.gd")
var failed := 0
func check(ok: bool, label: String):
	print("PASS " if ok else "FAIL ", label)
	if not ok: failed += 1
func _initialize():
	var m = Model.new()
	check(m.registry.error.is_empty(),"content registry: "+m.registry.error)
	var d: Dictionary = m.registry.statuses
	var s = Status.new()
	s.start_turn(d,"P1",m.player)
	check(s.apply(d,"fired_up","item:pep_tonic") == "OK","T01 apply")
	s.end_turn(d,"P1")
	check(s.instances[0].remaining == 2,"T01 P1 remains2")
	s.start_turn(d,"P2",m.player); s.end_turn(d,"P2")
	check(s.instances[0].remaining == 1,"T01 P2 remains1")
	s.start_turn(d,"P3",m.player); s.end_turn(d,"P3")
	check(s.instances.is_empty(),"T01 P3 expires")
	s.apply(d,"paper_cut","enemy:test")
	m.player.defense = 99
	for n in 2:
		for repeat in 10: s.start_turn(d,"D%d" % n,m.player)
		for repeat in 10: s.end_turn(d,"D%d" % n)
	check(m.player.hp == 18 and s.instances.is_empty(),"D01/T05 true DOT6 duplicate events")
	s.apply(d,"fired_up","item:test")
	s.start_turn(d,"R1",m.player); s.end_turn(d,"R1")
	s.start_turn(d,"R2",m.player)
	check(s.apply(d,"fired_up","item:test") == "OK","T03 refresh")
	s.end_turn(d,"R2")
	check(s.instances[0].remaining == 2 and s.instances[0].generation == 2,"T03 refreshed snapshot protected")
	check(s.apply(d,"fired_up","item:test") == "NO_EFFECT" and s.instances[0].generation == 2,"T04 no extension")
	m.add_item("mint_tea",2)
	check(m.try_use_item("mint_tea","exploration","tea").ok and m.get_effective_stats().effective.wits == 4,"C01 actual item wits")
	check(m.preview_item_use("mint_tea","exploration").code == "MEAL_CONFLICT","I02 meal conflict")
	check(Model.validate_save(m.to_save_dict()).is_empty(),"M03 current snapshot valid")
	var restored = Model.new()
	check(restored.load_from_dict(m.to_save_dict()) and restored.get_effective_stats().effective.wits == 4,"M01 restore")
	print("F12_LOCAL failed=",failed)
	quit(1 if failed else 0)
