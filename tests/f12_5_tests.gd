extends "res://tests/f12_tests.gd"
const GroundWalk = preload("res://tests/ground_walk.gd")
func movement() -> void:
	var actor = preload("res://src/player/player.tscn").instantiate()
	tree.root.add_child(actor)
	actor.position = Vector2(3000,3000)
	await frames()
	var distances := []
	for codes in [[KEY_W],[KEY_A],[KEY_S],[KEY_D],[KEY_UP],[KEY_LEFT],[KEY_DOWN],[KEY_RIGHT],[KEY_D,KEY_S],[KEY_A,KEY_D],[KEY_W,KEY_S]]:
		var before: Vector2 = actor.position
		for code in codes: GroundWalk.press(code,true)
		await frames(30)
		for code in codes: GroundWalk.press(code,false)
		await frames(1)
		var moved: Vector2 = actor.position-before
		distances.append(moved.length())
		if codes.size() == 1:
			var wanted: Vector2 = {KEY_W:Vector2.UP,KEY_UP:Vector2.UP,KEY_S:Vector2.DOWN,KEY_DOWN:Vector2.DOWN,KEY_A:Vector2.LEFT,KEY_LEFT:Vector2.LEFT,KEY_D:Vector2.RIGHT,KEY_RIGHT:Vector2.RIGHT}[codes[0]]
			report.call(moved.normalized().is_equal_approx(wanted) and absf(moved.length()-130) < 5,"F125-M01 physical key "+str(codes))
		elif codes == [KEY_D,KEY_S]:
			report.call(absf(moved.length()/distances[3]-1) < 0.02,"F125-M02 normalized diagonal physical distance")
		else:
			report.call(moved == Vector2.ZERO,"F125-M03 opposite inputs cancel "+str(codes))
		var stopped: Vector2 = actor.position
		await frames(4)
		report.call(actor.position == stopped and not actor.visual.walking,"F125-M03 released input stops")
	for code in [KEY_W,KEY_S]:
		GroundWalk.press(code,true); await frames(3); GroundWalk.press(code,false); await frames(2)
		report.call(actor.visual.back_facing == (code == KEY_W) and actor.visual.front_facing == (code == KEY_S),"F125-M05 last vertical facing retained")
	actor.lock_input(true)
	var before: Vector2 = actor.position
	for code in [KEY_W,KEY_D]: GroundWalk.press(code,true)
	await frames(10)
	report.call(actor.position == before and actor.velocity == Vector2.ZERO,"F125-M06 synchronous physical input lock")
	for code in [KEY_W,KEY_D]: GroundWalk.press(code,false)
	actor.queue_free(); await frames()
