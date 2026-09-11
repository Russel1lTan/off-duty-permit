# 项目状态

```yaml
project_id: off_duty_permit
plan_version: "1.0"
project_root: D:/Game/Godot Games/MatchstickRPG
engine_version: 4.6.1.stable.official.14d19694e
engine_path: D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe
os: Windows
renderer: Compatibility / OpenGL 3.3 / NVIDIA GeForce RTX 5070 Ti Laptop GPU
current_feature: F02
feature_status: VERIFIED
actual_git_branch: feature/f02-three-room-exploration
branch_base_commit: c342ed46b3c5a0976838cc9be995f6f8c18d9b07
last_verified_feature: F02
tested_code_commit: 64ad8fa794802eaa5050b719cbd38402c5691d1d
visual_status: PASS_VIEWPORT_OBSERVED
human_playtest_status: NOT_RUN
export_status: NOT_APPLICABLE
export_templates: matching 4.6.1.stable not found during F01; not rechecked in F02
release_status: NOT_READY
next_feature: F03
next_status: READY
```

当前功能：酒馆/街道/办事处自由往返；老板、守门人和办事员对话；告示牌/办事须知；不要求先拿表的办事指引目标与持久到换场景的反馈；F01 两种开柜方式与独立取表；任意房间重玩。

路由：第二个 Autoload SceneRouter；预验证目标与安全 Marker 再替换房间。拒绝重复切换，未知目标或加载/入口失败保留旧房间与状态。缺失指定入口仅回退经过验证的 default。模态与切换统一锁定输入。

F02 基线：开始时 F01 工作区干净，重新验证 98 项 F01 检查及导入/冒烟通过；从真实 c342ed4 HEAD 创建本分支，无覆盖用户改动。F01 分支保持 c342ed4，未推送或合并 main。

实施检查点：
1. 读取交接、规划条款、实际源码、引擎版本与 Git 祖先关系；建立 F02 分支。
2. 缺失办事指引与路由契约的失败检查为 2 FAIL，证据 artifacts/F02-red.log。
3. 实现模型、三房间/入口、事务式路由、旅行对话与新 NPC；局部导入/启动通过。
4. 首轮完整集成 279 PASS，图形 294 PASS；覆盖三种柜子状态往返、模态、防重入、故障恢复、重玩与指引。
5. 实际观察新增地图和三档指引面板；修订继承的过期道具说明，并将图形证据按分支隔离。
6. 提交 64ad8fa 后重新完整验收：导入/测试/冒烟退出码均为 0；自动 279/279、GPU 294/294；复查最终目录截图。
7. 更新文档、准备 F03 完整任务卡；本轮结束，不自动启动 F03。

最新报告：docs/test_reports/F02.md；日志与截图：artifacts/F02/。F01 历史记录保留；早期图形回归使用过旧截图文件名，现已改为分支目录，并从不可变 F01 基线重新生成其根目录截图（artifacts/F01-baseline-recapture.log，106 PASS）。

环境注意：默认沙箱辅助进程仍有 setup refresh 错误，本地操作通过实际执行审批完成。Git 所有者不同，必要时使用命令级 `-c safe.directory='D:/Game/Godot Games/MatchstickRPG'`；无全局配置更改。

遗留：无已知 F02 必测缺项。人工试玩未执行；最终盖章/挂牌/结局在 F03，存档 F04，发布 F05。字体仅验证本机回退。F04–F05 PLANNED；F06 OPTIONAL_NOT_AUTHORIZED。

恢复第一步：读 AGENTS、此文件、NEXT_BRANCH、F02/F03 任务卡和 F02 报告；核对实际工作区及 HEAD 包含 tested_code_commit，若有新失败先修复。收到下一轮指令后才开始 F03。
