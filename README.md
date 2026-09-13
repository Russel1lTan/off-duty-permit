# 下班许可证 · F08 试玩样章

F08 已验收，状态 VERIFIED。保留三个房间、两条非战斗主线与 F07 原创线稿战斗，加入真实背包、食品药水、胜利奖励和持久 HP/经验。

## 操作与完整流程

A/D 或左右移动，靠近 E；I 背包；Esc 逐层返回或暂停。方向键与 Enter/Space、鼠标均可操作。背包选择物品后按右方向键到确认按钮；上下选择，Tab 切换分类或详情。

新游戏 → 左侧老板“领一份外出补给”（仅一次：凉茶2、简易药水1、三明治1）→ 酒馆右门到街道 → 办事处最右催办柜，选择可选挑战。
推荐：普通攻击 → 据理力争 → 道具里选简易药水并确认 → 普通攻击 → 普通攻击。
胜利得到行政订书钉2、凉茶1、12经验，另有25%概率三明治1。结果已入账，返回后 I 核对，Esc 保存，再退出并从标题继续。

- 凉茶恢复8 HP；药水12 HP，探索和战斗都能用。
- 三明治恢复12 HP，仅探索可用；满血不消耗。道具选择或取消不耗回合。
- 玩家 HP 跨房间与战斗保持，失败返回1 HP，已用品不退；老板“歇一会儿”可无限免费回满。
- 任务物品仅按原用途消耗；材料暂无合成用途。经验本轮只累计，不升级。
- 办证路线：借钥匙或拿撬棍 → 开柜取表 → 办事员盖章 → 守门人放行。
- 挂牌路线：街道告示牌取停业牌 → 守门人处挂牌。两条主线均不要求战斗。

## 启动与保存

Godot 4.6.1 打开 project.godot 按 F5。Windows 试玩包为 builds/F08/OffDutyPermit.exe 和 builds/OffDutyPermit-Windows-F08.zip；最终验证状态见 docs/test_reports/F08.md。
EXE 与 PCK 放同目录；Start-Portable.cmd 使用包目录 save，普通 EXE 使用 Godot 用户数据目录，两者独立。

单槽手动保存：slot.json、上一有效 slot.bak。仅稳定探索/暂停可保存；背包、对话、战斗、奖励及切场景期间禁止保存。读档回到原房间安全入口。
新根版本2、rpg_schema_version=1。自动读取真实 F07 version1 旧档：HP默认24、XP默认0；已完成遭遇记 legacy_settled，不补发奖励或重新开战。首次覆盖旧主槽前保存原字节 slot.f07.original.json，后续不覆盖该原件。

## 验证

powershell -File tools/verify.ps1 -GodotPath D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe -BranchId F08
图形运行使用同一 tests/run_tests.gd 加 --feature=F08 --capture，省略 --headless。
导出：tools/export_windows.ps1 -BranchId F08。
原生 F08 包：tools/verify_f08_package.ps1，依次 victory-write/read、defeat-write/read；隔离便携测试，不接触正式存档。原主线包：tools/verify_package.ps1 -BranchId F08。

实际状态、截图、日志、包校验值统一见 docs/test_reports/F08.md；F09 任务卡见 docs/NEXT_BRANCH.md，本轮不启动。
Windows x64 本机验证，包未签名；人工试玩 NOT_RUN。不承诺断电下绝对原子保存。

最终验收：1016自动断言/25阶段、1125图形断言、6个实际Windows包阶段全部通过。受测代码 b9e613713e3d205982b52dfe0405307e9800196b。ZIP SHA256 3B9210AEBC3973C5CA6CDDF0DEEAD82CE28611CE0257407F986A385D40EAB63A。F09 READY，未启动。
