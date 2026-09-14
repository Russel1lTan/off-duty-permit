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
