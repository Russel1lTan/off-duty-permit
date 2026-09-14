# 内容工具箱：F12.6A 操作指南

状态：F12.6A VERIFIED。全部必测及真实编辑器/EXE验收见test_reports/F12_6A.md。

## 打开工具

用锁定的 Godot 4.6.1 打开根目录 project.godot。右侧出现“内容工具箱”；项目设置 → Plugins 可开关 Project Content Tools。只有 NPC、房间、模板、校验／预览四页。面板可滚动；Godot dock 右上角菜单 → Make Floating 可浮动后拉宽。系统150%显示缩放下，请求1280×720的编辑器实际最小窗口为1536×900；1920×1080与660×900浮动面板已实际验证。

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

正式定义 content/npcs.json；正式房间目录 content/rooms.json；模板 src/world/templates/；底板 src/world/rooms/ground_room_template.tscn；插件 addons/project_content_tools/。运行逻辑不依赖EditorPlugin，导出排除addons、examples、测试和草稿。F12.6B/C未在本轮实现，F13等C完成。
