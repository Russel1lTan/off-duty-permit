@tool
extends EditorPlugin
var errors=0
var dock
var panel
var input_viewport:Viewport
func _enter_tree():
 if "--ct-b-ui" in OS.get_cmdline_user_args() or "--ct-b36-only" in OS.get_cmdline_user_args():call_deferred("run")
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
 var before_text=c.get_item_text(c.selected) if c.selected>=0 else "<none>"
 var before_meta=c.get_item_metadata(c.selected) if c.selected>=0 else null
 print("SELECT_BEFORE id=",id," index=",c.selected," text=",before_text," metadata=",before_meta," active=",panel.current.path)
 var index=-1
 for i in c.item_count:
  print("SELECT_ITEM id=",id," index=",i," text=",c.get_item_text(i)," metadata=",c.get_item_metadata(i))
  if c.get_item_text(i)==text:index=i
 if index<0:print("FAIL dropdown lacks ",id," ",text);errors+=1;return
 c.item_selected.connect(func(i):print("SELECT_SIGNAL id=",id," index=",i," text=",c.get_item_text(i)," metadata=",c.get_item_metadata(i)," active_after_handler=",panel.current.path),CONNECT_ONE_SHOT)
 await key(KEY_SPACE)
 print("POPUP ",id," visible=",c.get_popup().visible)
 c.get_popup().set_focused_item(index)
 print("SELECT_CALL id=",id," operation=Space+set_focused_item+native Enter target_index=",index," target_metadata=",c.get_item_metadata(index))
 var output=[]
 var native_exit=OS.execute("pwsh",PackedStringArray(["-NoProfile","-File",ProjectSettings.globalize_path("res://tests/content_tools/native_select.ps1"),"-Index","0","-EditorPid",str(OS.get_process_id())]),output,true,false)
 print("SELECT_NATIVE exit=",native_exit," output=",output," immediate_index=",c.selected," immediate_active=",panel.current.path)
 await frames(1)
 print("SELECT_AFTER_PROCESS id=",id," index=",c.selected," metadata=",c.get_item_metadata(c.selected)," active=",panel.current.path)
 await frames(8)
 print("SELECT_AFTER_IDLE id=",id," index=",c.selected," metadata=",c.get_item_metadata(c.selected)," active=",panel.current.path)
 if c.get_popup().visible:c.get_popup().hide()
 input_viewport=null
 if c.get_item_text(c.selected)!=text:errors+=1
 print("UI_SELECT ",id," = ",c.get_item_text(c.selected))

func mouse(point: Vector2,down: bool,button: bool=false) -> void:
 var event: InputEvent
 if button:
  event=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
 else:event=InputEventMouseMotion.new()
 event.position=point;event.global_position=point;event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
 (input_viewport if input_viewport!=null else dock.get_viewport()).push_input(event,true);await frames(4)
func expect(ok:bool,label:String):
 print("PASS " if ok else "FAIL ",label)
 if not ok:errors+=1
func locate():
 dock=get_tree().get_nodes_in_group("content_tools_dock")[0]
 var parent=dock.get_parent()
 while parent:
  if parent is TabContainer:
   for i in parent.get_tab_count():
    if parent.get_tab_control(i)==dock or parent.get_tab_control(i).is_ancestor_of(dock):parent.current_tab=i
  parent=parent.get_parent()
 dock.get_child(1).current_tab=4
 panel=dock.get_child(1).get_tab_control(4).get_child(0).get_child(0)
