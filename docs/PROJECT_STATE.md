# 项目状态

```yaml
project_id: off_duty_permit
plan_version: "1.0"
project_root: D:/Game/Godot Games/MatchstickRPG
engine_version: 4.6.1.stable.official.14d19694e
engine_path: D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe
os: Windows
renderer: Compatibility / OpenGL 3.3 / NVIDIA GeForce RTX 5070 Ti Laptop GPU
current_feature: F01
feature_status: VERIFIED
actual_git_branch: feature/f01-tavern-slice
last_verified_feature: F01
tested_code_commit: 1c4856c806d10afcffdae1f7576447d778896e9e
visual_status: PASS_VIEWPORT_OBSERVED
human_playtest_status: NOT_RUN
export_status: NOT_APPLICABLE
export_templates: matching 4.6.1.stable not found in default APPDATA/Godot/export_templates
release_status: NOT_READY
next_feature: F02
next_status: READY
```

已完成：单间酒馆、玩家站立/走路、边界、唯一近距 E 提示、老板对话、工具领取、两种开柜方法、独立取表、幂等奖励、背包用途、模态阻断、完成反馈、未开放出口说明、房间重玩。

基线：开始时目录为空，未处于上层 Git 仓库，无用户已有改动。将用户指定 Downloads 的三份入口文档复制到根目录，没有覆盖文件。已完成本地实现提交与修复提交；最终交接提交只包含文档。无远程推送或 main 合并。

检查点：
1. 读取规则、规划与实际 Godot --version/--help；初始化功能分支。
2. 先运行模型测试：7 PASS / 12 FAIL，保留 red 日志；实现事务后断言通过。
3. 工程导入修复 Panel 原生类名冲突；导入后全局类型注册正常。
4. 集成首次 85 PASS / 3 FAIL，根因为 headless 64×64 窗口鼠标坐标未变换；修正测试输入坐标后全部通过。
5. 补齐同时持有两工具、开柜后离开再取表、最近目标覆盖；统一测试 98 PASS。
6. GPU 截图发现黑柜内使人物不清楚；修为浅灰，提交 1c4856c 并全量重测，98/98 与图形 106/106 通过。
7. 实际观察三档背包截图、房间与开柜状态；无已知必测缺项。F02 任务卡已准备，尚未启动。

证据：`docs/test_reports/F01.md`；`artifacts/F01/summary.json`、`artifacts/F01/tests.log`、`artifacts/F01-visual.log` 及 PNG。后续 F03–F05 为 PLANNED；F06 为 OPTIONAL_NOT_AUTHORIZED。

环境注意：普通沙箱进程/文件辅助程序本轮出现 setup refresh 错误，已通过执行审批完成本地操作；未绕过拒绝。沙箱初始化的 .git 所有者与本地账户不同，Git 使用仅本次命令有效的 `-c safe.directory='D:/Game/Godot Games/MatchstickRPG'`，没有改全局配置。后续会话必要时沿用此精确目录参数。

遗留：没有已知 F01 必测缺项；人工试玩、完整故事、存档与导出属待做/未来范围。字体只验证本机回退，不保证其他电脑字形；F05 需分发字体与真实包验收。

恢复第一步：读取本文件、NEXT_BRANCH、F01/F02 任务卡和最新报告，核对实际工作区与分支 HEAD 包含 tested_code_commit。若出现新改动先保护改动；只有用户启动下一轮时才创建 F02。
