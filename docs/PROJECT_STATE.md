# 项目状态

F09：VERIFIED。F10：READY，未启动。最后验收2026-09-13。

| 字段 | 实际值 |
|---|---|
| 当前分支 | feature/f09-equipment-character-stats |
| 父基线 | F08 25a329993b50c125e976cea69d49cf8033b65a44 |
| 引擎 | Godot4.6.1.stable.official.14d19694e |
| 运行时提交 | 01b9b6a |
| tested_code_commit | 8933cd67fa450ac1e89b04a683e86c8caeea38a1 |
| 受测副本 | artifacts/F09-verified-source |
| 自动检查 | 1158/0，29阶段PASS |
| 实际图形 | 1283/0，三分辨率渲染及截图观察PASS |
| 最终Windows EXE | 装备胜利/败退/挂牌各保存与继续，共6阶段PASS |
| 保存版本 | 根version3 / rpg_schema_version2 |
| 当前新增 | 三槽/四装备、基础属性及统一计算、C人物/I装备、比较、实际伤害/减防御、旧档迁移 |
| 人工试玩/人工听音 | NOT_RUN |
| 下一分支 | feature/f10-progression-skills，READY，未启动 |

检查点全部完成：核对F08与用户修改→RED检查→模型与事务→人物UI与场景来源→统一回归与修复→真实图形观察→确切提交副本重测导出→同包六阶段→11份真实存档/ZIP/报告交接。
旧无装备技能12改8为本轮授权规则，测试序列已明确调整，原两非战斗路线和F01–F08核心均通过。
人物装备HP提高不治疗，降低夹取；库存总量含已装备，穿脱不改数量。战斗C仅查看，关闭恢复同一回合。

试玩builds/F09/OffDutyPermit.exe或builds/OffDutyPermit-Windows-F09.zip。完整证据docs/test_reports/F09.md及artifacts/F09/evidence.json。
用户未提交修改保持：project.godot；未跟踪Codex_RPG_F08_TO_F13.md、START_RPG_EXPANSION.md。前者SHA256 F1DFDDC9007150DBA10BC99F9B79254F676F2F07F1D62027FAA5850F92151503。
F01–F08历史分支保持原HEAD，当前分支未push、未merge。下一轮先核对真实Git HEAD，再从本分支串行派生。
