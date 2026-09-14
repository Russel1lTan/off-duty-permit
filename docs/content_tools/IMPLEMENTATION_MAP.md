# F12.6A–C 实际实现映射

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

## F12.6C 实际适配

| 职责 | 权威接口 |
|---|---|
| 敌人参数 | content/enemies.json → ContentRegistry.enemies → BattleState.configure → 新Fighter；id/name/hp/attack_power/defense/visual_id/可选visual_scene/status_actions |
| 舞台 | content/arenas.json的id/scene；battle_arena.tscn/gd持有脚点、标题、颜色；ArenaContract验证表现树与锚点 |
| 视觉 | battle_actor_view.tscn/gd包装actor_visual.gd或无脚本自定义视觉，动画完成信号不推进Model/Controller；Stage使用锚点绘制数字和血条 |
| 遭遇 | content/encounters.json → battle_available/begin_battle/settle_battle；enemy_id/arena_id/condition/reward_mode/reward_source/victory_resolution |
| 普通奖励 | 新遭遇内reward={xp,drops}由install_encounter_rewards映射到同一RewardService目录；旧柜子仍用原rewards.json来源encounter:office_urge_cabinet:v1 |
| 目标/练习 | objective模式复用ObjectiveService及真实胜利上下文；practice不记录完成/奖励，但沿原状态和物品消耗 |
| 编辑器 | combat/panel.gd第6/7页；combat/document.gd每文档草稿/UndoRedo/恢复；ContentRepository显式CombatContract分派与原安全保存协议 |
| 地图/对白触发 | encounter_actor.tscn继承prop_actor；World.request_encounter → confirm_encounter → BattleController.start；DialogueContract action=encounter同入口 |
| 冻结预览 | BattlePreview.prepare接收5字段mode/target/room/fixture/bundle，生成9字段request；冻结enemies/encounters/arenas/objectives/rewards/checks及场景；PreviewContext在保存与World之前注入 |
| 存档 | 同root6/schema5；normalize_save接受仅预览注入目录；新合法遭遇完成/奖励账本复用原模型，正式目录拒绝dev来源 |
| 动态生产资源 | export_presets包含content/*.json；排除addons/examples/tests/artifacts及草稿；运行端不实例化EditorPlugin |

默认催办柜HP30/raw7/def0及周期规则保持，BattleData默认仅兼容原调用。新敌人不能靠改BattleData或写ID分支实现。旧encounter.status_actions仍可读取，现行默认来自enemy.status_actions；原every=0单次练习规则显式mode=once，不允许普通周期N0。

制作注册目录examples/content_authoring/combat/，地面房间仍由examples/content_authoring/rooms.json注册。正式新增内容必须显式进入content对应目录，不自动把dev复制进生产。C不改F13的102XP预算。冻结点1d203250fc1be85ac896059f67f254aee23c4d24，样例/测试提交947d3c386b109e9fc56f820ba89ec55e65a90d5a；最终验收版本以C报告为准。