func geometry_and_routes() -> void:
	await start()
	for scene in ["tavern","street","office"]:
		if scene != "tavern":
			report.call(world.router.request_transition(scene,"default"),"F125-R02 enter actual room "+scene)
			await arrive(scene,"default")
		var saved: Dictionary = world.model.to_save_dict()
		for marker in world.room.get_node("Entrances").get_children():
			report.call(world.room.is_safe_foot_position(marker.position),"F125-R02 complete safe foot "+scene+"/"+str(marker.name))
			for target in world.room.get_children():
				if target.get("interaction_id") == null or target.interaction_id.is_empty(): continue
				for anchor in target.get_access_points():
					report.call(world.room.is_safe_foot_position(anchor) and not GroundWalk.path(world.room,marker.position,anchor).is_empty(),"F125-P07 inflated no-corner connectivity "+scene+"/"+str(marker.name)+"/"+target.interaction_id)
		var min_y := INF
		var max_y := -INF
		for target in world.room.get_children():
			if target.get("interaction_id") == null or target.interaction_id.is_empty(): continue
			await walk_target(target.interaction_id)
			min_y = minf(min_y,target.get_access_points()[0].y)
			max_y = maxf(max_y,target.get_access_points()[0].y)
			await tap(KEY_E)
			report.call(world.modal.visible,"F125-R06 actual reachable UI "+scene+"/"+target.interaction_id)
			await tap(KEY_ESCAPE)
		report.call(max_y-min_y >= 80,"F125-R07 front/back task anchors "+scene)
		report.call(world.model.to_save_dict() == saved,"F125-C03/S03 all walk and cancel preserve RPG "+scene)
		var prop: Node2D = world.room.get_node({"tavern":"Table","street":"Barrels","office":"FileTable"}[scene])
		var rect: Rect2 = prop.ground_rect()
		var back := Vector2(rect.get_center().x,rect.position.y-24)
		var front := Vector2(rect.get_center().x,rect.end.y+35)
		await walk_point(back)
		await shot("F125-"+scene+"-behind")
		var position: Vector2 = world.player.position
		await key(KEY_S,true); await frames(25); await key(KEY_S,false)
		report.call(world.player.position.y <= rect.position.y-11.9 and world.player.position.y >= position.y,"F125-P02 base blocks front movement "+scene)
		await frames(4)
		await key(KEY_S,true); await frames(15)
		report.call(not world.player.visual.walking,"F125-M05 blocked walking stops animation "+scene)
		await key(KEY_S,false)
		# Explicit side waypoint avoids starting the conservative scanner on contact margin.
		await key(KEY_W,true); await frames(4); await key(KEY_W,false)
		await walk_point(Vector2(rect.position.x-26,back.y))
		await walk_point(Vector2(rect.position.x-26,front.y))
		await walk_point(front)
		await shot("F125-"+scene+"-front")
		report.call(world.player.position.y > prop.position.y and world.y_sort_enabled and world.room_container.y_sort_enabled and world.room.y_sort_enabled and not prop.y_sort_enabled,"F125-P03/D02 common atomic depth domain "+scene)
		await walk_point(Vector2(rect.end.x+26,front.y))
		await walk_point(Vector2(rect.end.x+26,back.y))
		await walk_point(back)
		if capture:
			for resolution in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
				DisplayServer.window_set_size(resolution); await frames(5)
				await shot("F125-"+scene+"-%dx%d" % [resolution.x,resolution.y])
			DisplayServer.window_set_size(Vector2i(1280,720))
		# Bounds use actual collisions; explicit fixture starts isolate each side from furniture.
		for pair in [[Vector2(60,610),KEY_A],[Vector2(1220,610),KEY_D],[Vector2(60,460),KEY_W],[Vector2(60,610),KEY_S]]:
			world.player.place_foot(pair[0]); await frames(2)
			await key(pair[1],true); await frames(80); await key(pair[1],false)
			report.call(world.room.floor_rect.grow(-11.9).has_point(world.player.position),"F125-P01 physical floor bounds "+scene+"/"+str(pair[1]))
		world.player.place_foot(world.room.find_spawn("default").position)
	await stop()
