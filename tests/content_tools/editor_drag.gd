@tool
extends EditorPlugin
var errors := 0
var dock
var input_viewport: Viewport
func _enter_tree() -> void:
 if "--ct-ui-drag" in OS.get_cmdline_user_args():call_deferred("run")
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
 await suite()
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
func expect(ok: bool,label: String) -> void:
 print("PASS " if ok else "FAIL ",label)
 if not ok:errors+=1
func choose_node(node: Node) -> void:
 get_editor_interface().get_selection().clear();get_editor_interface().get_selection().add_node(node);get_editor_interface().edit_node(node)
func mouse(point: Vector2,down: bool,button: bool=false) -> void:
 var event: InputEvent
 if button:
  event=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
 else:event=InputEventMouseMotion.new()
 event.position=point;event.global_position=point;event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
 (input_viewport if input_viewport!=null else dock.get_viewport()).push_input(event,true);await frames(4)
func suite() -> void:
 var window=get_editor_interface().get_base_control().get_window()
 window.size=Vector2i(1920,1080);await frames(10)
 get_editor_interface().open_scene_from_path("res://examples/content_authoring/dev_trial8_outdoor_room.tscn");await frames(50)
 var room=get_editor_interface().get_edited_scene_root()
 var before=room.get_child_count()
 var fs=get_editor_interface().get_file_system_dock()
 fs.navigate_to_path("res://src/world/templates/npc_actor.tscn");await frames(30)
 var tree: Tree
 var item: TreeItem
 for child in fs.find_children("*","Tree",true,false):
  if not child.is_visible_in_tree():continue
  var current=child.get_root()
  while current:
   if current.get_metadata(0)=="res://src/world/templates/npc_actor.tscn":tree=child;item=current;break
   current=current.get_next_in_tree()
 if tree==null:expect(false,"file tree NPC exists");return
 item.select(0);tree.scroll_to_item(item);await frames(10)
 var canvas: Control
 for child in get_editor_interface().get_base_control().find_children("*","Control",true,false):
  if child.get_class()=="CanvasItemEditorViewport" and child.is_visible_in_tree():canvas=child;break
 if canvas==null:expect(false,"2D editor viewport exists");return
 var start=tree.global_position+tree.get_item_area_rect(item).get_center()
 var target=canvas.get_global_rect().get_center()
 print("DRAG native control events from ",start," to ",target)
 OS.create_process("pwsh",PackedStringArray(["-NoProfile","-WindowStyle","Hidden","-File",ProjectSettings.globalize_path("res://tests/content_tools/native_drag.ps1"),"-EditorPid",str(OS.get_process_id()),"-FromX",str(int(start.x)),"-FromY",str(int(start.y)),"-ToX",str(int(target.x)),"-ToY",str(int(target.y))]))
 await get_tree().create_timer(5.0).timeout
 expect(room.get_child_count()==before+1,"F126A-01 actual filesystem drag instantiates NPC scene")
 var nodes=get_editor_interface().get_selection().get_selected_nodes()
 if nodes.size()!=1 or nodes[0].get("npc_id")==null:return
 var npc=nodes[0]
 await tab(2);await type_into("placement_npc","dev_trial8_outdoor_npc");await click("assign_npc")
 await type_into("placement_id","dragged_visitor_three");await click("rename_placement")
 await type_into("foot_x","820");await type_into("foot_y","580");await click("position_node")
 expect(npc.npc_id=="dev_trial8_outdoor_npc" and npc.placement_id=="dragged_visitor_three" and npc.owner==room,"F126A-01 dragged NPC bound by UI")
 get_editor_interface().save_scene();await shot("dragged-1920")
 var tabs_parent=dock.get_parent().get_parent() as TabContainer
 tabs_parent.current_tab=dock.get_parent().get_index()
 var popup=tabs_parent.get_popup()
 # Open the native dock context menu through its visible corner menu.
 var corner=tabs_parent.get_global_rect().position+Vector2(tabs_parent.size.x-14,14)
 await mouse(corner,false);await mouse(corner,true,true);await mouse(corner,false,true);await frames(10)
 print("FLOAT_MENU visible=",popup.visible)
 var float_button: Button
 for child in popup.find_children("*","Button",true,false):
  if child.text=="Make Floating":float_button=child
 if not popup.visible or float_button==null:expect(false,"native floating menu opened");return
 var point=Vector2(popup.position)+float_button.get_global_rect().get_center()
 print("FLOAT_CLICK ",point," disabled=",float_button.disabled)
 OS.create_process("pwsh",PackedStringArray(["-NoProfile","-WindowStyle","Hidden","-File",ProjectSettings.globalize_path("res://tests/content_tools/native_drag.ps1"),"-EditorPid",str(OS.get_process_id()),"-FromX",str(int(point.x)),"-FromY",str(int(point.y)),"-ToX",str(int(point.x)),"-ToY",str(int(point.y)),"-ScreenCoords"]))
 await get_tree().create_timer(5.0).timeout
 var floating=dock.get_window()
 expect(floating!=window,"F126A-31 native dock detached to floating window")
 if floating!=window:
  floating.size=Vector2i(660,900);await frames(10)
  RenderingServer.force_draw();floating.get_texture().get_image().save_png("res://artifacts/ct-ui-floating.png")
  print("FLOAT_SIZE ",floating.size," MAIN_SIZE ",window.size)
  floating.close_requested.emit();await frames(10)
 window.size=Vector2i(1280,720);await frames(10);print("NARROW_ACTUAL ",window.size)
 await shot("dragged-narrow")
