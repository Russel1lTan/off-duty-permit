@tool
extends EditorPlugin
const Repo = preload("res://src/content/content_repository.gd")
const Factory = preload("res://src/content/template_factory.gd")
const Launcher = preload("res://src/content/preview_launcher.gd")
var repository = Repo.new()
var factory = Factory.new()
var launcher = Launcher.new()
var dock: VBoxContainer
var tabs: TabContainer
var status: RichTextLabel
var controls := {}
var documents := {}
var history := {}
var active_path := Repo.DEV+"npcs.json"
var selected_id := ""
var filling := false
var candidates := {}
var catalog_hash := ""
var preview_ids := []
func _enter_tree() -> void:
 dock = VBoxContainer.new()
 dock.name = "内容工具箱"
 dock.custom_minimum_size = Vector2(290,360)
 dock.add_to_group("content_tools_dock")
 var title = Label.new();title.text = "内容工具箱 · NPC / 房间 / 对白 / 战斗";title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;dock.add_child(title)
 tabs = TabContainer.new();tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL;dock.add_child(tabs)
 var npc = page("NPC")
 choice(npc,"scope","编辑范围",["制作样例","正式定义"]).item_selected.connect(func(i): switch_document(Repo.DEV+"npcs.json" if i == 0 else Repo.Catalog.NPCS))
 choice(npc,"npc_list","已有角色",[]).item_selected.connect(func(i): select_npc(controls.npc_list.get_item_text(i)))
 field(npc,"npc_id","角色ID（新建/复制时填写）")
 field(npc,"display_name","中文名字")
 choice(npc,"visual","整体视觉",["人形部件","非人形文件柜"])
 choice(npc,"head","头部",["round","hair"])
 choice(npc,"hat","帽子",["none","cap"])
 choice(npc,"held","手持物",["none","paper","cup"])
 var glasses = CheckBox.new();glasses.name = "glasses";glasses.text = "眼镜";npc.add_child(glasses);controls.glasses=glasses
 choice(npc,"dialogue","现有对白",["（无：检查式提示）","barkeep","clerk","gatekeeper"])
 field(npc,"inspection_text","无对白时的检查文字")
 button(npc,"new_npc","新建 / 复制为新角色",create_npc)
 button(npc,"save_npc","保存当前定义",save_npc)
 button(npc,"undo_npc","撤销定义编辑",func(): if history.has(active_path): history[active_path].undo())
 button(npc,"redo_npc","重做定义编辑",func(): if history.has(active_path): history[active_path].redo())
 button(npc,"reload_npc","重载磁盘（保留草稿恢复副本）",func(): recover_draft();documents.erase(active_path);switch_document(active_path))
 button(npc,"recover_npc","恢复保留草稿到面板",restore_draft)
 field(npc,"save_as_path","冲突时另存未占用JSON路径",Repo.DEV+"npcs_copy.json")
 button(npc,"save_as","另存定义（不自动注册）",save_as)
 var raw=TextEdit.new();raw.name="definition_raw";raw.editable=false;raw.custom_minimum_size.y=150;raw.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY;raw.tooltip_text="只读完整定义：保留入口规则及未知元数据";npc.add_child(raw);controls.definition_raw=raw
 for key in ["display_name","inspection_text"]: controls[key].text_changed.connect(func(_v): edited())
 for key in ["visual","head","hat","held","dialogue"]: controls[key].item_selected.connect(func(_v): edited())
 glasses.toggled.connect(func(_v): edited())
 var room = page("房间")
 choice(room,"room_scope","注册范围",["制作样例","正式目录"])
 field(room,"room_id","新房间ID")
 field(room,"room_name","中文标题")
 field(room,"room_path","新场景路径",Repo.DEV+"new_room.tscn")
 choice(room,"style","底板样式",["indoor","outdoor"])
 button(room,"new_room","新建房间草稿",func(): create_room(false))
 button(room,"copy_room","复制当前房间为草稿",func(): create_room(true))
 button(room,"candidate","保存当前场景并加入候选",add_candidate)
 button(room,"publish","校验并发布整组候选",publish)
 button(room,"clear_candidates","清空候选列表（不删除场景）",func(): candidates.clear();show_result(Repo.result(true,"OK","候选列表已清空")))
 var templates = page("模板")
 choice(templates,"template","可拖放零件",Factory.TEMPLATES.keys())
 field(templates,"placement_id","摆放ID（每个房间内唯一）")
 field(templates,"placement_npc","NPC定义ID")
 button(templates,"insert","放入当前房间（可撤销）",insert_template)
 button(templates,"locate","在文件系统定位模板",func(): get_editor_interface().get_file_system_dock().navigate_to_path(Factory.TEMPLATES[value("template")]))
 button(templates,"assign_npc","将所选节点绑定当前NPC",assign_npc)
 button(templates,"rename_placement","设置所选节点摆放ID",rename_placement)
 button(templates,"bind_furniture","所选家具接入通用绑定",bind_furniture)
 choice(templates,"target_room","出口目标房间",[]).item_selected.connect(func(_i): refresh_spawns())
 choice(templates,"target_spawn","出口目标入口",[])
 button(templates,"refresh_targets","刷新目标列表",refresh_targets)
 field(templates,"foot_x","所选节点脚底 X", "380")
 field(templates,"foot_y","所选节点脚底 Y", "500")
 button(templates,"position_node","应用脚底位置（场景撤销）",position_node)
 button(templates,"add_access","在填写坐标添加房间接近点",add_access)
 choice(templates,"access_marker","外部接近点",[])
 button(templates,"refresh_access","刷新接近点列表",refresh_access)
 button(templates,"assign_access","绑定所选NPC的外部接近点",assign_access)
 button(templates,"connect_exit","连接所选出口（可撤销）",connect_exit)
 var validation = page("校验 / 预览")
 button(validation,"validate","保存当前场景并校验全部目录",validate_all)
 button(validation,"select_issue","选中第一个错误对象",select_issue)
 choice(validation,"preview_room","制作预览房间",[])
 button(validation,"preview","启动隔离房间预览",start_preview)
 button(validation,"stop_preview","停止本工具的预览",stop_previews)
 var note = Label.new();note.text = "独立新游戏状态 · 仅写会话存档\n正式包不包含制作样例。";note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;validation.add_child(note)
 status = RichTextLabel.new();status.name="Result";status.custom_minimum_size.y=95;status.bbcode_enabled=false;status.text="等待操作";dock.add_child(status)
 add_control_to_dock(DOCK_SLOT_RIGHT_UL,dock)
 add_tool_menu_item("内容工具箱：刷新目录",refresh_targets)
 var dialogue_page=page("对白")
 var dialogue_editor=preload("res://addons/project_content_tools/dialogue/panel.gd").new()
 dialogue_page.add_child(dialogue_editor);dialogue_editor.setup(self)
 for entry in [["敌人","enemies"],["遭遇","encounters"]]:
  var combat_page=page(entry[0])
  var combat_editor=preload("res://addons/project_content_tools/combat/panel.gd").new()
  combat_page.add_child(combat_editor);combat_editor.setup(self,entry[1])
 switch_document(active_path)
 refresh_targets()