func spatial_selection() -> void:
	await start()
	await walk_target("barkeep")
	await shot("F125-counter-front-prompt")
	world.selector.current_room = world.room
	var boss: Node2D = world.room.target_by_id("barkeep")
	report.call(world.selector.candidate_distance(Vector2(380,620),boss) == INF,"F125-I01 same x far y rejected")
	report.call(world.selector.candidate_distance(Vector2(380,436),boss) == INF,"F125-I03/I04 counter LOS blocks back side")
	report.call(world.selector.candidate_distance(Vector2(380,500),boss) == 0,"F125-I04 counter front external anchor")
	world.selector.current_room = null
	world.selector.target = null
	var a = Target.new(); var b = Target.new()
	a.interaction_id = "a"; b.interaction_id = "b"
	a.position = Vector2(3000,3000); b.position = Vector2(3020,3000)
	world.add_child(a); world.add_child(b)
	report.call(world.selector.refresh(Vector2(3010,3000),[b,a]) == a,"F125-I02 stable ID tie")
	report.call(world.selector.refresh(Vector2(3014,3000),[a,b]) == a,"F125-I02 inclusive 8px hysteresis")
	report.call(world.selector.refresh(Vector2(3015,3000),[a,b]) == b,"F125-I02 beyond8 switches")
	world.selector.target = null
	report.call(world.selector.refresh(Vector2(2936,3000),[a]) == a and world.selector.refresh(Vector2(2935.99,3000),[a]) == null,"F125-I02 radius boundary64")
	var far_anchor := Marker2D.new(); far_anchor.position = Vector2(-100,0); a.add_child(far_anchor)
	var anchor := Marker2D.new(); anchor.position = Vector2(100,0); a.add_child(anchor)
	report.call(world.selector.refresh(Vector2(3100,3000),[a]) == a and a.get_access_points().size() == 2,"F125-I08 two external anchors one target")
	a.enabled = false
	report.call(world.selector.refresh(Vector2(3100,3000),[a]) == null,"F125-I08 invalid old target clears immediately")
	a.queue_free(); b.queue_free(); await frames()
	# Stale highlight is revalidated on actual E after moving outside reach.
	await walk_target("barkeep")
	world.player.place_foot(Vector2(110,588))
	await tap(KEY_E)
	report.call(not world.modal.visible and world.model.inventory.is_empty(),"F125-I05 E revalidates stale spatial target")
	var removed = Target.new()
	removed.interaction_id = "removed_fixture"
	removed.position = world.player.position
	world.room.add_child(removed); world.update_target()
	report.call(world.selector.target == removed,"F125-I05 temporary target selected")
	removed.queue_free(); await tap(KEY_E)
	report.call(not world.modal.visible,"F125-I05 E after target deletion cannot invoke stale object")
	await walk_target("cabinet")
	await key(KEY_E,true)
	report.call(world.modal.visible,"F125-I07 locked cabinet remains interactable")
	await tap(KEY_ESCAPE)
	await frames(10)
	GroundWalk.press(KEY_E,true); await frames(4)
	report.call(not world.modal.visible,"F125-I06 held E after close cannot reopen")
	await key(KEY_E,false); await tap(KEY_E)
	report.call(world.modal.visible,"F125-I06 release rearms next interaction")
	await tap(KEY_ESCAPE)
	await stop()
func modal_locks() -> void:
	await start()
	for code in [KEY_I,KEY_C,KEY_K,KEY_ESCAPE]:
		await tap(code)
		var before: Vector2 = world.player.position
		for movement_key in [KEY_W,KEY_A,KEY_S,KEY_D]:
			await key(movement_key,true); await frames(5); await key(movement_key,false)
		report.call(world.player.position == before and world.player.velocity == Vector2.ZERO,"F125-M06 four direction menu lock "+str(code))
		await shot("F125-modal-"+str(code))
		await tap(KEY_ESCAPE)
		report.call(world.can_explore(),"F125-M07 final close unlocks "+str(code))
	for kind in ["dialogue","reward"]:
		world.show_panel("输入锁夹具","原生模态输入边界",[world.option("关闭","close")],kind)
		var before: Vector2 = world.player.position
		for code in [KEY_W,KEY_A,KEY_S,KEY_D]:
			await key(code,true); await frames(3); await key(code,false)
		report.call(world.player.position == before,"F125-M06 explicit four-way "+kind+" modal")
		await tap(KEY_ESCAPE)
	await tap(KEY_I)
	world.show_character()
	await tap(KEY_ESCAPE)
	report.call(world.inventory_active() and not world.can_explore(),"F125-M07 nested inventory remains locked")
	await tap(KEY_ESCAPE)
	await key(KEY_W,true)
	world.get_window().focus_exited.emit()
	await frames(3)
	var lost: Vector2 = world.player.position
	await frames(6)
	report.call(world.menu.mode == "pause" and world.player.position == lost and not Input.is_action_pressed("move_up"),"F125-M07 focus signal pauses and clears held movement")
	await tap(KEY_ESCAPE)
	await frames(5)
	report.call(world.player.position == lost and world.can_explore(),"F125-M07 focus resume no sticky movement")
	await stop()
func old_fixtures() -> void:
	var manifest = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/f12/PROVENANCE.json"))
	print("F125-S01 F12 fixture provenance ",str(manifest).left(180))
	for name in DirAccess.get_files_at("res://tests/fixtures/f12"):
		if not name.ends_with(".json") or name == "PROVENANCE.json": continue
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/f12/"+name))
		var m := GameStateModel.new()
		var ok := m.load_from_dict(data)
		report.call(ok,"F125-S01 actual F12 fixture "+name)
		if ok:
			var normalized := m.to_save_dict()
			var second := GameStateModel.new()
			report.call(second.load_from_dict(normalized) and second.to_save_dict() == normalized,"F125-S03 exact RPG second restore "+name)
			var room: Node2D = load(world_path(normalized.scene_id)).instantiate()
			report.call(room.find_spawn(normalized.spawn_id) != null,"F125-S05 actual old marker legal "+name)
			room.free()
	print("F125-S07 CONDITION_NOT_APPLICABLE: root6/schema5 persists scene_id/spawn_id; no raw x/y fields")
