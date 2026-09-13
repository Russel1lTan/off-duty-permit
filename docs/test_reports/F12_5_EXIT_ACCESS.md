# F12.5 Exit Access 小更新 — VERIFIED

2026-09-14，仅接纳用户已修正的三处Exit Access，不启动F13。父HEAD cc2d7a9b75af096a0c78ac0608d7b05ac06e6fca，运行时差异仅artifacts/F12_5/exit-access-only.patch；独立源artifacts/F12_5-exit-source。工作树所有用户场景/配置原字节保留，hash见exit-access-user-baseline.json。

| 门 | 本地旧→新 | 世界新坐标 |
|---|---|---|
| tavern/Exit | (0,104)→(2,47) | (1202,475) |
| street/town_exit | (-60,170)→(0,47) | (1180,475) |
| office/to_street | (0,94)→(2,40) | (82,468) |

street/to_tavern(140,480)、to_office(910,480)核对未变。地面、出生点、数值、任务、战斗、保存格式无改动。用户编辑器重存的UID/默认值/排版差异及world/template/project.godot未纳入补丁。

| 实际检查 | 结果 | 证据 |
|---|---|---|
| 用户当前场景全逻辑/场景回归 | 2286/0 | artifacts/F12_5/exit-access-regression.log |
| 独立补丁源导入 | exit0 | artifacts/F12_5/exit-access-import.log |
| 独立补丁源全逻辑/场景回归 | 2286/0（含原两主线） | artifacts/F12_5/exit-access-snapshot-regression.log |
| 实际GPU五门逐点行走/交互、三房间往返 | 54/0 | artifacts/F12_5/exit-access-graphical.log |
| 可见位置观察 | 三个修改门口截图已逐张查看，脚点对应门前 | artifacts/F12_5-exit-source/artifacts/exit-access-visual/{tavern-exit,street-town_exit,office-to_street}.png |
| Windows导出 | exit0 | artifacts/F12_5/exit-access-export.log |
| 最终包原生运行 | PASS exit0；酒馆→街道→办公室→街道、出口未放行、失焦/遮挡/保存退出 | artifacts/F12_5_ExitAccess/native-ground-review.json及同目录截图；原生office-arrived/street-returned/exit-blocked已查看 |
| ZIP | CRC PASS | builds/OffDutyPermit-Windows-F12_5-ExitAccess.zip |

本次是坐标补丁的针对性重验，未重跑前轮全部49阶段跨进程/GPU2550/九原生流程，不把旧结果当本次执行；旧全量记录仍见F12_5.md。原生主流程脚本只同步航点，本次运行的是补充ground-review脚本。人类试玩仅有用户反馈；助手人工听音NOT_RUN。包未签名，仅本机验证。

修正此前制作标准：可达性与交互通过不能证明门口视觉正确；Access对齐可见门洞前方的脚点，不用更靠下的出生点代替。ROOM_GROUND_AUTHORING实际表、AGENTS、F13三卡/Prompt和原生测试航点已同步。未来新增门逐门检查玩家站在Access处的画面与E/往返，不照抄固定偏移。

当前分支保留feature/f12-5-ground-depth-movement；提交仅精确三处坐标和本轮自有规则/测试/文档，用户其余未提交编辑保持。F13 READY但未开始，继承本次修正后的真实HEAD。

暂存恢复记录：首轮精确补丁因旧场景换行差异未应用，未改工作树；使用git apply --cached --ignore-space-change后仅3行替换成功。
