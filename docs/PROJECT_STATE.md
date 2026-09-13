# F12.5 IN_PROGRESS

分支 feature/f12-5-ground-depth-movement；继承 F12 28e6a529da4e8ace7d30bcb5af30c32298ae9c16。
F13 PLANNED，等待 F12.5 全部适用必测与安全基线，本轮不启动。
T0：完整规格/真实代码盘点完成，用户基线见 artifacts/F12_5/baseline.json。Godot 4.6.1 锁定。F12 独立副本重验进行中。
T1–T5已集成。原回归1841/0；专项图形439/0已执行并观察部分画面，仍有后续画面/统一49阶段/最终EXE/交接待完成。未VERIFIED。

# 项目状态

以下为 F12 历史基线（F13 READY 已被本轮插队取代）：F12 VERIFIED。验收日期2026-09-14。

| 字段 | 实际值 |
|---|---|
| 当前分支 | feature/f12-buffs-effects |
| 父基线 | F11 0a39923f3d58458d386f261bd9f1cf73a19681f1 |
| tested_code_commit | 22b4f549b3dd0ef88a4123ca28c2b0cf6528c067 |
| 引擎 | Godot4.6.1.stable.official.14d19694e / Compatibility |
| 确切提交副本 | artifacts/F12-verified-source |
| 完整自动 | 41阶段PASS，1700断言/0失败 |
| 实际GPU | 1906/0，三分辨率及画面观察PASS |
| 最终Windows EXE | 状态闭环保存后Kill/继续；挂牌保存/继续，共四阶段PASS |
| 保存格式 | 根6 / rpg_schema_version5，仅持久encounters实例 |
| 真实末版夹具 | 20份加载/二次规范化PASS，含茶剩1 |
| 试玩 | builds/F12/OffDutyPermit.exe；builds/OffDutyPermit-Windows-F12.zip |
| 内容 | 四状态、三道具、急救小架、回合/遭遇时钟、图形状态与F11判定联动 |
| 自然XP上限 | 48 / Lv3，未加成长来源 |
| 人类试玩 / 实际听音 | NOT_RUN / NOT_RUN |
| 下一分支 | feature/f13-content-validation，READY，未启动 |

检查点全部完成：基线→失败检查→状态/事务/保存→场景与图形→局部回归修复→确切提交41阶段→GPU→导出→原生脚本两次定位修复→同包四阶段→20份夹具→ZIP交接。
首轮40/41和图形1858/2失败已保留；最终结果以上表为准。原生statuses-write是保存后受控Kill，exit=-1符合故障恢复用例，另外三阶段正常退出0。细节docs/test_reports/F12.md；证据artifacts/F12/evidence.json。

用户三项原修改保持：project.godot、Codex_RPG_F08_TO_F13.md、START_RPG_EXPANSION.md。配置SHA F1DFDDC9007150DBA10BC99F9B79254F676F2F07F1D62027FAA5850F92151503。F01–F11历史分支保持，不push/merge。
最终交接只含文档/夹具和原生测试坐标修复；游戏运行时与受测提交相同。无已知必测阻塞；包未签名、仅验证本机。
