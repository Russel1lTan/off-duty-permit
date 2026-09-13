extends RefCounted
var world: Node2D
func _init(owner_world: Node2D) -> void:
	world = owner_world

func interact(id: String) -> bool:
	var m: GameStateModel = world.model
	match id:
		"clerk":
			world.show_dialogue("issued" if m.has_item("stamped_permit") else ("reminder" if m.clerk_briefed else "start"), "clerk")
		"gatekeeper":
			if m.gate_resolved:
				world.show_panel("已经放行", "守门人已下班。牌子还在这里替他值班。" if m.gate_method == "closed_sign" else "许可证检查完毕。请往右侧出口离开。", [world.option("去出口", "close")])
			else:
				world.show_dialogue("start", "gatekeeper")
		"noticeboard":
			var options: Array = []
			if not m.applied_effect_ids.has("noticeboard_sign"):
				options.append(world.option("取下今日停业牌", "take_sign"))
			options.append(world.option("记下线索", "close"))
			world.show_panel("小镇告示牌", "下班须持盖章许可证。详细流程请询问办事处。\n“今日停业”备用牌可以挂到守门人旁，让他也下班。" if not m.applied_effect_ids.has("noticeboard_sign") else "备用的今日停业牌已取走。\n告示依然写着：下班须持盖章许可证。", options)
		"town_exit":
			if m.gate_resolved:
				world.show_panel("小镇出口 · 已开放", "通路已经打开。现在离开小镇吗？", [world.option("离开小镇", "leave_town"),world.option("再逛一会儿", "close")])
			else:
				world.show_panel("小镇出口 · 尚未放行", "守门人还在值班。可以向他出示盖章许可证，或挂上今日停业牌。", [world.option("留在街道", "close")])
		_:
			return false
	return true

func perform(action: String) -> bool:
	var m: GameStateModel = world.model
	match action:
		"issue_permit":
			if m.issue_permit():
				world.show_dialogue("issued", "clerk")
			else:
				world.show_panel("暂时无法办理", "需要一张空白申请表；已办理的许可证不会重复发放。", [world.option("返回探索", "close")])
		"take_sign":
			m.grant_item_once("closed_sign", "noticeboard_sign")
			world.show_panel("今日停业牌", "牌子已收好。去右侧找守门人，选择挂出。", [world.option("去找守门人", "close")])
		"show_permit", "hang_sign":
			var method: String = "permit" if action == "show_permit" else "closed_sign"
			if m.resolve_gate(method):
				world.show_panel("通路已开放", ("守门人：那我今天来干什么？\n他收好了帽子。往右走，主动离开小镇。" if method == "closed_sign" else "守门人检查了许可证，打开通路。\n往右走，从出口主动离开小镇。") + "\n经验 +12。" + m.progression_notice, [world.option("去出口", "close")])
			else:
				interact("gatekeeper")
		"leave_town":
			if m.complete_game():
				world.modal.close_panel()
				world.ending.show_result(m.gate_method)
				world.sync_input_lock()
		_:
			return false
	return true
