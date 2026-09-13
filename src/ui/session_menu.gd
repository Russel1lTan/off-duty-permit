extends RefCounted
const SaveService = preload("res://src/core/save_service.gd")
var world: Node2D
var service: RefCounted
var mode: String = ""
var notice: String = ""

func _init(owner_world: Node2D, directory: String) -> void:
	world = owner_world
	service = SaveService.new(directory)

func open_title(message: String = "") -> void:
	mode = "title"
	notice = message
	draw()

func open_pause() -> void:
	if world.battle_active() or (world.inventory_active() or world.character_active() or world.skills_active()) or world.modal.visible or world.router.transitioning or world.model.quest_completed or mode != "":
		return
	mode = "pause"
	notice = ""
	draw()

func draw() -> void:
	if mode == "title":
		var saved: Dictionary = service.load_save()
		var status: String = "新游戏从酒馆开始，旧存档会保留，直到你手动保存。"
		if not saved.ok or saved.backup:
			status += "
" + saved.error
		world.show_panel("下班许可证", status + ("
" + notice if not notice.is_empty() else ""),
			[world.option("新游戏", "menu_new"), {"text":"从备份继续" if saved.get("backup",false) else "继续游戏", "action":"menu_continue", "disabled":not saved.ok},
			world.option("退出游戏", "menu_quit"), sound_option()], "title")
	else:
		world.show_panel("休息一下", "单个手动存档槽 · 读档时回到保存房间的安全入口。
" + notice,
			[world.option("继续探索", "menu_resume"), world.option("保存进度", "menu_save"), world.option("返回标题…", "menu_title"), sound_option()], "pause")

func save_current() -> Dictionary:
	if world.battle_active() or (world.inventory_active() or world.character_active() or world.skills_active()) or world.router.transitioning or world.model.quest_completed or mode == "title" or (world.modal.visible and world.modal.kind != "pause"):
		return {"ok":false, "error":"当前正在对话、切换或结尾，暂时不能保存。"}
	return service.save_snapshot(world.model.to_save_dict())

func handle(action: String) -> bool:
	if action == "close" and mode != "":
		draw()
		return true
	if not action.begins_with("menu_"):
		return mode != ""
	if world.router.transitioning:
		return true
	match action:
		"menu_new":
			world.modal.close_panel()
			world.router.request_restart()
		"menu_continue":
			var saved: Dictionary = service.load_save()
			if not saved.ok:
				notice = saved.error
				draw()
			else:
				world.modal.close_panel()
				world.router.request_restore(saved.data)
		"menu_resume":
			mode = ""
			world.modal.close_panel()
		"menu_save":
			var result := save_current()
			notice = "进度已保存。可以返回标题或退出后继续。" if result.ok else result.error
			draw()
		"menu_title":
			world.show_panel("返回标题？", "未保存的进度不会写入存档。返回前可取消并保存。",
				[world.option("取消，回到暂停", "menu_back"),world.option("确认返回标题", "menu_confirm_title")], "return_title")
		"menu_sound":
			world.sound.toggle()
			draw()
		"menu_back": draw()
		"menu_confirm_title": open_title()
		"menu_quit": world.get_tree().quit()
	return true

func transition_done(success: bool) -> void:
	if success and mode != "":
		mode = ""
		world.modal.close_panel()
	world.sync_input_lock()

func cancel() -> void:
	if mode == "title":
		return
	if world.modal.kind == "pause":
		handle("menu_resume")
	else:
		draw()

func sound_option() -> Dictionary:
	return world.option("音效：关闭 · 点击开启" if world.sound.muted else "音效：开启 · 点击静音", "menu_sound")
