# 下班许可证 · F02 三场景探索

Godot 4.6.1 / GDScript / Windows 单机。现已完成酒馆、街道、办事处三个场景的自由往返，三名 NPC、办事指引，以及 F01 钥匙/撬棍取表闭环。

## 启动

用 Godot 4.6.1 导入本目录 `project.godot`，按 **F5**。本机 PowerShell 命令：

```powershell
& 'D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe' --path 'D:/Game/Godot Games/MatchstickRPG'
```

其他电脑改用实际 Godot 4.6.1 路径。无需网络、账户或插件。

## 操作与本轮目标

- A/D 或左右方向键走动，靠近目标按 E。
- 方向键选择、Enter/Space 确认，或鼠标点击；Esc 关闭对话。
- I 查看背包、名称和用途；再次按 I 关闭。从背包可以确认重新开始，清空全部进度并返回酒馆。
- 酒馆右侧门 → 街道 → 办事处 → 找右侧办事员，选择“我该怎么办理？”，取得办事指引，HUD 显示本轮目标完成。
- 可以先借钥匙或拿撬棍，开柜并单独取走申请表；也可直接去问指引，不要求先拿表。
- 与街道守门人交谈、阅读告示牌，了解办证和停业两种后续解法；可随时返回酒馆。柜子与物品状态不会因换地图重置。
- 地图门需要确认旅行，出生点不会自动把你传回。对话、背包和切换期间不能移动或触发其他世界互动。
- 关闭窗口或 Alt+F4 退出；当前无存档，每次进程启动为新游戏。

## 验证

验收工具使用 PowerShell 7 (`pwsh`)：

```powershell
pwsh -File ./tools/verify.ps1 -GodotPath 'D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe' -BranchId F02
```

导入、279 项自动检查（含 F01 回归）与 180 帧启动冒烟；每阶段 90 秒超时，保存退出码并检测日志错误，失败返回非零。证据在 `artifacts/F02/`。传入 F01 仅跑继承的 F01 测试集合。

实际 GPU 图形回归与截图：

```powershell
& 'D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe' --path . --fixed-fps 60 --script res://tests/run_tests.gd -- --capture --feature=F02
```

图形模式共 294 个检查，截图输出 `artifacts/F02/visual/`。直接运行测试前需要先用 Godot `--headless --path . --import` 完成全局脚本类型注册。

## 交付边界

F02 已 VERIFIED；三档 960×540、1280×720、1920×1080 指引面板以及街道/办事处画面已观察，无已知裁切。人工试玩与时长 NOT_RUN。

本轮没有最终盖章、拿牌/挂牌、放行结局、存档或导出包。F03 两路线通关任务卡已 READY，未启动。F05 仍需匹配导出模板、可分发中文字体和真实 Windows 包验收。当前图形为原创程序线稿，字体仅使用引擎/系统回退，不复制系统字体。

当前分支 `feature/f02-three-room-exploration` 保留试玩，F01 分支也保持原 HEAD。未推送、未合并 main。进度与证据见 `docs/PROJECT_STATE.md`、`docs/test_reports/F02.md`、`docs/NEXT_BRANCH.md`。日志、截图与导入缓存被 Git 忽略，分享证据时单独附带 `artifacts/F02/`。
