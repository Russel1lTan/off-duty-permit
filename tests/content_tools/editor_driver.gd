@tool
extends EditorPlugin
var errors := 0
var dock
var input_viewport: Viewport
func _enter_tree() -> void:
 if "--ct-ui-smoke" in OS.get_cmdline_user_args() or "--ct-ui-suite" in OS.get_cmdline_user_args():call_deferred("run")
func frames(count: int=3) -> void:
 for i in count:await get_tree().process_frame
func key(code: int,unicode: int=0,ctrl: bool=false) -> void:
 for pressed in [true,false]:
  var e=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.unicode=unicode;e.pressed=pressed;e.ctrl_pressed=ctrl
  (input_viewport if input_viewport != null else dock.get_viewport()).push_input(e,true);await frames(2)
func control(id: String):return dock.find_child(id,true,false)
func reveal(c: Control) -> void:
 var parent=c.get_parent()
 while parent:
  if parent is ScrollContainer:parent.ensure_control_visible(c)
  parent=parent.get_parent()
 await frames()
func type_into(id: String,text: String) -> void:
 var c=control(id);await reveal(c);c.grab_focus();await frames();print("FOCUS ",c.has_focus()," visible=",c.is_visible_in_tree());await key(KEY_A,0,true)
 for ch in text:await key(0,ch.unicode_at(0))
 print("UI_TEXT ",id," = ",c.text)
 if c.text!=text:errors+=1
func click(id: String) -> void:
 var c=control(id);await reveal(c);c.grab_focus();await frames();await key(KEY_ENTER);await frames(10)
 print("UI_CLICK ",id," RESULT ",dock.find_child("Result",true,false).text)
func shot(name: String) -> void:
 await frames(5)
 RenderingServer.force_draw()
 get_editor_interface().get_base_control().get_viewport().get_texture().get_image().save_png("res://artifacts/ct-ui-"+name+".png")
func run() -> void:
 await get_tree().create_timer(3.0).timeout
 var nodes=get_tree().get_nodes_in_group("content_tools_dock")
 if nodes.size()!=1:push_error("No unique content dock");get_tree().quit(1);return
 dock=nodes[0]
 var parent=dock.get_parent()
 while parent:
  if parent is TabContainer:
   for i in parent.get_tab_count():
    if parent.get_tab_control(i)==dock or parent.get_tab_control(i).is_ancestor_of(dock):parent.current_tab=i
  parent=parent.get_parent()
 print("DOCK visible=",dock.is_visible_in_tree()," viewport=",dock.get_viewport())
 DirAccess.make_dir_recursive_absolute("res://artifacts")
 get_editor_interface().get_base_control().get_window().size=Vector2i(1280,720)
 await frames(10)
 if "--ct-ui-suite" in OS.get_cmdline_user_args():
  await suite()
 else:
  await type_into("npc_id","dev_trial_npc_three")
  await type_into("display_name","制作用访客")
  await type_into("inspection_text","我只住在制作样例，不领取任何奖励。")
  await click("new_npc")
  await shot("npc-created")
 print("EDITOR_UI_RESULT errors=",errors)
 for node in get_tree().get_nodes_in_group("content_tools_dock"):
  print("FINAL_DOCK_COUNT=",get_tree().get_nodes_in_group("content_tools_dock").size())
 await frames(5)
 get_tree().quit(1 if errors else 0)
func tab(index: int) -> void:
 var container=dock.get_child(1) as TabContainer
 container.current_tab=index
 await frames(5)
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
func suite() -> void:
 var prefix="dev_trial8"
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--ct-prefix="):prefix=arg.trim_prefix("--ct-prefix=")
 for suffix in ["indoor","outdoor"]:
  await tab(0)
  await type_into("npc_id",prefix+"_"+suffix+"_npc")
  await type_into("display_name","室内文员" if suffix=="indoor" else "室外访客")
  await type_into("inspection_text","这里是制作预览。两个房间共用地面规则，正式任务不会改变。")
  await select("head","hair" if suffix=="outdoor" else "round")
  await select("hat","cap" if suffix=="indoor" else "none")
  await select("held","paper" if suffix=="indoor" else "cup")
  await click("new_npc")
  await tab(1)
  var id=prefix+"_"+suffix+"_room"
  await type_into("room_id",id)
  await type_into("room_name","制作室内" if suffix=="indoor" else "制作室外")
  await type_into("room_path","res://examples/content_authoring/"+id+".tscn")
  await select("style",suffix)
  await click("new_room")
  await frames(60)
  var scene=get_editor_interface().get_edited_scene_root()
  if scene==null or scene.get("room_id")!=id:
   print("FAIL active room ",id);errors+=1;return
  await tab(2)
  await select("template","NPC")
  await type_into("placement_id",id+"_visitor")
  await type_into("placement_npc",prefix+"_"+suffix+"_npc")
  await click("insert")
  await select("template","阻挡家具")
  await type_into("placement_id",id+"_table")
  await click("insert")
  if suffix=="indoor":
   await select("template","柜台")
   await type_into("placement_id",id+"_counter")
   await click("insert")
   await type_into("foot_x","380");await type_into("foot_y","540");await click("position_node")
   await type_into("placement_id",id+"_counter_access")
   await type_into("foot_y","584");await click("add_access")
   var visitor=scene.get_node(id+"_visitor")
   get_editor_interface().get_selection().clear();get_editor_interface().get_selection().add_node(visitor);get_editor_interface().edit_node(visitor)
   await click("refresh_access");await select("access_marker",id+"_counter_access");await click("assign_access")
  else:
   await select("template","装饰")
   await type_into("placement_id",id+"_grass");await click("insert")
   await type_into("foot_x","750");await type_into("foot_y","560");await click("position_node")
  await select("template","出口")
  await type_into("placement_id",id+"_exit")
  await click("insert")
  await tab(1)
  await click("candidate")
  await shot(suffix+"-draft")
 for suffix in ["indoor","outdoor"]:
  var id=prefix+"_"+suffix+"_room"
  get_editor_interface().open_scene_from_path("res://examples/content_authoring/"+id+".tscn")
  await frames(60)
  var scene=get_editor_interface().get_edited_scene_root()
  var exit=scene.get_node(id+"_exit")
  get_editor_interface().get_selection().clear();get_editor_interface().get_selection().add_node(exit);get_editor_interface().edit_node(exit)
  await tab(2)
  await click("refresh_targets")
  await select("target_room",prefix+("_outdoor_room" if suffix=="indoor" else "_indoor_room"))
  await select("target_spawn","default_safe")
  await click("connect_exit")
  await tab(1);await click("candidate")
 await click("publish")
 var result=dock.find_child("Result",true,false).get_meta("result",{})
 if not result.get("ok",false):errors+=1
 await tab(3);await click("validate")
 print("EDITOR_NARROW_ACTUAL ",get_editor_interface().get_base_control().get_window().size)
 await shot("published-1280")
 get_editor_interface().get_base_control().get_window().size=Vector2i(1920,1080)
 await frames(10);await shot("published-1920")
 await select("preview_room",prefix+"_indoor_room")
 await click("preview")
 await frames(120)
 await shot("preview-started")
 await click("stop_preview")
