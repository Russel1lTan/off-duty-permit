# F12.6A 实际实现映射

| 契约 | 实现与调用者 |
|---|---|
| NPC定义与房间目录 | content/npcs.json、content/rooms.json；AuthoringCatalog纯读取/校验 |
| 角色模板 | src/world/templates/npc_actor.gd/tscn；definition_path+npc_id，房间placement_id+transform+Marker |
| 外观 | npc_visual.tscn、whole_visual.tscn；脚底原点，head/interaction_hint；不保存状态 |
| 房间底板 | 既有ground_room_template.tscn、room_base.gd；正式三房间与样例共用 |
| 家具/门 | prop_actor.gd、exit_actor.gd，独立Base shape；复用旧ground_prop与Quest事务 |
| 读取/安全保存 | ContentRepository.load_document(path)、save_document(doc,hash,create)、validate_rooms(rooms,path,seen)、list_ids、find_references |
| 显式创建 | TemplateFactory.create_npc_definition(request)、create_room(request)、make_placement(kind,id,npc,path)、publish_rooms(candidates,path,hash) |
| 编辑器 | addons/project_content_tools/plugin.gd；实际控件、每文档UndoRedo、场景EditorUndoRedoManager |
| 预览进程 | PreviewLauncher.start({mode:room,target,fixture:new_game})/stop(id)；独立进程+冻结overlay+owner token |
| 启动上下文 | GameState.context=PreviewContext.detect()在模型与World保存UI前建立；私有--content-preview=res://.../request.json |
| 预览保存 | PreviewSaveService沿用SaveService正文校验，路径限定session/saves；私有location.json保存dev房间，正式schema不变 |
| 运行路由 | SceneRouter从单一content/rooms.json读取，预览仅注入context.rooms；正式GameState位置校验读同一目录+PackedScene入口 |
| 既有业务 | 原InteractionController、World、QuestInteractions、Dialogue数据及RPG服务继续唯一持有行为与状态 |

正式保持save root6/schema5。只保留旧正式身份，dev空间不写入正式模型。原三NPC使用legacy_visual维持识别，原酒馆Cabinet接入prop_actor而不重写取表事务。对话开始时选择入口；共享定义不共享临时游标。

A只能预览已发布room/new_game，未知模式或请求字段拒绝；B/C扩展须沿同一入口显式添加白名单，不另外启动正式世界。原定义中的entry_rules/visibility_condition可以沿JSON字段编辑，工具显示完整只读JSON，不提前提供B/C空界面。

## F12.6B 实际适配（开发检查点）

| 原权威字段/职责 | 实际接口 |
|---|---|
| 根 node_id → {speaker,text,options} | 无新剧情容器；DialogueContract.validate/references；speaker是自由显示文字，speaker_id可选引用 |
| options.text/action/next/condition/item_id | 表单保留现有字段及未知元数据；next支持原局部节点及显式file:node；旧选项无id仍兼容 |
| 新 options.id/check_id/skill_id/objective_id/method_id | id仅显式新建分配；check复用CheckService，objective复用ObjectiveService，不提供任意奖励脚本 |
| 文档操作 | dialogue/document.gd open/edit/new_node/add_choice/move_choice/delete_node/save/save_as/restore；每文档UndoRedo，按输入字段/1秒合并 |
| 编辑器UI | dialogue/panel.gd；同一插件第5页“对白”，中文TextEdit、OptionButton、确认对话框、上下工具栏 |
| 保护保存 | ContentRepository检测重复JSON键与行错误；对白显式分派到薄校验层，仍单文件hash/临时/备份/替换 |
| 真实运行 | World.show_dialogue/on_dialogue_choice；面板传回冻结选择token，执行前重检；旧事务仍由World/Quest/Objectives处理 |
| 隔离预览 | PreviewLauncher.start dialogue请求6字段；生成10字段私有会话请求和冻结documents/support/npcs；不是Godot内置参数 |
| 合法夹具 | dialogue_preview.gd，原取表/办证/状态补给+薄荷茶/目标事务；机敏2或4，不直接伪造属性/XP |
| 保存 | SaveService.validation_catalog只在PreviewSaveService注入；同normalize_save、同root6/schema5；正式默认catalog拒绝dev账本 |

正式NPC互动提示使用NPC display_name；对白标题由正文节点speaker拥有，避免编辑器说话人被隐藏覆盖。新会话/新交谈加载，正在显示的快照不热换。dev_intro_reward及dev_observe_wits3只在examples/content_authoring/dialogue_support；凉茶1/XP0，固定objective来源。不新增正式奖励或F13内容。
