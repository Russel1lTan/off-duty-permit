# 下班许可证 · F12.5 地面纵深移动

Godot 4.6.1 / Windows 单机黑白线稿 RPG。三个原房间支持二维地面走动、家具底座碰撞与前后遮挡；保留 F01–F12 全部玩法。

## 运行

当前分支 feature/f12-5-ground-depth-movement。Godot导入 project.godot 后F6/F5运行主场景src/world/world.tscn。已验收 Windows 包位于builds/F12_5_ExitAccess/OffDutyPermit.exe（保留同目录PCK）；ZIP builds/OffDutyPermit-Windows-F12_5-ExitAccess.zip。F12.5 VERIFIED；实际证据见docs/PROJECT_STATE.md。

WASD / 四方向键走动，斜向等速；E靠近互动，关闭后须松开再按。I背包、C人物、K技能、Esc暂停/保存；鼠标或方向键+Enter选择选项。失焦会清移动键并在稳定探索打开暂停。

## 试玩路线

酒馆：老板在后排左侧，柜子后排右侧，工具箱前排；绕中央桌子前后可见遮挡。向老板借钥匙或拿工具箱撬棍，开柜后另选取表。右侧门去街道。
街道：告示牌在后排，急救标记在前排；右侧办事处门，前排守门人与出口。可以办证放行，也能从告示牌取停业牌直接挂牌；两条主线均无需战斗。
办事处：后排办事员、抽屉、须知、急救架、催办柜，前排旧衣箱。催办柜仍是可选正常/演练战斗；战后回原合法脚点。老板保留补给、旧装备、整理与休息；手册/属性判定/成长/技能/状态全部保留。

保存继续回该房间的稳定安全入口，未承诺原像素点；root6/schema5旧档无需加版本，库存/HP/装备/XP/技能/账本/Buff剩余场数保留。发布包未签名，仅本机验证，人类试玩/实际听音单列NOT_RUN。

测试：pwsh -File tools/verify.ps1 -BranchId F12.5；导出：pwsh -File tools/export_windows.ps1 -BranchId F12_5。实际证据见docs/test_reports/F12_5.md；制作说明docs/ROOM_GROUND_AUTHORING.md。F13任务卡docs/branches/F13.md，READY，尚未启动。

最新门口坐标小更新见docs/test_reports/F12_5_EXIT_ACCESS.md，采用用户校准的Exit Access；原F12.5包保留为历史验收版本。

## F12.6A 内容工具箱（VERIFIED）
Godot 4.6.1打开project.godot后，右侧“内容工具箱”提供NPC定义、地面房间、家具/出口模板、校验和隔离预览。详见[操作指南](docs/CONTENT_TOOLS_USER_GUIDE.md)。正式游戏保留原三房间与全部RPG玩法，WASD/方向键走动、E互动、Esc返回。制作样例不进正式目录和导出包。当前测试与交付门槛见[进度](docs/PROJECT_STATE.md)；F13等待F12.6C。

F12.6A试玩：[Windows ZIP](builds/OffDutyPermit-F12_6A-Windows.zip) / [EXE](builds/F12_6A/OffDutyPermit.exe)。50阶段与实际编辑器、9个原生包阶段通过，详见[测试报告](docs/test_reports/F12_6A.md)。下一轮F12.6B READY未启动。
