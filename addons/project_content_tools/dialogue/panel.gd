@tool
extends VBoxContainer
const Doc=preload("res://addons/project_content_tools/dialogue/document.gd")
const Contract=preload("res://src/content/dialogue_contract.gd")
const Repo=preload("res://src/content/content_repository.gd")
var host
var controls={}
var docs={}
var current
var filling=false
var status:RichTextLabel
var path_label:Label
var pending_delete=""
var confirm:ConfirmationDialog
func setup(plugin):
 host=plugin;name="对白";size_flags_horizontal=Control.SIZE_EXPAND_FILL
 line("search","搜索文件").text_changed.connect(func(_t):refresh_files())
 pick("files","对白文件",[]).item_selected.connect(func(i):open_file(controls.files.get_item_metadata(i)))
 var bar=HFlowContainer.new();add_child(bar)
 for pair in [["保存",save_current],["撤销",func():if current:current.undo.undo()],["重做",func():if current:current.undo.redo()],["预览",preview]]:
  var b=Button.new();b.text=pair[0];b.pressed.connect(pair[1]);bar.add_child(b)
 line("new_file","新文件/复制目标路径","res://examples/content_authoring/dialogues/dev_frontdesk.json")
 action("create_file","新建对白文件",create_file)
 action("copy_file","另存/复制到未占用路径",func():if current:result(current.save_as(controls.new_file.text));refresh_files())
 pick("nodes","节点（稳定ID）",[]).item_selected.connect(func(i):current.selected=controls.nodes.get_item_text(i);current.choice_index=0;fill())
 line("new_node","新节点ID")
 action("add_node","新增节点",func():if current:result(current.new_node(controls.new_node.text)))
 action("copy_node","复制节点（共享原奖励来源）",func():if current:result(current.new_node(controls.new_node.text,true)))
 line("speaker","说话人（显示文字）").text_changed.connect(func(_t):edit_node("speaker"))
 label("正文（中文多行；方向键移动光标）")
 var body=TextEdit.new();body.name="body";body.custom_minimum_size.y=180;body.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY;body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;add_child(body);controls.body=body;body.text_changed.connect(func():edit_node("text"))
 line("note","备注（可选）").text_changed.connect(func(_t):edit_node("note"))
 pick("choices","选项",[]).item_selected.connect(func(i):current.choice_index=i;fill_choice())
 line("choice_text","选项文字").text_changed.connect(func(_t):edit_choice())
 pick("condition","显示/执行条件",Contract.CONDITIONS).item_selected.connect(func(_i):edit_choice())
 pick("check","属性判定",[""]).item_selected.connect(func(_i):edit_choice())
 pick("skill","已学技能条件",[""]).item_selected.connect(func(_i):edit_choice())
 pick("action","一个事务或纯跳转/关闭",Contract.ACTIONS).item_selected.connect(func(_i):edit_choice())
 pick("encounter","开始遭遇",[""]).item_selected.connect(func(_i):edit_choice())
 pick("objective","目标（来源固定）",[""]).item_selected.connect(func(_i):refresh_methods();edit_choice())
 pick("method","原子解法",[""]).item_selected.connect(func(_i):edit_choice())
 line("next","下一节点（留空关闭/既有事务结果；跨文件 file:node）").text_changed.connect(func(_t):edit_choice())
 action("add_choice","新增选项",func():if current:current.add_choice())
 action("up","选项上移",func():if current:current.move_choice(-1))
 action("down","选项下移",func():if current:current.move_choice(1))
 action("delete_choice","删除当前选项…",func():ask_delete("choice"))
 line("redirect","删除时同文件重定向目标（空=直接删）")
 action("references","查看全目录引用",show_references)
 action("delete_node","删除/重定向节点…",func():ask_delete("node"))
 action("undo","撤销当前对白",func():if current:current.undo.undo())
 action("redo","重做当前对白",func():if current:current.undo.redo())
 action("validate","校验草稿与引用",validate_current)
 action("save","保存当前对白（Ctrl+S）",save_current)
 action("reload","重载磁盘（保留恢复副本）",reload_current)
 action("recover","恢复未保存草稿",func():if current:result(current.restore()))
 pick("fixture","隔离预设",["new_game","has_form","permit_issued","wits_insufficient","wits_sufficient","reward_available","reward_claimed"])
 pick("entry","预览入口",["当前节点","正式NPC入口"])
 pick("draft","预览内容",["当前草稿","已保存版本"])
 action("preview","启动真实对白隔离预览",preview)
 action("stop","停止本工具预览",func():host.stop_previews())
 path_label=label("")
 status=RichTextLabel.new();status.custom_minimum_size.y=160;status.fit_content=true;add_child(status)
 label("未知元字段保留（只读）；旧无ID选项不自动重编号")
 var raw=TextEdit.new();raw.name="raw";raw.editable=false;raw.custom_minimum_size.y=120;add_child(raw);controls.raw=raw
 confirm=ConfirmationDialog.new();confirm.title="确认删除草稿内容";confirm.dialog_text="";add_child(confirm);confirm.confirmed.connect(delete_confirmed)
 refresh_files()
