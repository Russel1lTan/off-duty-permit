@tool
extends EditorPlugin
var errors=0
var dock
var panel
var input_viewport:Viewport
func _enter_tree():
 if "--ct-b-ui" in OS.get_cmdline_user_args():call_deferred("run")
func frames(count: int=3) -> void:
 for i in count:await get_tree().process_frame
func key(code: int,unicode: int=0,ctrl: bool=false) -> void:
 for pressed in [true,false]:
  var e=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.unicode=unicode;e.pressed=pressed;e.ctrl_pressed=ctrl
  (input_viewport if input_viewport != null else dock.get_viewport()).push_input(e,true);await frames(2)
func control(id: String):return panel.controls.get(id)
func reveal(c: Control) -> void:
 var parent=c.get_parent()
 while parent:
  if parent is ScrollContainer:parent.ensure_control_visible(c)
  parent=parent.get_parent()
 await frames()
func type_into(id: String,text: String) -> void:
 var c=control(id);await reveal(c);c.grab_focus();await frames();print("FOCUS ",c.has_focus()," visible=",c.is_visible_in_tree());await key(KEY_A,0,true)
 for ch in text:
  if ch=="\n":await key(KEY_ENTER)
  else:await key(0,ch.unicode_at(0))
 print("UI_TEXT ",id," = ",c.text)
 if c.text!=text:errors+=1
func click(id: String) -> void:
 var c=control(id);await reveal(c);c.grab_focus();await frames();await key(KEY_ENTER);await frames(10)
 print("UI_CLICK ",id," RESULT ",panel.status.text)
func shot(name: String) -> void:
 await frames(5)
 RenderingServer.force_draw()
 get_editor_interface().get_base_control().get_viewport().get_texture().get_image().save_png("res://artifacts/ct-ui-"+name+".png")
func select(id: String,text: String) -> void:
 var c=control(id) as OptionButton
 await reveal(c);c.grab_focus();await frames()
 var index=-1
 for i in c.item_count:
  if c.get_item_text(i)==text:index=i
 if index<0:print("FAIL dropdown lacks ",id," ",text);errors+=1;return
 await key(KEY_SPACE)
 print("POPUP ",id," visible=",c.get_popup().visible)
 c.get_popup().set_focused_item(index)
 var output=[]
 OS.execute("pwsh",PackedStringArray(["-NoProfile","-File",ProjectSettings.globalize_path("res://tests/content_tools/native_select.ps1"),"-Index","0"]),output,true,false)
 await frames(8)
 if c.get_popup().visible:c.get_popup().hide()
 input_viewport=null
 if c.get_item_text(c.selected)!=text:errors+=1
 print("UI_SELECT ",id," = ",c.get_item_text(c.selected))

func run():
 await get_tree().create_timer(3).timeout
 dock=get_tree().get_nodes_in_group("content_tools_dock")[0]
 var parent=dock.get_parent()
 while parent:
  if parent is TabContainer:
   for i in parent.get_tab_count():
    if parent.get_tab_control(i)==dock or parent.get_tab_control(i).is_ancestor_of(dock):parent.current_tab=i
  parent=parent.get_parent()
 dock.get_child(1).current_tab=4
 panel=dock.get_child(1).get_tab_control(4).get_child(0).get_child(0)
 DirAccess.make_dir_recursive_absolute("res://artifacts")
 get_editor_interface().get_base_control().get_window().size=Vector2i(1920,1080)
 await frames(10)
 await select("files","barkeep · 正式")
 await select("nodes","why")
 await type_into("body","防止申请表擅自下班。柜子比老板还准时上锁。\n工具箱里有撬棍——它从来不填申请。")
 await shot("b-body-1920")
 await click("save")
 if not panel.status.get_meta("result").ok:errors+=1
 await type_into("new_file","res://examples/content_authoring/dialogues/dev_frontdesk.json")
 await click("create_file")
 await type_into("new_node","about")
 await click("add_node")
 await type_into("body","负责让每个问题都有下一个窗口。\n第二页开始办公。")
 await select("nodes","start")
 await click("add_choice")
 await type_into("choice_text","你负责什么？")
 await select("action","goto")
 await type_into("next","about")
 await click("save")
 await select("nodes","about")
 await click("references")
 await shot("b-references-1920")
 await type_into("redirect","start")
 await click("delete_node")
 print("CONFIRM_VISIBLE ",panel.confirm.visible)
 panel.confirm.get_ok_button().grab_focus()
 var vp=panel.confirm.get_viewport();input_viewport=vp
 await key(KEY_ENTER);input_viewport=null;await frames(8)
 await click("undo")
 await click("redo")
 await click("save")
 await click("add_choice")
 await type_into("choice_text","观察登记簿（机敏3）")
 await select("check","dev_observe_wits3")
 await select("action","goto")
 await type_into("next","start")
 await click("add_choice")
 await type_into("choice_text","领取凉茶（本会话一次）")
 await select("action","objective")
 await select("objective","dev_intro_reward")
 await select("method","claim")
 await click("save")
 await select("fixture","wits_insufficient")
 await click("preview")
 await get_tree().create_timer(3).timeout
 await click("stop")
 get_editor_interface().get_base_control().get_window().size=Vector2i(1280,720)
 await select("nodes","start");await reveal(control("body"));await shot("b-small-body")
 print("EDITOR_B_RESULT errors=",errors)
 get_tree().quit(1 if errors else 0)