func _exit_tree() -> void:
 recover_draft()
 for undo in history.values():undo.clear_history();undo.free()
 history.clear()
 documents.clear()
 remove_tool_menu_item("内容工具箱：刷新目录")
 if is_instance_valid(dock): remove_control_from_docks(dock);dock.queue_free()
 # Running previews are independent user-visible processes, not silently killed on disable.
func page(title: String) -> VBoxContainer:
 var scroll = ScrollContainer.new();scroll.name=title;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;tabs.add_child(scroll)
 var box = VBoxContainer.new();box.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(box)
 return box
func field(parent: Node,id: String,label: String,text: String="") -> LineEdit:
 var l=Label.new();l.text=label;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;parent.add_child(l)
 var input=LineEdit.new();input.name=id;input.text=text;input.size_flags_horizontal=Control.SIZE_EXPAND_FILL;input.select_all_on_focus=true;parent.add_child(input);controls[id]=input;return input
func choice(parent: Node,id: String,label: String,items: Array) -> OptionButton:
 var l=Label.new();l.text=label;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;parent.add_child(l)
 var input=OptionButton.new();input.fit_to_longest_item=false;input.clip_text=true;input.name=id;input.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 for item in items: input.add_item(str(item))
 parent.add_child(input);controls[id]=input;return input
