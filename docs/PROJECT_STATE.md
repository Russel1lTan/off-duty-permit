# 项目状态

F10 VERIFIED。F11 READY，未启动。最后验收 2026-09-13。

| 字段 | 实际值 |
|---|---|
| 当前分支 | feature/f10-progression-skills |
| 父基线 | F09 d382112862656fe02829979ad3562b425e067376 |
| 引擎 | Godot4.6.1.stable.official.14d19694e |
| 运行时提交 | 145c42c |
| tested_code_commit | 57d45ac5c9a2faa2f9d3952bf0a466c74b02cc97 |
| 受测副本 | artifacts/F10-verified-source |
| 自动检查 | 1332/0，33阶段PASS |
| 实际图形 | 1484/0，三分辨率渲染及实际截图观察PASS |
| Windows最终包 | 成长实战保存/继续、挂牌保存/继续，四阶段PASS |
| 保存版本 | 根version4 / rpg_schema_version3 |
| 真实保存夹具 | 10份独立加载/规范化PASS |
| 本轮新增 | 等级与点数、三技能、C加点/K学习、三个非战XP来源、无奖励演练 |
| 自然XP上限 | 44，Lv3；非战斗可达32/Lv3 |
| 人工试玩/人工听音 | NOT_RUN / NOT_RUN |
| 下一分支 | feature/f11-attribute-checks，READY，未启动 |

检查点：核对F09→RED→模型/迁移→UI/场景→统一测试修复→确切提交副本重测→图形观察→原生脚本坐标修复与同包四阶段→10份真实夹具→ZIP/文档交接，全部完成。
玩法与运行见README.md；报告docs/test_reports/F10.md；汇总artifacts/F10/evidence.json。
试玩builds/F10/OffDutyPermit.exe或builds/OffDutyPermit-Windows-F10.zip。
Windows包未签名、仅验证本机；无已知必测阻塞，未获得人类体验验证。

保留用户未提交project.godot、未跟踪Codex_RPG_F08_TO_F13.md与START_RPG_EXPANSION.md；配置SHA256 F1DFDDC9007150DBA10BC99F9B79254F676F2F07F1D62027FAA5850F92151503。
F01–F09历史分支保持，不push/merge。最终交接仅文档、夹具和测试脚本坐标修复；游戏运行时与tested_code_commit一致。下轮从本分支实际最终HEAD串行派生，不仅凭本文件猜哈希。
