> 最新前置：F12.6C（经过A/B/C真实验收）。F13 PLANNED，不得从F12.5直接启动。保留原地面G01–G08，并追加docs/rpg_expansion/f12_6/F13_HANDOFF.md的CT01–CT08；下文旧READY记录由本条取代。


# F13 Codex 完整启动 Prompt

先把整个开发包放在项目根目录，保持docs子目录。复制下方整个文本块到该项目的Codex会话。只启动F13，不会自动连续开发后面的分支。

```text
现在正式执行 F13：档案室支线与数据驱动内容验证。
先核对F12.6C的真实最终HEAD，以及F12.5/A/B/C全部适用必测和安全基线；任一前置缺项先续修。读取docs/CONTENT_TOOLS_USER_GUIDE.md、docs/content_tools/IMPLEMENTATION_MAP.md和docs/rpg_expansion/f12_6/F13_HANDOFF.md，追加F13-CT01至CT08。本轮使用已验收二维地面，不恢复固定Y。读取CODEX_F12_5_GROUND_MOVEMENT.md、docs/ROOM_GROUND_AUTHORING.md、docs/test_reports/F12_5.md、docs/rpg_expansion/f12_5/F13_HANDOFF.md；落实新增F13-G01至G08。

在当前《下班许可证》Godot工程根目录工作。先读取AGENTS.md、CODEX_RPG_EXPANSION_F08_F13.md、docs/PROJECT_STATE.md、docs/DECISIONS.md、docs/NEXT_BRANCH.md、真实当前分支记录与最近测试报告；再完整读取docs/rpg_expansion/branches/F13.md、docs/rpg_expansion/CONTRACTS.md、docs/rpg_expansion/SAVE_MIGRATIONS.md、docs/rpg_expansion/CONTENT_CATALOG.md和docs/rpg_expansion/QA_RULES.md。按需读取现有CODEX_RPG_MASTER_PLAN.md，不重新初始化F01工程。

本轮只交付一个完整功能分支。若本地已有当前分支未完成，续做它；若前置F12.6C或A/B/F12.5尚有必测失败/阻塞，先修复和验收，不跳过。前置通过后从其实际最新可继承HEAD创建或恢复 `feature/f13-content-validation`，不从空main开始，不重写旧分支，不自动push或merge。

核心交付：
完成D8档案室支线、1房间1NPC、两种独立单敌遭遇、新任务物品/食品/药水/装备/技能/Buff/判定。取记录单有体魄/意志/撬棍/战斗四解且同源奖励，交回单据另结算；纸蛾可绕开。先完成必要接入并冻结核心，再证明六类内容只改数据和必要表现而不加核心特例。做实际diff/哈希审计、内容制作指南与全功能矩阵。全新游戏全有限来源XP预算102。完成后标AUTHORIZED_SCOPE_COMPLETE，不自动启动F14。

先读实际源码、存档格式和测试入口，将规格中的建议路径/接口映射到现有实现；已有等价组件复用，不复制第二套库存、人物、战斗、奖励或保存系统。这里的文件名和旧报告不是已经审核的代码事实。

我使用Astra low和Godot。分支内自主完成设计细节、实现、局部失败用例、集成、统一验收、修复、重测和出包，不询问我的常规意见，不在写完一个脚本或UI后等待确认，不以只输出计划结束。不要越权修改全局设置、切模型/引擎或覆盖我的未提交更改。外部权限/工具阻塞无法解除时，保留检查点并如实记录受阻项，不伪造完成。

必须落实当轮卡里的每一个测试ID及历史回归。分别执行并记录：内容/静态、引擎导入、逻辑、真实场景与输入、960×540/1280×720/1920×1080真实画面、旧档迁移、跨进程保存恢复、Windows导出和最终EXE真实流程。截图存在不等于可见控件正确；没有人类试玩就保持human_playtest=NOT_RUN。不得复制前轮测试数量、删除断言或把未执行项记PASS。

实现中持续更新docs/branches/F13.md和docs/PROJECT_STATE.md检查点。最终更新docs/DECISIONS.md、docs/test_reports/F13.md、IMPLEMENTATION_MAP、README及docs/NEXT_BRANCH.md。测试报告注明真实tested_code_commit、工作树/配置差异、日志截图、导出包路径和哈希。

全部必测通过后才标VERIFIED；否则保留IMPLEMENTED_UNVERIFIED/BLOCKED并让NEXT指回当前修复。将NEXT_BRANCH标为AUTHORIZED_SCOPE_COMPLETE，记录未授权后续候选但不设READY、不启动F14。

现在直接开始实际开发。结束只统一汇报：交付玩法与入口、实际运行/包路径、按类别的测试证据、未运行/已知问题、真实Git状态和下一分支状态。
```

