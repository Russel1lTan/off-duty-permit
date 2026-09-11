# 下一任务：F03 — 两条主任务路线与结尾

状态：**READY**，尚未启动。目标分支：`feature/f03-two-route-quest`。
玩家收益：从新游戏出发，可以办理许可证或挂停业牌离开小镇，看到对应结尾并重新开始。
本轮边界：完成主任务双解法，不做持久存档、标题/暂停系统、战斗、发布包或第四张地图。

## 真实基线与依赖

- 从 `feature/f02-three-room-exploration` 最终交接 HEAD 串行派生。
- 已测试实现提交：`64ad8fa794802eaa5050b719cbd38402c5691d1d`；后续仅文档提交。
- 开始前核对 git status、实际 HEAD 与 `git merge-base --is-ancestor 64ad8fa794802eaa5050b719cbd38402c5691d1d HEAD`。工作区有未知变更先保护，不 stash、不重建。
- 必要时用命令级 `git -c safe.directory='D:/Game/Godot Games/MatchstickRPG' ...`，不改全局 Git 配置。
- F02 VERIFIED，279 自动 / 294 图形检查通过；F01 已回归。图形已观察；人工试玩 NOT_RUN；发布 NOT_READY，匹配模板/字体分发待 F05。

## 读取与文件清单

读取 AGENTS、PROJECT_STATE、F02/F03 任务卡与 F02 报告；总规划 2.2/2.3、4.3/4.4、F03 与验收协议。
读取 src/core/game_state_model.gd、scene_router.gd、world/world.gd、三房间、HUD、dialogue_panel.gd、content/items.json 与三 NPC JSON、tests/run_tests.gd、scene_tests.gd、navigation_tests.gd、tools/verify.ps1。

具体增改：
- 模型：新增 gate_resolved、quest_completed、gate_method；重置纳入全部状态。新增 issue_permit()、resolve_gate(method)、complete_game() 事务。
- items.json 添加 stamped_permit 与 closed_sign，保持总计 5 件任务物品、每件上限 1。grant_item_once 增加来源白名单 noticeboard_sign→closed_sign；许可证仅由办理事务生成。
- world.gd 与 clerk/gatekeeper JSON：把 F02 暂未开放文本换成真实条件选项与事务反馈。对话仍是原生面板和动作白名单；如世界协调代码职责过多，局部拆出任务交互控制器，不建大型框架。
- street.gd：备用停业牌可取走；挂牌后在守门人附近可见、守门人离岗；出口开放状态可辨识，按模型刷新，不保留重复事实。
- office.gd：反映已发许可证的窗口状态。HUD 按模型推导下一目标，支持无表直接挂牌路线。
- 创建 src/ui/ending_screen.gd（必要时配 tscn）：按首个 gate_method 显示不同结尾，原生“再玩一次”“退出”按钮均可用；结尾锁世界输入，再玩一次通过既有路由成功准备酒馆后清空状态。
- 创建 tests/quest_tests.gd；扩展 runner/verify 支持 F03，保留 F01/F02 回归。新增内容验证覆盖物品/动作/跳转；更新受 F03 授权改变的旧“未放行”断言为真实新行为，保留原安全检查目的。

## 事务契约

1. issue_permit：持 blank_form 且尚无 stamped_permit，原子移除表/加入许可证；重复或条件不足无副作用。不强制 clerk_briefed 前置。
2. resolve_gate("permit")：必须持许可证，许可证保留；resolve_gate("closed_sign")：必须持停业牌，成功时移除牌并标记挂牌/离岗。任何首次成功设置 gate_method；之后两种重复调用均不改方法、不消费物品。
3. 停业路线不要求先取表/办事指引/许可证，不能线性卡关。
4. complete_game：仅 gate_resolved 后主动互动出口才设置 quest_completed 并显示结尾，放行本身不自动结束；重复出口不能创建多个结尾。
5. 新游戏仍更新同一个 GameStateModel，清空所有五物品、来源、柜子、指引、出口/结尾和场景入口状态；切换失败不丢当前进度。

## 内部顺序

1. 验证并记录实际基线，创建 F03 状态与功能分支。
2. 先写失败的交易/幂等/路线互斥测试，实现三项模型事务。
3. 完成取表→办证→出示→主动出口→结尾的真实输入闭环。
4. 完成无表→取牌→挂牌→主动出口→另一结尾；更新物品/场景可见状态。
5. 接入结尾重玩与退出、所有无条件提示、可用选项与 HUD。
6. 统一回归、修复并全量重测；实际渲染两结尾与关键场景，检查三档窗口。
7. 提交实现并对真实提交验收；更新状态、决策与报告，准备完整 F04 任务卡。保留 F03 试玩，不启动 F04。

## 逐项验收

- [ ] F03-01 新游戏：钥匙→表→许可证→放行→主动离开→办证结尾；真实 InputMap 集成。
- [ ] F03-02 新游戏：撬棍→表→许可证→放行→同路线结尾，不要求钥匙。
- [ ] F03-03 新游戏无表无指引：取牌→挂牌→主动离开→停业结尾；真实 InputMap 集成。
- [ ] F03-04 同时持许可证/停业牌，任一先成功后重复另一方法，首次 gate_method 不变、奖励/消耗不重复。
- [ ] F03-05 没表不可办证、没许可证不可出示放行、没牌不可挂牌；失败不产生部分副作用。
- [ ] F03-06 重复办证、挂牌、放行、出口连按，表/牌消耗正确，许可证保留，结尾只出现一次。
- [ ] F03-07 跨三地图后柜子/物品/指引/放行状态持续正确；两路线均可完成。
- [ ] F03-08 结尾锁输入；再玩一次清空状态并可改走另一条路线；退出按钮由独立测试进程验证真实退出。
- [ ] F03-09 图形可见停业牌取走/挂出、守门人离岗、出口开放和两种结尾；布局无已知裁切。
- [ ] F03-10 导入、全部内容/模型/场景回归、冒烟通过；测试注入释放、每例清理与超时机制保留。

已有命令：PowerShell 7 下 `pwsh -File ./tools/verify.ps1 -GodotPath '<已验证引擎路径>' -BranchId F02`。下一轮扩展为 F03；GPU `--script res://tests/run_tests.gd -- --capture --feature=F03` 输出 artifacts/F03/visual（需要扩展当前截图目录分支选择）。

## 下一轮启动 Prompt

```text
继续下一分支 F03。先读取 AGENTS.md、docs/PROJECT_STATE.md、docs/NEXT_BRANCH.md、docs/branches/F03.md 和最新 F02 测试报告，核对工作区与实际 HEAD 包含 tested_code_commit。若 F02 有新必测失败先修复，否则从 feature/f02-three-room-exploration 最终 HEAD 派生 feature/f03-two-route-quest。自主完成办证与停业两种主任务解法、主动出口、对应结尾、重玩与退出；停业路线必须允许无表直接完成。本轮不做存档/战斗/发布。开发中局部检查，集成后统一验收、修复重测，提交真实代码与文档，准备完整 F04 任务卡并保留 F03 试玩，不自动开始下一分支。
```
