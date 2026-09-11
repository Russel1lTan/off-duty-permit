# 下班许可证 · F01 酒馆样章

Godot 4.6.1 / GDScript / Windows 单机。F01 已工程验收：在一间黑白线稿酒馆走动，借钥匙或拿撬棍开柜，再单独领取申请表。

## 启动

用 Godot 4.6.1 导入本目录的 `project.godot`，按 **F5**。也可在 PowerShell 中运行：

```powershell
& 'D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe' --path 'D:/Game/Godot Games/MatchstickRPG'
```

此路径是本机已验证引擎位置；在其他电脑使用实际 Godot 4.6.1 路径。游戏源码没有个人路径或网络依赖。

## 操作与流程

- A/D 或左右方向键：横向走动；靠近目标按 E。
- 对话选项：鼠标点击，或上下方向键聚焦、Enter/Space 确认；Esc 关闭。
- I：背包，查看名称、数量和用途；再次按 I 关闭。
- 钥匙路线：找老板 → 借钥匙 → 右侧柜子 → 用钥匙开柜 → 取走申请表。
- 撬棍路线：工具箱 → 拿走撬棍 → 右侧柜子 → 用撬棍开柜 → 取走申请表。
- 开柜与取表是两步，可以中途关闭对话再回来。奖励不会重复，首次开柜方式不变。
- I → 重新试玩本房间 → 确认重新开始，清空本房间进度后可试另一条路线。
- 关闭窗口或 Alt+F4 退出。当前无存档，每次启动从新游戏开始。

## 验证

验收脚本需要 **PowerShell 7 (`pwsh`)**，使用 ProcessStartInfo.ArgumentList；不要求修改执行策略或安装测试框架。

```powershell
pwsh -File ./tools/verify.ps1 -GodotPath 'D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe' -BranchId F01
```

脚本依次执行导入、原生 GDScript 测试、180 帧主场景冒烟；每阶段限时 90 秒，保存退出码并检查错误日志，任一失败返回非零。日志在 `artifacts/F01/`。单独跑测试前先执行 Godot `--headless --path . --import`，让全局脚本类型完成注册。

图形验收与截图：

```powershell
& 'D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe' --path . --fixed-fps 60 --script res://tests/run_tests.gd -- --capture
```

图形模式使用实际 GPU / Viewport，在 `artifacts/` 输出房间、开柜与三档背包截图。它是自动操作，不是人工试玩。

## 交付状态

- 23 个模型检查、14 个内容/InputMap 检查、61 个场景/输入检查全部通过；图形模式另通过 8 个截图检查。
- 已观察 960×540、1280×720、1920×1080 的背包布局与中文，无已知裁切；开柜后人物对比度已修复并复查。
- 当前只交付 F01。街道、办事处、结局、存档、音效和 Windows 导出包尚未实现，非本轮缺陷。
- 人工试玩与游玩时长：NOT_RUN。匹配导出模板未在默认目录发现，F05 前需重新探测。
- 图形为本项目原创程序绘制，无外部图片/音频。字体使用引擎与系统回退，不复制或分发系统字体；F05 需处理可分发中文字体。
- 当前分支保留为 `feature/f01-tavern-slice`，未推送、未合并。下一分支 F02 已 READY，但未开始。

详见 `docs/PROJECT_STATE.md`、`docs/test_reports/F01.md`、`docs/NEXT_BRANCH.md`。日志、截图与导入缓存被 Git 忽略，分享证据时需单独附带 `artifacts/`。
