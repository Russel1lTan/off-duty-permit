# 内容工具箱：F12.6A–C 操作指南

状态：F12.6A/B/C均VERIFIED。当前完整证据见test_reports/F12_6C.md，A/B历史报告保留。下一轮F13 READY但未启动。

## 打开工具

用锁定的 Godot 4.6.1 打开根目录 project.godot。右侧出现“内容工具箱”；项目设置 → Plugins 可开关 Project Content Tools。现在有 NPC、房间、模板、校验／预览、对白、敌人、遭遇七页；标签右侧箭头可翻页。面板可滚动；Godot dock 右上角菜单 → Make Floating 可浮动后拉宽。系统150%显示缩放下，请求1280×720的编辑器实际最小窗口为1536×900；较窄停靠区会裁切长字段，应拖宽或使用660×900浮动面板，1920×1080也已实际验证。

## 创建角色与摆放

1. NPC页默认“制作样例”，填写新英文小写ID、中文名、检查文字，选外观及现有对白，再点“新建／复制为新角色”。这是显式文件保存。已有角色选择下拉后，编辑仅改草稿；点“保存当前定义”才写盘。
2. 打开一个地面房间。模板页选NPC、填写房间内唯一摆放ID及NPC定义ID，点“放入当前房间”。也可点“在文件系统定位模板”，把 npc_actor.tscn 从文件树拖到二维画布，然后“绑定当前NPC”和“设置所选节点摆放ID”。
3. 在二维画布移动所选NPC，或填写脚底X/Y并应用。Inspector的Initial Facing只翻外观；Base/CollisionShape2D是实际脚底底座，选中shape可调整尺寸。不要拿整幅角色图当碰撞。
4. 柜台后角色：放置“柜台”，在前方合法脚点填写坐标和唯一名称，点“添加房间接近点”；重新选择NPC，刷新接近点列表并绑定。无需手写NodePath。
5. Ctrl+S保存场景。临时VisualRoot不保存，重开时从同一JSON定义生成。两处相同NPC可共用npc_id，但placement_id必须分开。

定义完整JSON在面板底部只读显示，未知元数据保留。entry_rules与visibility_condition沿用既有条件，A不提供对白正文或战斗参数编辑器。正式角色身份、奖励来源不能因中文改名而改动。

## 创建与连接房间

房间页填写新ID、标题、未占用的res://examples/content_authoring/*.tscn路径，选indoor/outdoor，点击新建。底板复用 ground_room_template.tscn，保留边界、排序和安全入口。复制当前房间必须新路径、新ID；出口先清空目标，重新连接。

模板页可放柜台、NPC、交互家具、阻挡家具、草地装饰及出口。场景中位置、shape、Access为唯一空间权威；JSON不能再写坐标。现有酒馆柜子已经接入通用家具脚本，原interaction_id和取物事务保留；“所选家具接入通用绑定”可把其他旧家具显式绑定，保留原业务字段。

两间房分别保存并加入候选，再选择每扇门，刷新目标房间/入口，下拉连接、保存。最后“校验并发布整组候选”一次更新rooms.json；一处门错误就不发布整组。目录提交是单文件事务，不是跨场景文件锁。

Exit Access必须在可见门洞前的合法脚点，不能拿偏下的Entrances出生点代替。新出口模板Access默认(0,47)，应按实际门图校准并逐门站点观察；不得恢复旧104/94/170偏移。原三房间用户校准保持。更多空间规则见 ROOM_GROUND_AUTHORING.md。

## 校验与预览

“保存当前场景并校验全部目录”会调用Godot原生场景保存，然后检查当前房间、候选与已注册目录。错误显示文件、对象和字段；选择错误对象后修正。定义文件保存另有hash冲突保护；不声称替Godot场景保存提供全局锁。

预览页选择制作房间启动。新进程使用原World/移动/交互/模型，但固定为新游戏状态；常驻制作预览标识，会话目录在.godot/content_tools/sessions/<id>/。定义与布局冻结到overlay，存档只在该会话saves；--portable不能改写它。重新预览会新建会话。停止只向工具拥有的会话写入停止请求；关闭插件不结束用户预览进程。

