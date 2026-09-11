# 项目状态

```yaml
project_id: off_duty_permit
plan_version: "1.0"
project_root: D:/Game/Godot Games/MatchstickRPG
engine_version: 4.6.1.stable.official.14d19694e
engine_path: D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe
os: Windows
renderer: Compatibility / OpenGL 3.3 / NVIDIA GeForce RTX 5070 Ti Laptop GPU
current_feature: F03
feature_status: VERIFIED
actual_git_branch: feature/f03-two-route-quest
branch_base_commit: 1e69fb59506510d5f7375f829651229275c7e444
last_verified_feature: F03
tested_code_commit: aaa938a1815086bc8c401ace4c7d4837c793e8f4
visual_status: PASS_VIEWPORT_OBSERVED
human_playtest_status: NOT_RUN
export_status: NOT_APPLICABLE
export_templates: matching 4.6.1.stable not found during F01; not rechecked in F03
release_status: NOT_READY
next_feature: F04
next_status: READY
```

已实现：F01 钥匙/撬棍开柜、独立取表；F02 三房间、三 NPC 与事务式换场景；F03 申请表换许可证、出示放行，或不拿表直接取停业牌挂牌放行。玩家主动走到出口离开，看到对应结尾，可重玩或退出。两种方法首个成功结果不变，物品发放与消费幂等。结尾和模态锁世界输入；失败重玩保留进度并恢复结尾按钮焦点。

F03 检查点：
1. 读取项目状态与真实源码，从 F02 最终 HEAD 派生本分支；F02 基线复测通过。
2. 先记录 3 项缺失模型事务失败，完成模型、条件对话、任务控制器、场景反馈与结尾。
3. 集成发现独立退出测试协程未结束导致资源泄漏；修正测试调度，真实退出码 0。
4. 增加重玩加载失败回归，发现错误面板无法返回可操作结尾；修复关闭逻辑与焦点后全量重测。
5. 图形观察发现挂牌、出口及道路虚线与提示文字干扰，调整位置与提示底色后再次截图核验。
6. 最终实现 aaa938a：468 自动检查、496 GPU 检查、独立退出 35 检查通过。独立 git archive 副本导入/测试/冒烟/退出全部通过。
7. 更新报告和 F04 完整卡，保留 F03 试玩；不启动 F04。

Git 基线保护：开始时已有 project.godot 编辑器规范化修改，备份 artifacts/F03-user-project.godot，整个 F03 原样保留且未暂存。
SHA256：F1DFDDC9007150DBA10BC99F9B79254F676F2F07F1D62027FAA5850F92151503。
其余本轮实现及交接文档均提交。纯代码提交副本也验收通过，因此下一轮有可继承真实基线；工作区不能表述为全干净。F01/F02 分支保留，无推送、无合并 main。

最新报告 docs/test_reports/F03.md；证据 artifacts/F03/，清单 evidence.json。失败过程日志保留在 artifacts/F03-*.log。
无已知 F03 必测缺项。人工试玩未执行；存档/标题/暂停在 F04，分发字体、音效和导出在 F05；F06 未授权。
默认沙箱辅助进程有 setup refresh 错误，本地命令通过宿主审批执行；Git 仅使用命令级 safe.directory，没有全局配置修改。

恢复：读取 AGENTS、此文件、NEXT_BRANCH、F03/F04 卡及 F03 报告；核对 HEAD 包含 tested_code_commit，核对已知用户配置修改及其他新变更。收到下一轮指令后从 F03 最终实际 HEAD 创建 F04；若已有 F04 未完成则继续它。