func button(parent: Node,id: String,label: String,callback: Callable) -> void:
 var b=Button.new();b.name=id;b.text=label;b.clip_text=true;b.tooltip_text=label;b.pressed.connect(callback);parent.add_child(b);controls[id]=b
func value(key: String) -> String:
 var c=controls[key]
 return c.get_item_text(c.selected) if c is OptionButton and c.selected >= 0 else (c.text if c is LineEdit else "")
func show_result(r: Dictionary) -> void:
 if not is_instance_valid(status): return
 status.text=r.code+": "+r.message
 if r.has("payload") and r.payload.has("loaded_hash"): status.text+="\n加载hash: "+r.payload.loaded_hash+"\n磁盘hash: "+r.payload.current_hash
 for issue in r.issues: status.text+="\n"+issue.file+" :: "+issue.object_id+" / "+issue.field+" — "+issue.message
 status.set_meta("issues",r.issues)
 status.set_meta("result",r)
func switch_document(path: String) -> void:
 recover_draft()
 active_path=path
 if not documents.has(path):
  var loaded=repository.load_document(path)
  if not loaded.ok and FileAccess.file_exists(path):
   selected_id="";controls.npc_list.clear();show_result(loaded);return
  documents[path]=loaded.payload if loaded.ok else {"path":path,"source_hash":"","data":{},"dirty":false}
  if history.has(path):history[path].clear_history();history[path].free()
  history[path]=UndoRedo.new()
 controls.dialogue.clear();controls.dialogue.add_item("（无：检查式提示）")
 for dialogue_path in preload("res://src/content/dialogue_contract.gd").paths():
  if path.begins_with("res://content/") and dialogue_path.begins_with("res://examples/"):continue
  controls.dialogue.add_item(dialogue_path.get_file().get_basename())
 controls.npc_list.clear()
 for id in documents[path].data: controls.npc_list.add_item(id)
 if controls.npc_list.item_count: select_npc(selected_id if documents[path].data.has(selected_id) else controls.npc_list.get_item_text(0))
 else: selected_id="";show_result(Repo.result(true,"OK","空目录，可以新建角色"))
func select_npc(id: String) -> void:
 selected_id=id;filling=true
 for i in controls.npc_list.item_count:
  if controls.npc_list.get_item_text(i)==id:controls.npc_list.select(i)
 var d=documents[active_path].data[id]
 if not d is Dictionary:
  filling=false;show_result(Repo.result(false,"INVALID_VALUE","NPC定义必须是对象；请修复后重载"));return
 controls.definition_raw.text=JSON.stringify(d,"  ")
 controls.npc_id.text=id;controls.display_name.text=d.get("display_name",id);controls.inspection_text.text=d.get("inspection_text","")
 var parts=d.get("parts",{})
 for key in ["head","hat","held"]:
  for i in controls[key].item_count:
   if controls[key].get_item_text(i)==parts.get(key,controls[key].get_item_text(0)):controls[key].select(i)
 controls.glasses.button_pressed=parts.get("glasses",false)
 controls.visual.select(1 if "whole_visual" in d.get("visual_scene","") else 0)
 controls.dialogue.select(0)
 for i in controls.dialogue.item_count:
  if controls.dialogue.get_item_text(i)==d.get("dialogue_id",""):controls.dialogue.select(i)
 filling=false
 show_result(Repo.result(true,"OK",active_path+" / "+id))
func definition_from_form() -> Dictionary:
 var d=documents[active_path].data.get(selected_id,{}).duplicate(true)
 d.display_name=value("display_name")
 d.visual_scene="res://src/world/templates/"+("whole_visual" if controls.visual.selected==1 else "npc_visual")+".tscn"
 var parts=d.get("parts",{}).duplicate(true)
 parts.merge({"head":value("head"),"hat":value("hat"),"held":value("held"),"glasses":controls.glasses.button_pressed},true)
 if d.get("parts",{})!=parts or d.get("visual_scene","")!=documents[active_path].data.get(selected_id,{}).get("visual_scene",""):d.legacy_visual=false
 d.parts=parts
 var dialogue_id="" if controls.dialogue.selected==0 else value("dialogue")
 if d.get("dialogue_id","")!=dialogue_id or not d.has("entry_rules"): d.entry_rules=[{"condition":"always","node":"start"}]
 d.dialogue_id=dialogue_id;d.inspection_text=value("inspection_text")
 return d
