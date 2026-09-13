# 项目状态

F08：VERIFIED。F09：READY，未启动。最后验收日期2026-09-13。

| 字段 | 实际值 |
|---|---|
| 项目 | 下班许可证 / MatchstickRPG |
| 引擎 | Godot4.6.1.stable.official.14d19694e |
| 图形 | Compatibility/OpenGL3.3，RTX5070TiLaptop |
| 当前分支 | feature/f08-items-inventory-loot |
| F08父基线 | b95831a870edde4963a3b49ff569f96479bcb960（F07） |
| tested_code_commit | b9e613713e3d205982b52dfe0405307e9800196b |
| 受测副本 | artifacts/F08-verified-source |
| 自动验收 | 1016/0，25阶段PASS |
| 实际图形 | 1125/0，三分辨率PASS |
| 实际最终EXE | 胜败写/读、挂牌写/读6阶段PASS |
| 存档 | 根version2 / rpg_schema_version1 |
| 人工试玩 | NOT_RUN |
| 下一分支 | feature/f09-equipment-character-stats，READY，未启动 |

F01–F07可玩流程保留，F08加入数量背包、食品药水、老板补给/休息、持久HP/XP、固定与概率奖励、原子账本、真实F07存档迁移。
战斗仍可选，原办证/挂牌路线不依赖战斗。本轮没有装备、等级或后续分支运行时。

检查点：规则与实际基线→实现/局部检查→统一测试→图形观察修复→精确提交副本重测导出→同包六阶段→ZIP/夹具/报告，均完成。
试玩 builds/F08/OffDutyPermit.exe 或 builds/OffDutyPermit-Windows-F08.zip，完整证据 docs/test_reports/F08.md、artifacts/F08/evidence.json。
真实F08夹具 tests/fixtures/f08，下一轮使用；F07夹具和历史分支保持。

工作树仅保留用户原修改：project.godot（SHA256 F1DFDDC9007150DBA10BC99F9B79254F676F2F07F1D62027FAA5850F92151503），以及未跟踪原合订版/START；本轮文档与夹具已纳入交接提交。
没有push/merge main，没有启动F09。无已知必测阻塞；包未签名，仅本机验证，人工体验/时长/听音不伪称通过。
