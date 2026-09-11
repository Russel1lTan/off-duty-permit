# 下班许可证 · Windows 试玩样章

F01–F05 已完成，F05 状态 **RELEASE_READY**。三个房间、三名 NPC、五种任务物品，两种结尾，支持手动保存、备份继续和音效开关。

## 直接试玩

解压 builds/OffDutyPermit-Windows-F05.zip，双击其中 F05/OffDutyPermit.exe，无需安装 Godot。
EXE 和同名 PCK 必须保持同一目录；中文说明和许可证随包。
便携模式双击 Start-Portable.cmd，存档保存在包目录 save；普通启动使用 Godot 用户数据目录。两种模式存档独立。

- A/D 或左右方向键移动，靠近目标 E，I 背包。
- 方向键 + Enter/Space 或鼠标操作；Esc 关闭面板，探索中 Esc 暂停。
- 暂停菜单保存、继续或返回标题；没有自动存档。重启后从标题继续。
- 标题和暂停菜单均有音效开关，设置在当前进程有效。
- 办证：借钥匙或拿撬棍 → 开柜后取表 → 办事处换许可证 → 给守门人看。
- 停业：街道告示牌取备用牌 → 向守门人挂牌，无需取表。
- 放行后走到最右出口主动离开，看到对应结尾，可重玩或退出。

存档版本 1，单槽 slot.json 与上一有效 slot.bak。对话/切换/结尾不能保存；新游戏保留旧槽直至手动保存覆盖。恢复回到保存房间的安全入口。损坏主槽而备份有效时明确显示“从备份继续”。

## 工程与验证

Godot 4.6.1 打开 project.godot 按 F5；本机：

```powershell
& 'D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe' --path 'D:/Game/Godot Games/MatchstickRPG'
& ./tools/verify.ps1 -GodotPath 'D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe' -BranchId F05
```

671 自动断言、720 图形/混音断言、17 验收阶段通过；实际导出 EXE 两路线均通过原生键盘操作、保存退出和重启继续。详情 docs/test_reports/F05.md，证据 artifacts/F05/。
使用官方匹配模板放 artifacts/templates，tools/export_windows.ps1 可重新导出；tools/download_templates.py 提供官方条目下载（需要 Python requests）。包原生验证 tools/verify_package.ps1 的四个 Phase 见报告，运行时不要同时操作测试窗口；测试存档隔离在 artifacts/F05/native-*。

受测代码 ecfdcf84580f55ce52e2f2f6e8016f6223144190，实际分支 feature/f05-playable-release。正式包从精确提交独立副本导出。
ZIP SHA256：98F800133DE8BD7A1CFB6C5C3AA14590F85317C5221267F1E71FBAAC4206B4A3。
包内 MANIFEST.json 记录 EXE/PCK 与许可证文件校验值。

无已知必测缺项。实际验证环境为 Windows x64 / OpenGL 3.3 / RTX 5070 Ti Laptop GPU；未代码签名，未覆盖所有系统/显卡。人工试玩 NOT_RUN，10–20 分钟设计目标未人工计时确认；不承诺断电下绝对原子存档。
用户原 project.godot 规范化修改原样未提交，旧 F01–F04 分支保留，无远程推送或合并。
默认范围结束，docs/NEXT_BRANCH.md 已记录；F06 战斗未授权。
