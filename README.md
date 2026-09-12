# 下班许可证 · Windows 试玩样章

F01–F06 已完成，F06 状态 **RELEASE_READY**。三个房间、三名 NPC、五种任务物品，两种结尾及办事处可选催办柜战斗，支持手动保存、备份继续和音效开关。

## 直接试玩

解压 builds/OffDutyPermit-Windows-F06.zip，双击其中 F06/OffDutyPermit.exe，无需安装 Godot。
EXE 和同名 PCK 必须保持同一目录；中文说明和许可证随包。
便携模式双击 Start-Portable.cmd，存档保存在包目录 save；普通启动使用 Godot 用户数据目录。两种模式存档独立。

- A/D 或左右方向键移动，靠近目标 E，I 背包。
- 方向键 + Enter/Space 或鼠标操作；Esc 关闭面板，探索中 Esc 暂停。
- 暂停菜单保存、继续或返回标题；没有自动存档。重启后从标题继续。
- 标题和暂停菜单均有音效开关，设置在当前进程有效。
- 办证：借钥匙或拿撬棍 → 开柜后取表 → 办事处换许可证 → 给守门人看。
- 停业：街道告示牌取备用牌 → 向守门人挂牌，无需取表。
- 放行后走到最右出口主动离开，看到对应结尾，可重玩或退出。

存档版本 1，单槽 slot.json 与上一有效 slot.bak。对话/切换/战斗/结尾不能保存；新游戏保留旧槽直至手动保存覆盖。恢复回到保存房间的安全入口。损坏主槽而备份有效时明确显示“从备份继续”。

## 工程与验证

Godot 4.6.1 打开 project.godot 按 F5；本机：

```powershell
& 'D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe' --path 'D:/Game/Godot Games/MatchstickRPG'
& ./tools/verify.ps1 -GodotPath 'D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe' -BranchId F06
```

803 自动断言、873 图形/混音断言、21 验收阶段通过；实际 F06 导出 EXE 胜败、保存退出和重启继续四个原生键盘流程通过。详情 docs/test_reports/F06.md，证据 artifacts/F06/。
使用官方匹配模板放 artifacts/templates，tools/export_windows.ps1 -BranchId F06 可重新导出；F05 历史包原样保留。
实现提交 75ffab37b8ac1ddd16a2491619b4a289a505af91，原生测试脚本修正 51438d3，实际分支 feature/f06-minimal-turn-based-combat。正式包从实现提交独立副本导出。
ZIP SHA256：8409335A6ED873D392C2AA59DE16A31A982E67B30BDA831F8960257A3CB0F6DA。
包内 MANIFEST.json 记录 EXE/PCK 与许可证文件校验值。

无已知必测缺项。实际验证环境为 Windows x64 / OpenGL 3.3 / RTX 5070 Ti Laptop GPU；未代码签名，未覆盖所有系统/显卡。人工试玩 NOT_RUN，10–20 分钟设计目标未人工计时确认；不承诺断电下绝对原子存档。
用户原 project.godot 规范化修改原样未提交，旧 F01–F05 分支保留，无远程推送或合并。
F06 已验收，F07 只准备候选任务卡，见 docs/NEXT_BRANCH.md。


## F06 可选战斗
办事处最右侧催办柜，靠近 E，选择挑战，也可直接离开。
攻击 6；据理力争 12（一次）；凉茶恢复 10 HP（一次，满血不可用）；敌人每次反击 7。
例如：攻击 → 技能 → 凉茶 → 攻击 → 攻击可获胜。胜败均可返回探索，不损失主线物品；返回后手动保存会记住结果。新游戏可再次挑战。
战斗键盘用上下方向键 + Enter/Space，亦支持鼠标。结算期间禁止重复行动和探索。

F06 测试报告 docs/test_reports/F06.md；证据 artifacts/F06/evidence.json。
原生包复测：tools/verify_battle_package.ps1 -Phase victory-write（再运行 victory-read、defeat-write、defeat-read）。测试使用隔离便携存档。
F07 仅候选，见 docs/branches/F07.md；未自动开始。