func label(text: String) -> Label:
 var c=Label.new();c.text=text;c.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(c);return c
func line(id:String,title:String,text:String="") -> LineEdit:
 label(title);var c=LineEdit.new();c.name=id;c.text=text;c.select_all_on_focus=true;add_child(c);controls[id]=c;return c
func pick(id:String,title:String,items:Array) -> OptionButton:
 label(title);var c=OptionButton.new();c.name=id;c.fit_to_longest_item=false;c.clip_text=true;add_child(c);controls[id]=c
 for item in items:c.add_item(str(item))
 return c
func action(id:String,title:String,callback:Callable):
 var c=Button.new();c.name=id;c.text=title;c.clip_text=true;c.tooltip_text=title;c.pressed.connect(callback);add_child(c);controls[id]=c
func value(id:String) -> String:
 var c=controls[id];return c.get_item_text(c.selected) if c is OptionButton and c.selected>=0 else (c.text if c is LineEdit else "")
func select(id:String,text:String):
 var c=controls[id];c.select(-1)
 for i in c.item_count:
  if c.get_item_text(i)==text:c.select(i);return
 if not text.is_empty():c.add_item(text);c.select(c.item_count-1)
func refresh_files():
 if not controls.has("files"):return
 controls.files.clear()
 for path in Contract.paths():
  if not value("search").is_empty() and value("search").to_lower() not in path.to_lower():continue
  var c=controls.files;c.add_item(path.get_file().get_basename()+ (" · 样例" if "examples/" in path else " · 正式"));c.set_item_metadata(c.item_count-1,path)
  if current and current.path==path:c.select(c.item_count-1)
 if current==null and controls.files.item_count:open_file(controls.files.get_item_metadata(0))
func open_file(path:String):
 if not docs.has(path):
  var d=Doc.new();var r=d.open(path)
  if not r.ok:d.dispose();result(r);return
  docs[path]=d;d.changed.connect(func():if current==d:fill())
 current=docs[path];current.last_key="";refresh_catalog();fill()
func refresh_catalog():
 var catalog=Contract.tables(not current.path.begins_with(Contract.ROOTS[0]))
 for pair in [["check","checks"],["skill","skills"],["objective","objectives"]]:
  controls[pair[0]].clear();controls[pair[0]].add_item("")
  for id in catalog[pair[1]]:controls[pair[0]].add_item(id)
func refresh_methods():
 controls.method.clear();controls.method.add_item("")
 var catalog=Contract.tables(not current.path.begins_with(Contract.ROOTS[0]))
 for id in catalog.objectives.get(value("objective"),{}).get("methods",{}):controls.method.add_item(id)
func fill():
 if current==null:return
 filling=true
 controls.nodes.clear()
 for id in current.data:controls.nodes.add_item(id)
 select("nodes",current.selected)
 var n=current.data.get(current.selected,{})
 if not n is Dictionary:n={}
 for pair in [["speaker","speaker"],["body","text"],["note","note"]]:
  var text=str(n.get(pair[1],""))
  if controls[pair[0]].text!=text:controls[pair[0]].text=text
 controls.choices.clear()
 for o in n.get("options",[]):controls.choices.add_item(str(o.get("id","旧选项"))+" · "+str(o.get("text","")))
 current.choice_index=clampi(current.choice_index,0,maxi(0,controls.choices.item_count-1));controls.choices.select(current.choice_index if controls.choices.item_count else -1)
 controls.raw.text=JSON.stringify(n,"  ")
 path_label.text=current.path+"\n"+current.state()
 filling=false;fill_choice()
func fill_choice():
 filling=true
 var options=current.data.get(current.selected,{}).get("options",[])
 var o=options[current.choice_index] if current.choice_index<options.size() else {}
 for pair in [["choice_text","text"],["next","next"]]:
  if controls[pair[0]].text!=str(o.get(pair[1],"")):controls[pair[0]].text=str(o.get(pair[1],""))
 var encounters=Contract.tables(not current.path.begins_with(Contract.ROOTS[0])).encounters
 controls.encounter.clear();controls.encounter.add_item("")
 for id in encounters:controls.encounter.add_item(id)
 for pair in [["action","action"],["condition","condition"],["check","check_id"],["skill","skill_id"],["objective","objective_id"],["encounter","encounter_id"]]:select(pair[0],o.get(pair[1],"always" if pair[0]=="condition" else ""))
 refresh_methods();select("method",o.get("method_id",""));filling=false
