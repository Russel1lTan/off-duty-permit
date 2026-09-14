extends RefCounted
const Repo = preload("res://src/content/content_repository.gd")
var active := false
var valid := true
var error := ""
var session_dir := ""
var request := {}
var rooms := {}
var dialogues := {}
var support := {}
var npcs := {}
var registry: RefCounted
var room_id := ""
var spawn_id := "default_safe"
static func detect():
 var c = load("res://src/content/preview_context.gd").new()
 var args = OS.get_cmdline_user_args()
 var selected := ""
 for arg in args:
  if arg.begins_with("--content-preview"):
   c.active = true
   if arg.begins_with("--content-preview="): selected = arg.trim_prefix("--content-preview=")
 if not c.active: return c
 if not OS.has_feature("editor") or selected.is_empty() or not selected.begins_with("res://.godot/content_tools/sessions/") or not selected.ends_with("/request.json") or not Repo.safe_path(selected):
  c.valid = false;c.error = "PREVIEW_UNSAFE: 非法制作请求或正式导出入口";return c
 c.session_dir = selected.get_base_dir()
 c.request = Repo.Catalog.read(selected)
 var r: Dictionary = c.request
 if r.get("mode","")=="battle":
  preload("res://src/content/battle_preview.gd").read_context(c)
  return c
 var dialogue_mode=r.get("mode","")=="dialogue"
 var allowed_fixture=r.get("fixture","") in preload("res://src/content/dialogue_preview.gd").FIXTURES if dialogue_mode else r.get("fixture","")=="new_game"
 if r.keys().size() != (10 if dialogue_mode else 7) or r.get("mode","") not in ["room","dialogue"] or not allowed_fixture or r.get("session_id","") != c.session_dir.get_file() or not Repo.Catalog.valid_id(r.get("session_id","")) or r.get("seed",-1) != 0 or r.get("catalog","") != c.session_dir+"/overlay/rooms.json":
  c.valid = false;c.error = "PREVIEW_UNSAFE: 请求字段不符合白名单";return c
 var owner = Repo.Catalog.read(c.session_dir+"/owner.json")
 if owner.get("token","") != r.get("token","") or str(r.get("token","")).length() < 16:
  c.valid = false;c.error = "PREVIEW_UNSAFE: 无会话所有权";return c
 c.rooms = Repo.Catalog.read(r.catalog)
 if not c.rooms.has("tavern" if dialogue_mode else r.get("target","")):
  c.valid = false;c.error = "PREVIEW_UNSAFE: 未注册目标";return c
 for path in c.rooms.values():
  if not path is String or not path.begins_with(c.session_dir+"/overlay/") or not Repo.safe_path(path):
   c.valid = false;c.error = "PREVIEW_UNSAFE: 非会话房间资源";return c
 if dialogue_mode:
  if r.get("dialogue_catalog","")!=c.session_dir+"/overlay/dialogues.json" or not Repo.safe_path(r.dialogue_catalog) or r.get("entry","") not in ["当前节点","正式NPC入口"] or not r.get("target") is String or not Repo.safe_path(r.target) or r.target not in preload("res://src/content/dialogue_contract.gd").paths():
   c.valid=false;c.error="PREVIEW_UNSAFE: 白名单对白路径无效";return c
  var frozen=Repo.Catalog.read(r.dialogue_catalog)
  if frozen.keys().size()!=3 or not frozen.get("documents") is Dictionary or not frozen.get("support") is Dictionary or not frozen.get("npcs") is Dictionary:
   c.valid=false;c.error="PREVIEW_UNSAFE: 冻结内容无效";return c
  c.dialogues=frozen.documents;c.support=frozen.support;c.npcs=frozen.npcs
  if not c.dialogues.get(r.target.get_file().get_basename(),{}).has(r.get("node","")):
   c.valid=false;c.error="PREVIEW_UNSAFE: 冻结入口缺失";return c
  c.room_id="tavern";c.spawn_id="default"
 else:c.room_id = r.target
 return c
func configure_world(world: Node2D) -> void:
 if not active: return
 world.save_directory = session_dir+"/saves"
 world.start_with_title = false
func write_owner() -> void:
 var file = FileAccess.open(session_dir+"/running.json",FileAccess.WRITE)
 if file != null:
  file.store_string(JSON.stringify({"pid":OS.get_process_id(),"token":request.token}));file.close()

func configure_model(model:RefCounted) -> void:
 if active and valid and request.mode=="battle":
  error=preload("res://src/content/battle_preview.gd").configure(model,support)
  valid=error.is_empty();registry=model.registry
  return
 if not active or not valid or request.mode!="dialogue":return
 model.registry=load("res://src/rpg/content_registry.gd").new()
 error=preload("res://src/content/dialogue_preview.gd").configure(model,support,request.fixture)
 valid=error.is_empty();registry=model.registry
