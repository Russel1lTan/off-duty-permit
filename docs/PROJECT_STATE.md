# 项目状态

```yaml
project_id: off_duty_permit
project_root: D:/Game/Godot Games/MatchstickRPG
engine_version: 4.6.1.stable.official.14d19694e
engine_path: D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe
renderer: Compatibility / OpenGL 3.3 / NVIDIA GeForce RTX 5070 Ti Laptop GPU
current_feature: F06
feature_status: VERIFIED
actual_git_branch: feature/f06-minimal-turn-based-combat
branch_base_commit: 95c2796888b906f180b9191ea2d9123caf417d4c
last_verified_feature: F06
tested_code_commit: 75ffab37b8ac1ddd16a2491619b4a289a505af91
native_test_fix_commit: 51438d3
visual_status: PASS_GODOT_AND_EXPORTED_WINDOW_OBSERVED
export_status: PASS_EXPORTED_VICTORY_DEFEAT_SAVE_RESTART
human_playtest_status: NOT_RUN
release_status: RELEASE_READY
next_feature: F07
next_status: CANDIDATE_NOT_STARTED
```

完成能力：F01–F05 三场景、三 NPC、五件任务物品、两条非战斗主线、标题/暂停、单槽保存与备份继续、音效和便携 Windows 包。F06 加入办事处催办柜独立可选战斗：一玩家一敌人、HP、攻击/一次技能/一份凉茶、敌人固定反击、受击抖动与数字、音效、胜败返回与结果保存恢复。无等级、EXP、装备或其他扩展系统。

本轮检查点全部完成：
1. 读取规划、状态、决策及 F01–F05 报告并确认真实 Git 基线；创建用户指定 F06 分支。
2. 战斗数据/状态/解析/控制器/UI 分离并接入 GameState。旧 v1 存档可读，结果幂等，探索和存档操作有战斗锁。
3. 自动 803 PASS / 0 FAIL，21 个阶段 PASS；独立提交副本再验收通过。
4. Godot 实际图形 873 PASS / 0 FAIL；三分辨率和伤害/胜败画面观察完成；真实音效混音非零。
5. 导出 EXE 原生键盘胜利/失败/保存退出/重启继续四阶段 PASS，检查实际截图与相同 PCK 哈希。
6. 交付 builds/F06 和 builds/OffDutyPermit-Windows-F06.zip；ZIP CRC 与文件哈希验证通过。F05 包保留。
7. F07 候选卡已准备，未创建 F07 分支，未启动开发。

证据：docs/test_reports/F06.md、artifacts/F06/evidence.json、artifacts/F06/summary.json；完整提交副本证据在 artifacts/F06-final-source/artifacts/F06。
Git：实现 75ffab37b8ac1ddd16a2491619b4a289a505af91，原生测试修正 51438d3；后续交接只修改文档。F01–F05 历史分支未移动；无 push / merge main。
用户原 project.godot 仍未提交，SHA256 F1DFDDC9007150DBA10BC99F9B79254F676F2F07F1D62027FAA5850F92151503，完全保留。

真实限制：人工试玩和人类时长评估 NOT_RUN；只在本机 Windows/GPU 验证，未签名。未发现本轮必测项缺口；战斗中不支持存档是有意设计，结束返回后可保存。
