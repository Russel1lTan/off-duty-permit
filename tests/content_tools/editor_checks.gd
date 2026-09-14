@tool
extends EditorPlugin
var errors := 0
var prefix := "dev_trial8"
var dock
var input_viewport: Viewport
func _enter_tree() -> void:
 if "--ct-ui-checks" in OS.get_cmdline_user_args():call_deferred("run")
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
func suite() -> void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--ct-prefix="):prefix=arg.trim_prefix("--ct-prefix=")
 var room_path="res://examples/content_authoring/"+prefix+"_indoor_room.tscn"
 get_editor_interface().open_scene_from_path(room_path);await frames(60)
 var room=get_editor_interface().get_edited_scene_root()
 var npc=room.get_node(prefix+"_indoor_room_visitor")
 expect(npc.get_node_or_null("VisualRoot")!=null and npc.access_anchor==NodePath("../"+prefix+"_indoor_room_counter_access"),"F126A-26 real restarted editor restores visual and external marker")
 expect(npc.get_node("Base/CollisionShape2D").shape!=null and room.get_node(prefix+"_indoor_room_exit").target_room_id==prefix+"_outdoor_room","F126A-02 persisted shape and exit")
 var prior=FileAccess.get_file_as_string(room_path)
 for i in 8:npc.refresh_definition();await frames()
 expect(FileAccess.get_file_as_string(room_path)==prior and npc.get_child_count()==3,"F126A-05 repeated redraw keeps identities and source bytes")
 await tab(0);await select("npc_list",prefix+"_indoor_npc")
 var id=npc.npc_id;var pos=npc.position;var access=npc.get_access_points()
 for head in ["hair","round"]:await select("head",head);await click("save_npc")
 for hat in ["none","cap"]:await select("hat",hat);await click("save_npc")
 for held in ["none","cup","paper"]:await select("held",held);await click("save_npc")
 await click("glasses");await click("save_npc")
 await select("visual","非人形文件柜");await click("save_npc");await shot("whole-visual")
 expect(npc.visual.get_script().resource_path.ends_with("whole_visual.gd") and npc.position==pos and npc.get_access_points()==access,"F126A-07/08 whole replacement keeps placement and access")
 await select("visual","人形部件");await click("save_npc")
 var name=control("display_name").text
 var c=control("display_name");await reveal(c);c.grab_focus();await key(KEY_END);await key(0,88)
 await click("undo_npc");expect(control("display_name").text==name,"definition undo returns exact name")
 await click("redo_npc");expect(control("display_name").text==name+"X","definition redo independent of scene")
 await click("save_npc")
 var path="res://examples/content_authoring/npcs.json"
 var good=FileAccess.get_file_as_string(path)
 var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(good+" ");f.close()
 c=control("display_name");await reveal(c);c.grab_focus();await key(KEY_END);await key(0,89)
 await click("save_npc")
 expect(control("Result").get_meta("result").code=="EXTERNAL_CONFLICT" and FileAccess.get_file_as_string(path)==good+" ","hash conflict from real Save button keeps external and draft")
 await shot("external-conflict")
 await click("reload_npc");expect(control("display_name").text==name+"X","explicit reload uses disk")
 await click("recover_npc");expect(control("display_name").text==name+"XY","recovery restores private draft")
 # Restore through explicit reload and protected save; never force overwrite the conflict.
 await click("reload_npc");await type_into("display_name",name);await click("save_npc")
 var tavern=room
 var toolbox=npc
 if "--ct-final" not in OS.get_cmdline_user_args():
  get_editor_interface().open_scene_from_path("res://src/world/rooms/tavern.tscn");await frames(60)
  tavern=get_editor_interface().get_edited_scene_root()
  toolbox=tavern.get_node("Toolbox")
  var old_id=toolbox.interaction_id;var old_pos=toolbox.position;var old_kind=toolbox.kind
  choose_node(toolbox);await tab(2);await type_into("placement_id","tavern_toolbox_ui_probe");await click("bind_furniture")
  expect(toolbox.placement_id=="tavern_toolbox_ui_probe" and toolbox.interaction_id==old_id and toolbox.kind==old_kind and toolbox.position==old_pos,"F126A-27 actual furniture binding preserves transaction and geometry")
  get_editor_interface().save_scene();await shot("furniture-binding")
 var count=get_tree().get_nodes_in_group("content_tools_dock").size()
 for i in 3:
  get_editor_interface().set_plugin_enabled("project_content_tools",false);await frames(5)
  expect(get_tree().get_nodes_in_group("content_tools_dock").is_empty(),"F126A-23 disable removes only owned dock")
  expect(is_instance_valid(tavern) and is_instance_valid(toolbox),"F126A-23 user scene survives plugin disable")
  get_editor_interface().set_plugin_enabled("project_content_tools",true);await frames(10)
  var nodes=get_tree().get_nodes_in_group("content_tools_dock")
  expect(nodes.size()==count,"F126A-23 reenable keeps exactly one dock")
  dock=nodes[0]
 # Record actual native UI hierarchy for the independent drag/floating operation.
 var out=FileAccess.open("res://artifacts/editor-controls.txt",FileAccess.WRITE)
 for node in get_editor_interface().get_base_control().find_children("*","Control",true,false):
  if node.is_visible_in_tree() and (node is Tree or "Canvas" in node.get_class() or "Dock" in node.name):out.store_line(str(node.get_path())+" "+node.get_class()+" "+str(node.get_global_rect()))
 out.close()
 await shot("reenabled")
