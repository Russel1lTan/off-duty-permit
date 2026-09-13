F12 检查点 T4：完整逻辑/场景 integrated-final-local.log 1700/0。full-first-console 实际40阶段PASS、tests阶段FAIL（敌人基线覆盖），已修复并局部全量重测；不得称该次41全过。graphical-first 1858/2同根因；局部图形重测168/0。接下来确切提交副本统一重测、GPU及最终EXE。

F12 检查点 T1–T3：四状态/三道具/真实小架/敌人状态/人物与战斗状态栏/根6迁移已集成。integrated-second.log：1658/0；尚待全阶段、跨进程、三尺寸观察、最终包。初轮测试字段错误、旧内容数量/未来版本边界和演练策略已修复重测。

F12 IN_PROGRESS：2026-09-13 从 F11 0a39923f3d58458d386f261bd9f1cf73a19681f1 创建 feature/f12-buffs-effects。已核对三项用户修改，配置 SHA 未变。当前检查点：规格/代码映射完成，正在状态时钟与事务实现；所有 F12 验收尚未执行。

# 项目状态

F11 VERIFIED。F12 READY，未启动。验收日期2026-09-13。

| 字段 | 实际值 |
|---|---|
| 当前分支 | feature/f11-attribute-checks |
| 父基线 | F10 9cbdf96f02b29e3ca8fcb62500de4c7ec8bd6472 |
| 引擎 | Godot4.6.1.stable.official.14d19694e |
| 实现提交 | e7bf60c |
| tested_code_commit | 947bbfdca7218944a4891735edd7be10f7401349 |
| 受测副本 | artifacts/F11-verified-source |
| 完整自动 | 37阶段PASS，1507断言/0失败 |
| 实际图形 | 1687/0，三分辨率及实际截图观察PASS |
| 最终Windows EXE | 目标新游戏保存/继续、挂牌保存/继续，四阶段PASS |
| 真实末版夹具 | 13份，独立加载与规范化全部通过 |
| 保存版本 | 根5 / rpg_schema_version4 |
| 新增 | 三属性确定性判定、三个可选目标、替代解法、原子奖励、完成记录和迁移 |
| 自然XP上限 | 48 / Lv3 |
| 人类试玩/实际听音 | NOT_RUN / NOT_RUN |
| 下一分支 | feature/f12-buffs-effects，READY，未启动 |

完成检查点：基线→RED→纯判定/事务/迁移→真实热点/对话→统一回归修复→37阶段→确切提交副本重测→GPU观察→补齐原模板重导出→同包四原生阶段→13份夹具→ZIP与交接。
失败与恢复证据详见docs/test_reports/F11.md，汇总artifacts/F11/evidence.json。首轮缺模板导致导出失败未计通过，原生最终流程全部实际执行。
试玩builds/F11/OffDutyPermit.exe或builds/OffDutyPermit-Windows-F11.zip；玩法README.md。包未签名、仅验证本机；无已知必测阻塞。

用户project.godot、未跟踪Codex_RPG_F08_TO_F13.md和START_RPG_EXPANSION.md保持。配置SHA256 F1DFDDC9007150DBA10BC99F9B79254F676F2F07F1D62027FAA5850F92151503。
F01–F10历史分支保持，不push/merge。最终交接提交仅文档与夹具，运行时代码与tested_code_commit相同；下一轮核对本分支真实最终HEAD再串行派生。