func edit_node(field:String):
 if filling or current==null or not current.data.has(current.selected):return
 var next=current.data.duplicate(true);var input="body" if field=="text" else field
 next[current.selected][field]=controls[input].text
 current.edit(next,"编辑正文/说话人",current.selected,current.selected+":"+field)
func edit_choice():
 if filling or current==null or current.choice_index>=current.data[current.selected].options.size():return
 var next=current.data.duplicate(true);var o=next[current.selected].options[current.choice_index]
 o.text=value("choice_text");o.action=value("action")
 for pair in [["condition","condition"],["check","check_id"],["skill","skill_id"],["next","next"],["objective","objective_id"],["method","method_id"],["encounter","encounter_id"]]:
  var v=value(pair[0])
  if v.is_empty() or (pair[0]=="condition" and v=="always"):o.erase(pair[1])
  else:o[pair[1]]=v
 current.edit(next,"编辑选项",current.selected,current.selected+":choice:"+str(current.choice_index))
func result(r:Dictionary):
 if not is_instance_valid(status):return
 status.text=r.code+"："+r.message
 for issue in r.get("issues",[]):status.text+="\n"+issue.file+" :: "+issue.object_id+" / "+issue.field+" — "+issue.message
 if r.get("payload",{}).has("loaded_hash"):status.text+="\n加载hash："+r.payload.loaded_hash+"\n磁盘hash："+r.payload.current_hash
 status.set_meta("result",r)
 if current:path_label.text=current.path+"\n"+current.state()
func show_references():
 if current:result(Repo.result(true,"OK","引用（跨文件须分别保存）",{},Contract.references(current.path,current.selected,{current.path:current.data})))
func ask_delete(kind:String):
 if not current:return
 pending_delete=kind
 if kind=="node":
  show_references();confirm.dialog_text="删除节点 "+current.selected+"；同文件重定向到："+value("redirect")+"\n已绑定奖励不会因此撤销。此操作可撤销。"
 else:
  var options=current.data[current.selected].options
  if current.choice_index>=options.size():return
  confirm.dialog_text="删除选项："+JSON.stringify(options[current.choice_index])+"\n可撤销；不会撤销已经领取的奖励。"
 confirm.popup_centered(Vector2i(540,220))
func delete_confirmed():
 if pending_delete=="node":result(current.delete_node(value("redirect")))
 else:current.delete_choice()
func validate_current():
 if current:
  var issues=Contract.validate(current.data,current.path);result(Repo.result(issues.is_empty(),"OK" if issues.is_empty() else issues[0].code,"草稿校验",{},issues))
func save_current():
 if current:
  result(current.save())
  host.get_editor_interface().get_resource_filesystem().scan()
func reload_current():
 if current:
  current.recover();var path=current.path;var old=current;docs.erase(path);current=null;old.dispose();open_file(path);result(Repo.result(true,"OK","已重载磁盘，旧草稿可恢复"))
func create_file():
 var d=Doc.new();d.data={"start":{"speaker":"旁白","text":"这里不处理问题，只处理问题的编号。","options":[{"id":"leave","text":"返回探索","action":"close"}]}}
 var r=d.save_as(value("new_file"));d.dispose();result(r)
 if r.ok:refresh_files();open_file(value("new_file"))
func preview():
 if not current:return
 var payload={"mode":"dialogue","target":current.path,"node":current.selected,"fixture":value("fixture"),"entry":value("entry"),"data":current.data if controls.draft.selected==0 else Repo.Catalog.read(current.path)}
 var r=host.launcher.start(payload)
 if r.ok:host.preview_ids.append(r.payload.session_id)
 result(r)
func _input(event:InputEvent):
 if not is_visible_in_tree() or not current or not event is InputEventKey or not event.pressed or event.echo:return
 var focused=get_viewport().gui_get_focus_owner()
 if focused==null or not is_ancestor_of(focused):return
 if event.ctrl_pressed and event.keycode in [KEY_Z,KEY_S]:
  get_viewport().set_input_as_handled()
  if event.keycode==KEY_S:save_current()
  elif event.shift_pressed:current.undo.redo()
  else:current.undo.undo()
func _exit_tree():
 for d in docs.values():d.recover()
func _notification(what:int):
 if what==NOTIFICATION_PREDELETE:
  for d in docs.values():d.dispose()
  docs.clear()