游戏操作沿用WASD/方向键四向及斜向、靠近按E、Esc关闭/暂停。示例无正式奖励与剧情推进，正式游戏仍只注册酒馆、街道、办事处。

## 保存冲突与恢复

改稿后磁盘发生变化：保存显示EXTERNAL_CONFLICT以及两份hash，保留双方。可继续保留草稿、另存未占用JSON路径，或显式重载。工具不提供强制覆盖。另存不自动注册。原JSON损坏时拒绝拿空对象覆盖。

定义撤销/重做仅改变该文档草稿，保存后再撤销仍需重新保存才影响磁盘；场景操作用Godot自己的历史。未保存草稿随编辑写入.godot/content_tools/drafts，插件启停后可点击恢复，仍检查旧hash。受保护备份在.godot/content_tools/backups。不要把这些临时目录纳入生产包。

## 文件与范围

正式定义 content/npcs.json；正式房间目录 content/rooms.json；模板 src/world/templates/；底板 src/world/rooms/ground_room_template.tscn；插件 addons/project_content_tools/。运行逻辑不依赖EditorPlugin，导出排除addons、examples、测试和草稿。B已验收；C当前真实状态以PROJECT_STATE为准，F13需等C全部验收。

## F12.6B 对话编辑

同一个“内容工具箱”新增“对白”页；窄dock用标签右侧箭头找。原生右上菜单Make Floating可以扩宽。文件选择器下方有保存/撤销/重做/预览快捷按钮，长表单底部保留完整工具栏。

1. 选barkeep或clerk及节点，改说话人、多行正文、备注。稳定节点ID锁定。Ctrl+S只在本面板保存；Ctrl+Z/Shift+Ctrl+Z只改当前对白，方向键移动文本光标。
2. 填唯一小写ID新增/复制节点；复制保留原目标和奖励来源。新增选项自动分配稳定id，排序不换身份，旧无id选项原样保留。
3. 选条件/已有属性check/已学技能，再选一个事务或goto/close。goto需要next，close必须清空next；objective选择已有目标和非战斗解法，不能任意发XP或执行脚本。跨文件next为file:node。
4. 先“查看全目录引用”。删除有实际摘要确认，可撤销；同文件填写重定向目标后一次删除。外部引用必须在所属文件修改并保存后再删。
5. 保存走结构/引用校验、字节hash、临时写读回、备份、替换。路径下显示CLEAN/DIRTY/CONFLICT。外改/外删不强制覆盖；另存必须未占用，不自动改NPC绑定。
6. “重载磁盘”保留旧草稿恢复副本；“恢复未保存草稿”只恢复内存和原hash，可能仍CONFLICT。插件关闭重开可恢复，正式文件只在明确保存时写入。
7. 选择当前节点或正式NPC入口、已保存版本或当前草稿，以及七种预设。每次预览独立进程/模型、冻结内容；继续打字不改变当前会话。Esc关对白后才能保存，仅写.godot/content_tools/sessions/<id>/saves。
8. 常驻隔离标记显示预设/入口/物品/XP/账本/最后动作；不可用选项直接显示原因。“停止本工具预览”只停止自己启动的会话，不写回正式游戏。

样例dev_frontdesk由实际面板创建，机敏阈值3；满足夹具使用原薄荷茶达到4。dev_intro_reward仅凉茶1/XP0，共同objective来源防止复制节点多领。正式老板why仅增加“柜子比老板还准时上锁”，主线/奖励不变。speaker属于对白显示文字，NPC display_name继续用于互动提示。

未知非执行元字段在只读完整节点中展示并保留；未知动作、重复键、坏JSON/类型/引用不能覆盖好文件。外部错误结构无法安全展示时明确报错。未实现跨文件批量迁移、任意脚本或全局场景锁；人类试玩/输入法候选体验另记NOT_RUN。

## F12.6C 敌人、舞台与遭遇