func world_path(id: String) -> String:
	return "res://src/world/rooms/"+id+".tscn"
func combat_returns() -> void:
	for scenario in [{"y":528,"outcome":"victory"},{"y":574,"outcome":"victory"},{"y":558,"outcome":"defeat"}]:
		await start()
		await walk_target("barkeep"); await tap(KEY_E); await choose("supplies"); await choose("close")
		await travel(1130,"go_street","street","from_tavern")
		await travel(750,"go_office","office","from_street")
		await walk_point(Vector2(1132,scenario.y))
		world.update_target()
		report.call(world.selector.target == world.room.target_by_id("deadline_cabinet"),"F125-C01 encounter reachable at y"+str(scenario.y))
		var before: Vector2 = world.player.position
		await shot("F125-return-before-"+str(scenario.y))
		await tap(KEY_E); await choose("start_battle")
		for code in [KEY_W,KEY_S,KEY_D,KEY_E]:
			await key(code,true); await frames(5); await key(code,false)
		report.call(world.player.position == before,"F125-M08/C06 exploration physics isolated during battle")
		await play_battle(scenario.outcome)
		report.call(world.player.position == before and world.room.is_safe_foot_position(before) and world.can_explore(),"F125-C01/C02 exact return "+scenario.outcome+"/"+str(scenario.y))
		await shot("F125-return-after-"+str(scenario.y))
		var snapshot: Dictionary = world.model.to_save_dict()
		world.room.refresh_state(); world.refresh(); await frames(5)
		report.call(world.model.to_save_dict() == snapshot,"F125-C04 redraw never resettles battle")
		await walk_point(before+Vector2(-30,0))
		await stop()
func corner_and_departure() -> void:
	await start()
	await walk_point(Vector2(485,515))
	await key(KEY_D,true); await key(KEY_S,true); await frames(30)
	await key(KEY_D,false); await key(KEY_S,false)
	var p: Vector2 = world.player.position
	var rect: Rect2 = world.room.get_node("Table").ground_rect()
	report.call(not rect.grow(11.9).has_point(p),"F125-P04 diagonal corner cannot penetrate base")
	await frames(12)
	print("F125 contact settling delta=",world.player.position-p)
	report.call(world.player.position.distance_to(p) < 0.01 and not world.player.visual.walking,"F125-P04/D03 contact settles below 0.01px")
	await key(KEY_A,true); await frames(12); await key(KEY_A,false)
	report.call(world.player.position.x < p.x-20,"F125-P04 corner can exit along legal direction")
	await stop()
	await start()
	await sign_route()
	var guard: Node2D = world.room.get_node("gatekeeper")
	report.call(not guard.solid_enabled and guard.get_node("Base/CollisionShape2D").disabled,"F125-P06 departed guard removes physical base")
	await walk_point(Vector2(1038,550))
	report.call(world.player.position.distance_to(Vector2(1038,550)) < 8,"F125-P06 actual walk through departed guard footprint")
	await finish_route("closed_sign")
	await stop()
	var template: Node2D = preload("res://src/world/rooms/ground_room_template.tscn").instantiate()
	report.call(template.find_spawn("default_safe") != null and template.find_spawn("from_corridor") != null and template.obstacle_rects().size() == 2,"F125-X08 editable isolated template safe entrances and two bases")
	for child in template.get_children():
		if child.get("interaction_id") != null:
			report.call(child.interaction_id.is_empty(),"F125-X08 template has no business transaction")
	template.free()
func run(owner_tree: SceneTree,check: Callable) -> void:
	tree = owner_tree; report = check
	capture = "--capture" in OS.get_cmdline_user_args()
	await movement()
	await geometry_and_routes()
	await spatial_selection()
	await modal_locks()
	old_fixtures()
	await combat_returns()
	await corner_and_departure()