func edited() -> void:
 if filling or selected_id.is_empty() or value("npc_id") != selected_id or not documents.has(active_path): return
 var before=documents[active_path].data.duplicate(true)
 var after=before.duplicate(true);after[selected_id]=definition_from_form()
 if before==after:return
 var undo: UndoRedo=history[active_path]
 undo.create_action("编辑NPC定义")
 undo.add_do_method(apply_data.bind(active_path,after,selected_id))
 undo.add_undo_method(apply_data.bind(active_path,before,selected_id))
 undo.commit_action()
func apply_data(path: String,data: Dictionary,id: String) -> void:
 documents[path].data=data.duplicate(true);documents[path].dirty=true
 if path==active_path:
  # Keep typing focus/caret stable; undo uses refresh only for changed visible fields.
  filling=true
  var d=data.get(id,{})
  controls.definition_raw.text=JSON.stringify(d,"  ")
  if controls.display_name.text!=d.get("display_name",""):controls.display_name.text=d.get("display_name","")
  if controls.inspection_text.text!=d.get("inspection_text",""):controls.inspection_text.text=d.get("inspection_text","")
  var parts=d.get("parts",{})
  for key in ["head","hat","held"]:
   for i in controls[key].item_count:
    if controls[key].get_item_text(i)==parts.get(key,controls[key].get_item_text(0)):controls[key].select(i)
  controls.glasses.button_pressed=parts.get("glasses",false)
  controls.visual.select(1 if "whole_visual" in d.get("visual_scene","") else 0)
  controls.dialogue.select(0)
  for i in controls.dialogue.item_count:
   if controls.dialogue.get_item_text(i)==d.get("dialogue_id",""):controls.dialogue.select(i)
  filling=false
 recover_draft();show_result(Repo.result(true,"OK","草稿已修改，尚未保存"))
func recover_draft() -> void:
 if not documents.has(active_path) or not documents[active_path].get("dirty",false): return
 var dir="res://.godot/content_tools/drafts";DirAccess.make_dir_recursive_absolute(dir)
 var snapshot=documents[active_path].duplicate(true);snapshot.selected_id=selected_id
 repository._write(dir+"/"+active_path.sha256_text()+".json",JSON.stringify(snapshot))
func restore_draft() -> void:
 var data=Repo.Catalog.read("res://.godot/content_tools/drafts/"+active_path.sha256_text()+".json")
 if data.get("path","")!=active_path:return
 documents[active_path]=data
 if not data.data.is_empty():select_npc(data.get("selected_id",data.data.keys()[0]))
 show_result(Repo.result(true,"OK","草稿已恢复到面板；保存仍检查原hash"))
func create_npc() -> void:
 if not documents.has(active_path):show_result(Repo.result(false,"INVALID_VALUE","先修复并重载无法读取的定义"));return
 var d=definition_from_form();d.legacy_visual=false
 var r=factory.create_npc_definition({"path":active_path,"npc_id":value("npc_id"),"definition":d})
 if r.ok:selected_id=value("npc_id");documents.erase(active_path);switch_document(active_path);get_editor_interface().get_resource_filesystem().scan()
 show_result(r)
func save_npc() -> void:
 if not documents.has(active_path):return
 var doc=documents[active_path]
 var r=repository.save_document(doc,doc.source_hash)
 if r.ok:documents[active_path]=r.payload;get_editor_interface().get_resource_filesystem().scan();refresh_scene_visuals()
 show_result(r)
func save_as() -> void:
 if not documents.has(active_path):return
 var doc=documents[active_path].duplicate(true);doc.path=value("save_as_path")
 show_result(repository.save_document(doc,"",true))
func refresh_scene_visuals() -> void:
 var root=get_editor_interface().get_edited_scene_root()
 if root:
  for child in root.get_children():
   if child.has_method("refresh_definition"):child.refresh_definition();child.notify_property_list_changed()
