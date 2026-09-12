# 项目状态

```yaml
project_id: off_duty_permit
project_root: D:/Game/Godot Games/MatchstickRPG
engine_version: 4.6.1.stable.official.14d19694e
engine_path: D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe
renderer: Compatibility / OpenGL 3.3 / NVIDIA GeForce RTX 5070 Ti Laptop GPU
current_feature: F07
feature_status: VERIFIED
actual_git_branch: feature/f07-combat-usability
branch_base_commit: 2a902d16828647dee3bca298023a8013daae5f64
last_verified_feature: F07
tested_code_commit: 2299ae10608b34b213c36cdbf689080fbddec230
visual_status: PASS_GODOT_AND_EXPORTED_WINDOW_OBSERVED
export_status: PASS_EXPORTED_VICTORY_DEFEAT_SAVE_RESTART
human_playtest_status: NOT_RUN
release_status: RELEASE_READY
next_feature: F08
next_status: CANDIDATE_NOT_STARTED
```

现有能力：三个探索房间、三名 NPC、五件任务物品、钥匙/撬棍取表、办证/挂牌非战斗结尾、标题/暂停/手动保存与备份继续、音效开关；F06 可选催办柜战斗、胜败返回与结果保存。
F07：全屏原创办事处战斗场景、上班族与催办柜线稿、脚下 HP 条、拳头/文书/茶杯图标栏、三行动动画与受击反馈、鼠标/键盘详情及不可用原因。战斗数值和 v1 存档规则未改，战斗仍非主线必经。

本轮检查点全部完成：
1. 读取状态/规则/候选与 F06 报告，按用户参考图扩展 F07 表现范围，真实串行创建分支。
2. 实现 BattleStage 与图标按钮；局部导入和场景测试通过。
3. 修复悬停说明被焦点覆盖、说明截断和可见行绑定遗漏；新回归先失败再通过。
4. 自动 843/0，21 阶段通过；实际 Godot 图形 922/0，三分辨率与可见说明截图观察通过。
5. 精确提交副本再验收通过并导出；实际 Windows EXE 胜利/失败、保存退出、重启继续四阶段通过。用户中断后的原生流程重新执行，未推断未完成结果。
6. builds/F07、builds/OffDutyPermit-Windows-F07.zip 和清单生成；ZIP 9 文件 CRC 通过；测试 EXE/PCK 与交付哈希一致，正式目录不带测试存档。F06 ZIP 哈希与原交付一致。
7. 报告/决策/实施卡/README/F08 候选卡更新；没有启动 F08。

证据：docs/test_reports/F07.md、artifacts/F07/evidence.json、summary.json、graphical.log、native-*.json；提交副本证据 artifacts/F07-final-source/artifacts/F07。
Git：初版 5d677ae，最终受测实现 2299ae10608b34b213c36cdbf689080fbddec230，之后仅交接文档；F01–F06 历史分支保留，无 push/merge main。
用户 project.godot 修改仍未提交，SHA256 F1DFDDC9007150DBA10BC99F9B79254F676F2F07F1D62027FAA5850F92151503，完全保留。
真实限制：人工试玩/人类时长评估 NOT_RUN，仅本机 Windows/GPU 验证，包未签名。未发现当前必测阻塞。