1. **敌人页**选“制作样例”，填写唯一英文ID并“新建”。显示名字、HP、攻击原伤害、防御、外观可编辑；HP必须正整数。纸包样例为24/4/0。外观预览显示脚点及锚点；worker、deadline_cabinet、paper_dummy可直接选。自定义视觉只接受无脚本Node2D表现树（例如Polygon2D、Sprite2D），不接受碰撞、探索行为或业务脚本。保存使用同一权威enemies.json，未保存输入只在草稿。
2. 已有周期状态使用status_id、首次行动序号、每N次行动，N至少1。面板编辑第一条周期规则，原催办柜后续单次练习规则保留；完整规则在底部只读JSON可核对。不是任意AI或效果编辑器。旧敌人reward元字段保留，但**有效奖励只属于遭遇或目标，不叠加敌人奖励**。
3. **遭遇页**新建独立ID，选敌人、舞台、条件。standalone_once填写XP及物品数量/概率；复制会分配新的encounter来源，来源字段只读。objective绑定已有目标及combat方法，不再附加普通奖；practice不发XP或掉落，仍真实消耗物品与参与的Buff次数。新目标本身由既有目标数据制作，不在此页生成任务系统。
4. 从已选舞台创建独立场景：填新舞台ID，点击创建，Godot打开新tscn。修改标题/双方脚点后点击应用，使用场景撤销；或在2D/Inspector编辑场景。根模板为src/battle/presentation/battle_arena.tscn，双方使用battle_actor_view.tscn，保留Visual、FootAnchor、ImpactAnchor、FloatingTextAnchor、StatusAnchor。只允许表现节点，不能把整个探索场景当舞台。脚点X范围100–1180、Y范围320–435、水平间距至少260。
5. 打开A创建的地面房间，在遭遇页填唯一placement_id和合法脚点，点击“放入当前房间”，Ctrl+S后由房间页加入候选并发布。节点为src/world/templates/encounter_actor.tscn；Inspector可调整Access和底座。复制入口指向相同encounter时，双方必须显式shared_encounter，才共用一次完成状态；一般独立场请复制遭遇定义取得新ID。
6. 白页选项action=encounter，选择已有encounter_id，清空next。游戏先显示可取消的挑战确认，确认后共用原BattleController。可选followup_dialogue字段为已有file:node，战后按原模态锁显示；不是第二套对白。
7. 敌人或遭遇页“启动当前草稿隔离战斗”冻结当前战斗目录与舞台/房间场景，每次独立会话。敌人页自动创建仅本会话使用的无奖励练习遭遇，无需先保存关联遭遇。预览默认在酒馆发起确认；要试玩制作房间，使用下面准备命令。运行中再改HP不会热改当前快照。保存、继续均只在session/saves；新预览从新游戏开始。

实际UI样例：examples/content_authoring/combat/{enemies,arenas,encounters}.json、dev_indoor_arena.tscn及examples/content_authoring/dev_combat_lab.tscn。房间内靠近左右挑战点按E；两战之间找中间老板免费休息，不喝奖励凉茶，完成恰18XP/凉茶2。样例不在正式地图或EXE中。

命令行复现同一隔离房间（PowerShell，Godot路径替换为本机锁定版本）：

```powershell
& $godot --headless --path . --script tests/content_tools/prepare_c.gd -- --authored
$request = (Get-Content artifacts/F12_6C/request.txt -Raw).Trim()
& $godot --path . -- --content-preview=$request
```

正常退出后再次使用同一request可从本会话菜单继续；重新prepare会创建全新会话。正式release拒绝该私有参数。测试自动化脚本preview_c.gd、restore_c.gd不是玩家启动所必需。

C的“撤销草稿/重做草稿”只操作当前定义文档；面板重挂、浮动或插件关闭不会释放仍需使用的历史。外改CONFLICT须先保留两份并显式重载；恢复不写盘。写入/替换失败会保持原文件及dirty草稿。C不提供强制覆盖、跨文件事务或通用RPG编辑器。
