@tool
extends RefCounted
signal changed
const Repo=preload("res://src/content/content_repository.gd")
const Contract=preload("res://src/content/dialogue_contract.gd")
var repo=Repo.new()
var path=""
var source_hash=""
var data={}
var saved={}
var selected=""
var choice_index=0
var undo=UndoRedo.new()
var last_edit=0
var last_key=""
func dispose():
 undo.clear_history();undo.free()
func open(file: String) -> Dictionary:
 var r=repo.load_document(file)
 if not r.ok:return r
 if not editable_structure(r.payload.data):return Repo.result(false,"INVALID_VALUE","节点需要文字字段和对象选项数组；原文件未改写，请修复结构后重载")
 path=file;source_hash=r.payload.source_hash;data=r.payload.data;saved=data.duplicate(true)
 selected=data.keys()[0] if not data.is_empty() else ""
 return r
func state() -> String:
 if Repo.hash_file(path)!=source_hash:return "CONFLICT"
 return "CLEAN" if data==saved else "DIRTY"
func apply(value: Dictionary,node: String):
 data=value.duplicate(true);selected=node if data.has(node) else (data.keys()[0] if not data.is_empty() else "")
 recover();changed.emit()
func edit(value: Dictionary,label: String,node: String="",merge_key: String=""):
 if value==data:return
 var now=Time.get_ticks_msec()
 var merge=UndoRedo.MERGE_ENDS if merge_key!="" and merge_key==last_key and now-last_edit<1000 else UndoRedo.MERGE_DISABLE
 undo.create_action(label,merge)
 undo.add_do_method(apply.bind(value,selected if node.is_empty() else node))
 undo.add_undo_method(apply.bind(data.duplicate(true),selected))
 undo.commit_action();last_edit=now;last_key=merge_key
func new_node(id: String,copy: bool=false) -> Dictionary:
 if not Repo.Catalog.valid_id(id) or data.has(id):return Repo.result(false,"DUPLICATE_ID","请填唯一合法节点ID")
 var next=data.duplicate(true)
 next[id]=data[selected].duplicate(true) if copy and data.has(selected) else {"speaker":"旁白","text":"新的对白。","options":[{"id":"leave","text":"返回探索","action":"close"}]}
 edit(next,"复制节点（共享原奖励来源）" if copy else "新增节点",id)
 return Repo.result(true,"OK","节点已加入草稿；复制保留原目标与奖励来源")
func add_choice():
 if not data.has(selected):return
 var next=data.duplicate(true);var ids=[]
 for o in next[selected].options:ids.append(o.get("id",""))
 var n=1
 while "choice_%d"%n in ids:n+=1
 next[selected].options.append({"id":"choice_%d"%n,"text":"新选项","action":"close"})
 choice_index=next[selected].options.size()-1;edit(next,"新增选项")
func move_choice(delta: int):
 var next=data.duplicate(true);var options=next[selected].options
 var destination=choice_index+delta
 if destination<0 or destination>=options.size():return
 var o=options.pop_at(choice_index);options.insert(destination,o);choice_index=destination;edit(next,"调整选项顺序")
func delete_choice():
 var next=data.duplicate(true)
 if choice_index<0 or choice_index>=next[selected].options.size():return
 next[selected].options.remove_at(choice_index);choice_index=maxi(0,choice_index-1);edit(next,"删除选项")
func delete_node(redirect: String="") -> Dictionary:
 if data.size()<2:return Repo.result(false,"INVALID_VALUE","至少保留一个可关闭节点")
 var refs=Contract.references(path,selected,{path:data})
 if not redirect.is_empty() and (redirect==selected or not data.has(redirect)):return Repo.result(false,"MISSING_REFERENCE","重定向目标无效")
 for ref in refs:
  if redirect.is_empty() or ref.file!=path:return Repo.result(false,"REFERENCED_NODE","先处理引用；外部引用须在各文件修改并保存",{},refs)
 var next=data.duplicate(true)
 if not redirect.is_empty():
  for n in next.values():
   for o in n.get("options",[]):
    if Contract.target_path(path,o.get("next",""))==path and Contract.target_node(o.get("next",""))==selected:o.next=redirect
 next.erase(selected);edit(next,"重定向并删除节点" if not redirect.is_empty() else "删除节点",next.keys()[0])
 return Repo.result(true,"OK","草稿操作完成；可一次撤销")
func save() -> Dictionary:
 var r=repo.save_document({"path":path,"data":data},source_hash)
 if r.ok:source_hash=Repo.hash_file(path);saved=data.duplicate(true)
 recover(r.ok);changed.emit();return r
func save_as(target: String) -> Dictionary:
 if not "/dialogues/" in target or not target.ends_with(".json") or not Repo.Catalog.valid_id(target.get_file().get_basename()):return Repo.result(false,"INVALID_VALUE","请选择对白目录内的合法新JSON名称")
 return repo.save_document({"path":target,"data":data},"",true)
func recovery_path() -> String:return "res://.godot/content_tools/drafts/dialogue_"+path.sha256_text()+".json"
func recover(force:bool=false):
 if path.is_empty() or (not force and data==saved):return
 DirAccess.make_dir_recursive_absolute(recovery_path().get_base_dir())
 repo._write(recovery_path(),JSON.stringify({"path":path,"source_hash":source_hash,"data":data,"saved":saved,"selected":selected}))
func restore() -> Dictionary:
 var d=Repo.Catalog.read(recovery_path())
 if d.get("path","")!=path or not d.get("data") is Dictionary or not editable_structure(d.data):return Repo.result(false,"IO_ERROR","没有可恢复草稿")
 # Restore into memory with its original hash; never adopt the external hash.
 source_hash=d.source_hash;saved=d.get("saved",{});edit(d.data,"恢复草稿",d.get("selected",selected))
 return Repo.result(true,"OK","已恢复到内存；"+state()+"；磁盘未改写")

static func editable_structure(value:Dictionary) -> bool:
 for node in value.values():
  if not node is Dictionary or not node.get("speaker") is String or not node.get("text") is String or not node.get("options") is Array:return false
  for option in node.options:
   if not option is Dictionary or not option.get("text") is String:return false
 return not value.is_empty()
