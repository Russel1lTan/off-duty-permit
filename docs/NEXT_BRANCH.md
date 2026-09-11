# 下一任务：F02 — 三场景探索与办事指引

状态：**READY**。目标分支：`feature/f02-three-room-exploration`。本轮未启动。

玩家收益：从酒馆走到街道、进入办事处，找到全部三个 NPC，取得办事指引后自由返回；酒馆道具与柜子状态保持。
不做：最终办证/挂牌放行、结局、持久存档、战斗或发布包；它们不属于 F02。

## 真实基线与依赖

- 基线分支：`feature/f01-tavern-slice` 的最终交接 HEAD；不得从空 main 起步。
- 已测试源码提交：`1c4856c806d10afcffdae1f7576447d778896e9e`。其后仅文档提交。
- 开始前 `git status --short --branch`、`git rev-parse HEAD`，确认工作区安全，再运行 `git merge-base --is-ancestor 1c4856c806d10afcffdae1f7576447d778896e9e HEAD`（预期 0）。从实际 HEAD 创建 F02，记录新的起点哈希。
- 如 Git 出现 ownership 提示，只对已核实目录使用 `git -c safe.directory='D:/Game/Godot Games/MatchstickRPG' ...`；不改全局配置。
- F01 已工程 VERIFIED：98 自动检查、106 图形检查通过；图形 Viewport 已观察，人工试玩 NOT_RUN。发布 NOT_READY；字体分发与导出模板仍待 F05。

## 先读取

AGENTS.md、docs/PROJECT_STATE.md、docs/branches/F01.md、docs/branches/F02.md、docs/test_reports/F01.md；总规划 2、3、4.6、F02 与测试协议；当前 world.gd、tavern.gd/tscn、GameStateModel、interaction_controller、dialogue_panel 与 scene_tests。

## 具体文件与公共契约

- 创建 `src/core/scene_router.gd`，第二个且最后一个 Autoload：场景白名单 tavern/street/office，入口查询、防重入、失败恢复。
- 创建 `src/world/rooms/street.tscn`、`street.gd`、`office.tscn`、`office.gd`；房间入口使用 Marker2D，稳定 ID，建议 default/from_tavern/from_office/from_street 按房间需要设置。
- 修改 `src/world/world.gd`/`world.tscn`，以房间容器管理当前房间与单一玩家，统一模态与切换输入锁。房间图形/互动状态继续来自模型。
- 修改 `src/world/rooms/tavern.tscn`/`tavern.gd`：门转街道，保留全部 F01 玩法与信号清理。
- 修改 `src/core/game_state_model.gd`：添加 scene_id、spawn_id、clerk_briefed；reset 初始化。新增幂等 `brief_clerk() -> bool`；任务提示由已有状态推导。
- 路由接口建议 `request_transition(scene_id: String, spawn_id: String) -> bool`，返回是否接受请求；通过 transition_finished(success: bool) 报告完成。先验证/实例化目标和入口，成功后再替换当前房间与更新模型位置；失败恢复原房间和输入，并显示可读错误。
- 创建 `content/dialogues/clerk.json`、`gatekeeper.json`；修改 HUD 与动作白名单以支持办事指引。仅新增规划中的办事员、守门人，不加第四 NPC。
- 创建 `tests/navigation_tests.gd`，扩展 `tests/run_tests.gd`、`tools/verify.ps1` 支持 F02，同时完整执行 F01 回归。若既有场景测试需寻找房间容器，仅改节点寻址，不删除行为断言。

## 内部执行顺序（不设确认节点）

1. 核对基线、现有变更与 F01 验收；建立 F02 状态检查点和实际功能分支。
2. 为场景白名单、失败事务、重复切换写局部失败测试；实现路由与入口安置。
3. 完成酒馆→街道→办事处→街道→酒馆，检查位置、输入锁与唯一房间。
4. 添加守门人、办事员、告示牌和小镇出口，提供办证/停业线索与暂未放行说明。
5. 接通 clerk_briefed 幂等状态和完成提示；保留全部酒馆奖励与开柜方式。
6. 集成统一测试、修复、全量重测；有图形条件时捕获实际三房间画面。
7. 提交实现、记录 tested_code_commit；对提交验证，再更新状态、决策、F02 报告与 F03 完整任务卡。保留 F02 试玩，不自动执行 F03。

## 逐项验收

- [ ] F02-01 真实 InputMap 驱动酒馆→街道→办事处→街道→酒馆完整往返。
- [ ] F02-02 每次生成在对应入口，脚底/边界合理；不会出生即自动回传。
- [ ] F02-03 开柜前、开柜未取表、已取表往返均保持物品与柜子事实，不重新发奖。
- [ ] F02-04 连续 E / 重入请求最多生成一个目标房间与一名玩家，旧房间释放。
- [ ] F02-05 模态打开时不能切换；成功/失败后输入均能恢复。
- [ ] F02-06 未知场景/不可加载目标不会删除当前房间或部分更改状态；错误有反馈。
- [ ] F02-07 无效入口按规划回退安全 default 并记录；若无安全入口则完整回滚。
- [ ] F02-08 三 NPC 都有实际内容；办事指引只记录一次，获得后显示明确完成反馈。
- [ ] F02-09 告示牌与主出口可读且安全，不提前触发终局、存档或不存在页面。
- [ ] F02-10 F01 全部必测回归 + 引擎导入/冒烟通过；无测试时或日志错误时不得绿色通过。

现有入口：PowerShell 7 下 `pwsh -File ./tools/verify.ps1 -GodotPath '<实际引擎路径>' -BranchId F01`。F02 完成后同一工具支持 F02，仍保留 F01 测试。每例释放输入/节点，路由等待必须有超时，不能仅调用模型代替真实场景路线。

## 下一轮启动 Prompt

```text
继续下一分支 F02。先读取 AGENTS.md、docs/PROJECT_STATE.md、docs/NEXT_BRANCH.md、docs/branches/F02.md 与最新 F01 测试报告，核对实际 Git HEAD、工作区和 tested_code_commit 的祖先关系。若 F01 有新的必测失败，先修复，不能跳过；否则从 feature/f01-tavern-slice 最终 HEAD 派生 feature/f02-three-room-exploration。自主完成三场景往返、三个 NPC 和办事指引的可玩闭环，本轮不做 F03 放行与结局。开发中局部检查，集成后统一验收、修复重测，提交真实代码与文档，准备完整 F03 任务卡并保留 F02 试玩，不自动开始下一分支。
```