func run():
 await get_tree().create_timer(3).timeout;locate()
 var window=get_editor_interface().get_base_control().get_window();window.size=Vector2i(1920,1080);await frames(10)
 await select("files","dev_frontdesk · 样例")
 expect(control("files").get_item_metadata(control("files").selected)=="res://examples/content_authoring/dialogues/dev_frontdesk.json" and panel.current.path=="res://examples/content_authoring/dialogues/dev_frontdesk.json","B36 selector activates dev_frontdesk by stable metadata")
 expect(panel.current.data.start.options.size()==4,"B36 reopened UI-authored options")
 var disk=JSON.parse_string(FileAccess.get_file_as_string("res://examples/content_authoring/dialogues/dev_frontdesk.json"))
 expect(panel.current.data==disk,"B36 reopened document equals authoritative disk including option IDs and order")
 if "--ct-b36-only" in OS.get_cmdline_user_args():
  print("B36_ONLY errors=",errors);get_tree().quit(1 if errors else 0);return
 var original=panel.current.data.start.text
 var room=get_editor_interface().get_edited_scene_root();var count=room.get_child_count()
 await type_into("body","尚未保存的中文草稿。\n第二行用来测试恢复。")
 await click("save")
 var saved_hash=panel.current.repo.hash_file(panel.current.path)
 await click("undo")
 expect(panel.current.state()=="DIRTY" and panel.current.repo.hash_file(panel.current.path)==saved_hash,"B26 editor undo after save leaves disk")
 await click("redo")
 await select("files","clerk · 正式")
 await type_into("body","这里只在隔离副本里改稿。")
 await select("files","dev_frontdesk · 样例")
 expect(panel.current.data.start.text.begins_with("尚未保存"),"B02 switching documents keeps correct text")
 await click("undo")
 expect(room.get_child_count()==count,"B25 document undo leaves scene history")
 await type_into("body","冲突时保留的草稿。")
 var path=panel.current.path;var repo=panel.current.repo
 var external=repo.Catalog.read(path);external.start.external_metadata={"kept":"外部版本"}
 var output=[]
 var native_path=ProjectSettings.globalize_path(path)
 # Same-mtime change in owned isolated source; exact path arguments, no shell interpolation.
 var external_file="res://artifacts/b-external.json";repo._write(external_file,JSON.stringify(external))
 OS.execute("pwsh",PackedStringArray(["-NoProfile","-File",ProjectSettings.globalize_path("res://tests/content_tools/same_mtime.ps1"),"-Target",native_path,"-Source",ProjectSettings.globalize_path(external_file)]),output,true,false)
 await click("save")
 expect(panel.current.state()=="CONFLICT" and panel.status.get_meta("result").code=="EXTERNAL_CONFLICT","B20/21 UI conflict with equal mtime")
 await reveal(panel.status);await shot("b-conflict-1920")
 await click("reload")
 expect(panel.current.data.start.external_metadata.kept=="外部版本","B20 explicit reload preserves external metadata")
 await click("recover")
 expect(panel.current.data.start.text=="冲突时保留的草稿。" and panel.current.state()=="CONFLICT","B27 recovery never silently adopts new hash")
 await click("reload")
 await type_into("body",original)
 await click("save")
 expect(panel.current.state()=="CLEAN","B34 own save is clean")
 await type_into("body","插件重开后恢复的草稿。")
 get_editor_interface().set_plugin_enabled("project_content_tools",false);await frames(10)
 expect(get_tree().get_nodes_in_group("content_tools_dock").is_empty(),"B27 plugin disabled owns only dock")
 get_editor_interface().set_plugin_enabled("project_content_tools",true);await frames(15);locate()
 await select("files","dev_frontdesk · 样例");await click("recover")
 expect(panel.current.data.start.text=="插件重开后恢复的草稿。","B27 real plugin reload recovery")
 await click("reload")
 await select("files","barkeep · 正式");await select("nodes","why")
 expect("柜子比老板还准时上锁" in panel.current.data.why.text,"B32 formal prose survives editor restart")
 await reveal(control("body"));await shot("b-reopen-1920")
 window.size=Vector2i(1280,720);await frames(10);await shot("b-reopen-small")
 window.size=Vector2i(1920,1080);await frames(10)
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

 print("EDITOR_B_CHECKS errors=",errors)
 get_tree().quit(1 if errors else 0)
