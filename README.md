# 下班许可证 · F04 保存与继续

Godot 4.6.1 / GDScript / Windows 单机。三个房间、三名 NPC、五种任务物品、办证与挂牌两种结尾；支持标题、暂停、手动保存与退出后继续。

## 启动

用 Godot 4.6.1 导入本目录 project.godot，按 **F5**。本机 PowerShell：

```powershell
& 'D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe' --path 'D:/Game/Godot Games/MatchstickRPG'
```

其他电脑替换引擎路径。无需网络、账户或插件。当前交付工程，独立 Windows 包在 F05。

## 操作与流程

- 标题选新游戏或有效存档的继续；方向键和 Enter/Space 或鼠标操作。
- A/D 或左右方向键移动，靠近按 E，I 看背包。Esc 关闭对话；探索中按 Esc 暂停。
- 暂停菜单可继续、保存、返回标题。返回前提示未保存进度；标题和结尾都有退出按钮。
- 办证：向老板借钥匙或从工具箱拿撬棍，开柜后单独取表，到办事处换许可证，向街道守门人出示。
- 挂牌：直接从街道告示牌取停业牌，向守门人选择挂牌，无需先取表。
- 放行后走到右侧出口，主动离开进入对应结尾，可重玩或退出。

## 保存规则

仅一个手动槽，无自动保存。探索中 Esc → 保存进度；对话、场景切换、结尾不可保存，界面会说明状态。
退出并重新运行，在标题继续；恢复所有物品/任务状态和房间，人物回到保存房间的安全入口。
新游戏保留旧存档，直到下次手动保存覆盖；结尾重玩也不自动覆盖旧槽。

正式文件：Godot 用户数据目录下 save/slot.json，备份 save/slot.bak（引擎路径 user://save）。可在 Godot 菜单“项目 → 打开用户数据文件夹”定位。
主档损坏而备份有效时明确显示“从备份继续”；无有效档时继续禁用并说明原因。不要手动编辑正在使用的存档。
正常写入失败会提示并保留原有效档；不承诺断电下绝对原子性。

## 验证和状态

PowerShell 7，在根目录：

```powershell
pwsh -File ./tools/verify.ps1 -GodotPath 'D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe' -BranchId F04
```

651 自动检查、696 GPU 检查，17 个验收阶段全部通过，包括六组独立进程保存/恢复通关。图形菜单已观察；测试使用独立 artifacts 目录，不写正式存档槽。
详细命令和证据：docs/test_reports/F04.md、artifacts/F04/。计数为断言数，图形集合包含自动回归。

当前分支 feature/f04-save-and-resume，受测实现 6fc67ec3b80ef9968e0a010ae0ad184fe30e816d；原有 project.godot 编辑器规范化差异原样未提交，纯提交副本也通过。F01–F03 分支保留，无推送或合并 main。
无已知 F04 必测缺项；人工试玩 NOT_RUN，字体仅验证本机回退；音效/可分发字体与 Windows 包属于 F05。F05 READY，完整卡 docs/NEXT_BRANCH.md，尚未启动；F06 未授权。