func create_room(copy: bool) -> void:
 var request={"room_id":value("room_id"),"display_name":value("room_name"),"path":value("room_path"),"style":value("style")}
 if copy:
  var root=get_editor_interface().get_edited_scene_root()
  if root==null:return
  request.copy_from=root.scene_file_path
 var r=factory.create_room(request)
 show_result(r)
 if r.ok:get_editor_interface().get_resource_filesystem().scan();get_editor_interface().open_scene_from_path(r.payload.path)
func insert_template() -> void:
 var root=get_editor_interface().get_edited_scene_root()
 if root==null or not root.has_method("find_spawn"):show_result(Repo.result(false,"INVALID_VALUE","请先打开地面房间"));return
 var node=factory.make_placement(value("template"),value("placement_id"),value("placement_npc"),active_path)
 if node==null:show_result(Repo.result(false,"INVALID_VALUE","请选择模板并填写合法摆放ID"));return
 for child in root.get_children():
  if child.get("placement_id")==node.placement_id:node.free();show_result(Repo.result(false,"DUPLICATE_ID","摆放ID已存在"));return
 var undo=get_undo_redo();undo.create_action("放入制作模板",UndoRedo.MERGE_DISABLE,root)
 undo.add_do_method(root,"add_child",node,true);undo.add_do_method(node,"set_owner",root)
 undo.add_do_reference(node);undo.add_undo_method(root,"remove_child",node);undo.commit_action()
 get_editor_interface().get_selection().clear();get_editor_interface().get_selection().add_node(node)
 get_editor_interface().edit_node(node)
 show_result(Repo.result(true,"OK","已放入；用二维编辑器移动脚点/Access，再保存"))
func selected_node():
 var nodes=get_editor_interface().get_selection().get_selected_nodes()
 return nodes[0] if nodes.size()==1 else null
func assign_npc() -> void:
 var node=selected_node()
 if node==null or node.get("npc_id")==null:return
 var undo=get_undo_redo();undo.create_action("绑定角色定义",UndoRedo.MERGE_DISABLE,node)
 for pair in [["npc_id",value("placement_npc")],["definition_path",active_path]]:
  undo.add_do_property(node,pair[0],pair[1]);undo.add_undo_property(node,pair[0],node.get(pair[0]))
 undo.commit_action();node.refresh_definition()
func bind_furniture() -> void:
 var node=selected_node()
 if node==null or not node.has_method("ground_rect"):show_result(Repo.result(false,"INVALID_VALUE","请选择家具"));return
 var script=load("res://src/world/templates/prop_actor.gd")
 if node.get_script()==script:show_result(Repo.result(true,"NO_CHANGE","已使用通用家具绑定"));return
 if not Repo.Catalog.valid_id(value("placement_id")):show_result(Repo.result(false,"INVALID_VALUE","先填写此家具的摆放ID"));return
 var preserved={}
 for key in ["kind","footprint","solid_enabled","caption","interaction_id","display_name","enabled","radius"]:preserved[key]=node.get(key)
 var old_script=node.get_script()
 var undo=get_undo_redo();undo.create_action("接入通用家具绑定",UndoRedo.MERGE_DISABLE,node)
 undo.add_do_method(node,"set_script",script)
 for key in preserved:undo.add_do_property(node,key,preserved[key])
 undo.add_do_property(node,"placement_id",value("placement_id"))
 undo.add_undo_method(node,"set_script",old_script)
 for key in preserved:undo.add_undo_property(node,key,preserved[key])
 undo.commit_action()
 show_result(Repo.result(true,"OK","已绑定；保留现有interaction_id、状态来源与空间字段"))

func room_catalog_path() -> String:
 return Repo.DEV+"rooms.json" if controls.room_scope.selected==0 else Repo.Catalog.ROOMS
