# 下班许可证 · F03 双路线完整结尾

Godot 4.6.1 / GDScript / Windows 单机。三个房间、三名 NPC、五种物品；现可通过办许可证或挂停业牌两种方式离开小镇，并重玩或退出。

## 启动与操作

用 Godot 4.6.1 导入本目录 project.godot，按 **F5**。本机 PowerShell：

```powershell
& 'D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe' --path 'D:/Game/Godot Games/MatchstickRPG'
```

其他电脑替换引擎路径。无需网络、账户或插件。

- A/D 或左右方向键走动，靠近目标按 E。
- 方向键选择，Enter/Space 确认，或鼠标点击；Esc 关闭普通面板。
- I 查看背包与用途，也可确认重玩；结尾通过原生“再玩一次”“退出”按钮操作。
- 办证路线：向酒馆老板借钥匙，或从工具箱拿撬棍；开柜后单独取申请表。去街道的办事处换许可证，再向守门人出示。
- 停业路线：直接去街道告示牌取备用停业牌，向守门人选择挂牌。无需先拿表或办证。
- 两路放行后都要走到右侧小镇出口，主动选择离开，进入“依法下班”或“全镇停业”结尾。
- 换房间保留状态；结尾重玩清空进度。当前没有存档，结束进程后下次启动为新游戏。

## 验证与证据

在根目录使用 PowerShell 7：

```powershell
pwsh -File ./tools/verify.ps1 -GodotPath 'D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe' -BranchId F03
```

工具执行导入、468 项自动检查（含 F01/F02 回归）、180 帧冒烟和独立退出（35 项）；每阶段保存退出码并检测错误/超时。图形验收另有 496 项检查与实际截图观察，完整命令与证据见 docs/test_reports/F03.md、artifacts/F03/。

当前 feature/f03-two-route-quest；受测实现 aaa938a1815086bc8c401ace4c7d4837c793e8f4。原有 project.godot 编辑器规范化差异保持未提交；代码独立副本也通过验收。F01/F02 历史分支保留，未推送、未合并 main。

无已知 F03 必测缺项。人工试玩 NOT_RUN；字体仅验证本机回退，尚未制作发行包。F04 保存与继续 READY，完整任务卡 docs/NEXT_BRANCH.md；F05 负责发行整理，F06 战斗未授权。
