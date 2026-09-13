> 最新小更新（2026-09-14）：用户三处Exit Access修正已接纳并针对性验收通过。当前试玩包builds/F12_5_ExitAccess/OffDutyPermit.exe；证据docs/test_reports/F12_5_EXIT_ACCESS.md。F13继续READY未启动，须继承本次更新后的实际HEAD；下文旧包/提交为历史完整分支验收。用户其余编辑器重存差异保留未提交。

# 项目状态 — F12.5 VERIFIED

验收日期2026-09-14。当前分支 `feature/f12-5-ground-depth-movement`，保留供试玩；F13 READY，未启动。

- 父F12：28e6a529da4e8ace7d30bcb5af30c32298ae9c16。
- 运行时提交：d1f0c8c8a9fec69819d75692b46a333a6b28bb07；受测提交：63f9d557c4ef9613bbc8f456caeee35c959baccf。最终交接提交仅文档、证据脚本、真实夹具；实际HEAD见Git与artifacts/F12_5/evidence.json的handoff_commit。
- Godot 4.6.1.stable.official.14d19694e / Compatibility。
- 酒馆、街道、办事处全部二维地面：四向/归一化斜向、脚底圆碰撞、家具底座、Y遮挡、二维Access与LOS、入口合法性、战后同脚点返回、失焦清键。保存仍为root6/schema5及稳定入口Marker；F01–F12玩法/数值不变。
- 最终独立提交副本49阶段PASS、2286断言/0；实际GPU2550/0，观察三房间三分辨率、前后遮挡及模态UI。
- 最终Windows EXE九个原生阶段PASS：两条非战斗结局保存/重启，旧档Buff战斗胜利/恢复，失败/恢复，原生失焦与遮挡。26份末版真实夹具加载/二次规范化PASS。
- 58项验收中57项适用必测PASS；F125-S07仅针对保存原始坐标，当前结构条件不适用。详见docs/test_reports/F12_5.md。
- 包：builds/F12_5/OffDutyPermit.exe、builds/OffDutyPermit-Windows-F12_5.zip，ZIP九文件CRC通过。
- 用户基线文件全部哈希未变；project.godot未提交/打包。原始状态artifacts/F12_5/baseline.json。无push/merge，历史分支保留。
- 无已知必测阻塞。未签名，仅验证本机；人类试玩/人工听音NOT_RUN。

T0–T7全部完成：实际基线→三房间改造→局部修复→统一验收→GPU观察→最终包原生流程→夹具/文档/任务卡。失败与恢复保存在分支记录和测试报告，未抹除失败日志。

下一步只准备F13任务卡（docs/NEXT_BRANCH.md、docs/branches/F13.md），从本分支安全最终HEAD串行继承；本轮没有创建F13分支或档案室内容。