func add_candidate() -> void:
 var root=get_editor_interface().get_edited_scene_root()
 if root==null or root.get("room_id")==null or not Repo.Catalog.valid_id(root.room_id):show_result(Repo.result(false,"INVALID_VALUE","当前房间缺少room_id"));return
 if get_editor_interface().save_scene()!=OK:show_result(Repo.result(false,"IO_ERROR","原生场景保存失败"));return
 if candidates.has(root.room_id) and candidates[root.room_id]!=root.scene_file_path:show_result(Repo.result(false,"DUPLICATE_ID","候选房间ID冲突"));return
 if candidates.is_empty():catalog_hash=Repo.hash_file(room_catalog_path())
 candidates[root.room_id]=root.scene_file_path
 refresh_targets();show_result(Repo.result(true,"OK","候选："+str(candidates.keys())+"；设置全部出口后一起发布"))
func publish() -> void:
 var r=factory.publish_rooms(candidates,room_catalog_path(),catalog_hash)
 if r.ok:catalog_hash=Repo.hash_file(room_catalog_path());get_editor_interface().get_resource_filesystem().scan();refresh_targets()
 show_result(r)
func refresh_targets() -> void:
 if not controls.has("target_room"):return
 var rooms=Repo.Catalog.read(room_catalog_path());rooms.merge(candidates,true)
 for key in ["target_room","preview_room"]:
  controls[key].clear()
  for id in rooms:controls[key].add_item(id)
 refresh_spawns()
func refresh_spawns() -> void:
 controls.target_spawn.clear()
 var rooms=Repo.Catalog.read(room_catalog_path());rooms.merge(candidates,true)
 var path=rooms.get(value("target_room"),"")
 if not ResourceLoader.exists(path,"PackedScene"):return
 var room=load(path).instantiate();var markers=room.get_node_or_null("Entrances")
 if markers:
  for child in markers.get_children():controls.target_spawn.add_item(str(child.name))
 room.free()
func connect_exit() -> void:
 var node=selected_node()
 if node==null or node.get("target_room_id")==null:show_result(Repo.result(false,"INVALID_VALUE","请选择出口模板"));return
 var undo=get_undo_redo();undo.create_action("连接出口",UndoRedo.MERGE_DISABLE,node)
 for pair in [["target_room_id",value("target_room")],["target_spawn_id",value("target_spawn")]]:
  undo.add_do_property(node,pair[0],pair[1]);undo.add_undo_property(node,pair[0],node.get(pair[0]))
 undo.commit_action();show_result(Repo.result(true,"OK","出口已连接，记得保存场景"))
func validate_all() -> void:
 var root=get_editor_interface().get_edited_scene_root()
 if root and root.has_method("find_spawn") and get_editor_interface().save_scene()!=OK:
  show_result(Repo.result(false,"IO_ERROR","场景保存失败；未使用旧磁盘数据替代校验"));return
 var issues=[]
 var definitions_seen={}
 for path in [Repo.Catalog.NPCS,Repo.DEV+"npcs.json"]:issues.append_array(Repo.Catalog.npc_issues(Repo.Catalog.read(path),path))
 for path in [Repo.Catalog.ROOMS,Repo.DEV+"rooms.json"]:
  var rooms=Repo.Catalog.read(path)
  if path==room_catalog_path():
   rooms.merge(candidates,true)
   if root and root.get("room_id")!=null and not str(root.room_id).is_empty():rooms[root.room_id]=root.scene_file_path
  issues.append_array(repository.validate_rooms(rooms,path,definitions_seen))
 show_result(Repo.result(issues.is_empty(),"OK" if issues.is_empty() else issues[0].code,"校验完成",{},issues))
func select_issue() -> void:
 var issues=status.get_meta("issues",[])
 if issues.is_empty():return
 var root=get_editor_interface().get_edited_scene_root()
 if root:
  var node=root.find_child(issues[0].object_id,true,false)
  if node:get_editor_interface().edit_node(node)
func start_preview() -> void:
 var r=launcher.start({"mode":"room","target":value("preview_room"),"fixture":"new_game"})
 if r.ok:preview_ids.append(r.payload.session_id)
 show_result(r)
func stop_previews() -> void:
 for id in preview_ids:show_result(launcher.stop(id))
 preview_ids.clear()

