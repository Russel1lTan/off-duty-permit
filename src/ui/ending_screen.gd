extends "res://src/dialogue/dialogue_panel.gd"
func show_result(method: String) -> void:
	var title: String = "结尾 / 依法下班" if method == "permit" else "结尾 / 全镇停业"
	var story: String
	if method == "permit":
		story = "你举起盖章许可证，终于走出了小镇。\n守门人认真检查了最后一个章，然后问：\n“我的申请表，也能帮忙拿一张吗？”\n\n你已下班。纸还在上班。"
	else:
		story = "你挂上今日停业牌，守门人比你先收拾好了东西。\n“那我今天来干什么？”他说。\n没有人检查许可证，因为负责检查的人已经下班了。\n\n你已下班。小镇也是。"
	open_panel(title, story, [{"text":"再玩一次", "action":"restart_ending"},{"text":"退出游戏", "action":"quit_game"}], "ending")