完整规格：[../branches/F13.md](../branches/F13.md)。此Prompt是执行入口，不能代替读取完整卡与共享契约。

## F12.5 地面接入与新增验收

唯一直接前置为F12.6C已验证最终HEAD（启动时用git核对）；继承feature/f12-6c-encounter-authoring，不从旧F12/F12.5/main派生。读取ROOM_GROUND_AUTHORING、F12_5实际测试报告与F13_HANDOFF。
新增archive沿用ground_room_template：背景/地面、实体底座、共同Y排序、外置Access、成对Marker。管理员、手册、补给、抽屉、两遭遇与门全部真实步行可达。体魄/意志/撬棍/战斗四解和可绕纸蛾保持。
阶段A审计后追加冻结：src/player/player.gd、src/interaction/interaction_controller.gd、src/world/rooms/room_base.gd以及共同深度接入。房间节点/几何/锚点/图形/注册允许配置；机制缺口先记修复、回归后重新冻结。
保存根6/schema5还包括真实F12.5夹具，原F12与更早兼容不删；archive按原F13规划根7/schema6，不凭F12.5编号机械加版本。换房/返回不扣Buff。

| ID | 操作 | 通过条件 |
|---|---|---|
| F13-G01 | office→archive→office，按WASD/方向键走动 | 门与出生点正确，不锁回旧横线 |
| F13-G02 | 绕档案桌前后走并截图 | 底座碰撞正确，前后遮挡交换 |
| F13-G03 | 从入口实际走到全部新任务/补给/技能点 | 接近点可达，无柜中点、隔墙取物或瞬移 |
| F13-G04 | 四种取单方式分别完成，纸蛾绕行 | 均有合法空间路线，未增加强制战斗门槛 |
| F13-G05 | 不同地面站位战斗后返回与继续探索 | 返回合法，回合/奖励/Buff不重复结算 |
| F13-G06 | F12.5旧档继续、archive中途保存重启 | RPG状态和剩余Buff不变，站位符合已说明契约 |
| F13-G07 | 冻结后新增archive及其数据/素材 | 通用移动、交互、深度和安全出生核心零特例diff |
| F13-G08 | 三分辨率及最终Windows包的档案室路线 | 真实地图、门、提示、遮挡和回归都可运行 |

## F12.5 最终继承证据

49阶段2286/0、GPU2550/0、最终包九个原生阶段PASS。tests/fixtures/f12_5/有26份真实末版档案及PROVENANCE，迁移须覆盖三房间入口、两主线、胜败、Buff剩1，不能只使用旧F12夹具。详见docs/test_reports/F12_5.md；最终继承HEAD取本分支实际Git及artifacts/F12_5/evidence.json的handoff_commit。新增房间使用ground_room_template及ROOM_GROUND_AUTHORING，保留本卡原24项和G01–G08验收。本轮未开始F13。

门口制作补充：Exit Access必须与可见门洞前方的合法脚点对齐，不能用更靠下的Entrances出生点代替；新增/调整门需逐门观察玩家站在锚点处的画面并验证E交互与往返。当前用户校准位置及步骤见docs/ROOM_GROUND_AUTHORING.md的Exit Access校准节；不得恢复旧104/94/170像素偏移。

## F12.6 工具衔接（当前有效）
仅C完成后可启动。新NPC/房间使用A模板；对白用B；敌人/舞台/遭遇用C。旧技术备注中要求F13补核心入口的部分先以C实际交付审计，不能绕过未验收工具。保留原24项、G01–G08以及CT01–CT08，102XP预算和档案室四解法不变。本轮未开发档案室。