func position_node() -> void:
 var node=selected_node()
 if node==null or not node is Node2D:return
 if not value("foot_x").is_valid_float() or not value("foot_y").is_valid_float():show_result(Repo.result(false,"INVALID_VALUE","位置必须是有限数值"));return
 var point=Vector2(value("foot_x").to_float(),value("foot_y").to_float())
 if not is_finite(point.x) or not is_finite(point.y):return
 var undo=get_undo_redo();undo.create_action("调整脚底位置",UndoRedo.MERGE_DISABLE,node)
 undo.add_do_property(node,"position",point);undo.add_undo_property(node,"position",node.position);undo.commit_action()
 show_result(Repo.result(true,"OK","场景位置已更新；空间仍仅保存于tscn"))

func _input(event: InputEvent) -> void:
 if not is_instance_valid(dock) or tabs.current_tab!=0 or not event is InputEventKey or not event.pressed or event.echo:return
 var focused=dock.get_viewport().gui_get_focus_owner()
 if focused==null or not dock.is_ancestor_of(focused) or not history.has(active_path):return
 if event.ctrl_pressed and event.keycode==KEY_Z:
  if event.shift_pressed:history[active_path].redo()
  else:history[active_path].undo()
  dock.get_viewport().set_input_as_handled()

func add_access() -> void:
 var root=get_editor_interface().get_edited_scene_root()
 var id=value("placement_id")
 if root==null or not root.has_method("find_spawn") or not Repo.Catalog.valid_id(id) or root.get_node_or_null(NodePath(id))!=null:
  show_result(Repo.result(false,"INVALID_VALUE","接近点需要唯一合法名称和地面房间"));return
 if not value("foot_x").is_valid_float() or not value("foot_y").is_valid_float():return
 var point=Vector2(value("foot_x").to_float(),value("foot_y").to_float())
 if not is_finite(point.x) or not is_finite(point.y):return
 var node=Marker2D.new();node.name=id;node.position=point
 var undo=get_undo_redo();undo.create_action("添加房间接近点",UndoRedo.MERGE_DISABLE,root)
 undo.add_do_method(root,"add_child",node,true);undo.add_do_method(node,"set_owner",root)
 undo.add_do_reference(node);undo.add_undo_method(root,"remove_child",node);undo.commit_action()
 refresh_access();show_result(Repo.result(true,"OK","接近点已创建；选择NPC后绑定"))
func refresh_access() -> void:
 controls.access_marker.clear()
 var root=get_editor_interface().get_edited_scene_root()
 if root:
  for child in root.get_children():
   if child is Marker2D:controls.access_marker.add_item(str(child.name))
func assign_access() -> void:
 var node=selected_node()
 var root=get_editor_interface().get_edited_scene_root()
 if node==null or node.get("access_anchor")==null or value("access_marker").is_empty():
  show_result(Repo.result(false,"INVALID_VALUE","请选择NPC和房间接近点"));return
 var marker=root.get_node_or_null(NodePath(value("access_marker")))
 if not marker is Marker2D:return
 var undo=get_undo_redo();undo.create_action("绑定外部接近点",UndoRedo.MERGE_DISABLE,node)
 undo.add_do_property(node,"access_anchor",node.get_path_to(marker));undo.add_undo_property(node,"access_anchor",node.access_anchor);undo.commit_action()
 node.queue_redraw();show_result(Repo.result(true,"OK","外部接近点已绑定；保存场景后校验"))

func rename_placement() -> void:
 var node=selected_node()
 var id=value("placement_id")
 if node==null or node.get("placement_id")==null or not Repo.Catalog.valid_id(id):
  show_result(Repo.result(false,"INVALID_VALUE","请选择模板节点并填写合法ID"));return
 for child in node.get_parent().get_children():
  if child!=node and child.get("placement_id")==id:
   show_result(Repo.result(false,"DUPLICATE_ID","同一房间已有此摆放ID"));return
 var undo=get_undo_redo();undo.create_action("设置摆放身份",UndoRedo.MERGE_DISABLE,node)
 undo.add_do_property(node,"placement_id",id);undo.add_undo_property(node,"placement_id",node.placement_id)
 if node.get("npc_id")!=null or node.get("target_room_id")!=null:
  undo.add_do_property(node,"interaction_id",id);undo.add_undo_property(node,"interaction_id",node.interaction_id)
 undo.commit_action();show_result(Repo.result(true,"OK","摆放身份已显式更新；内容身份不变"))
