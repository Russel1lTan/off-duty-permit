# 下班许可证 · F12.6C 战斗内容制作工具

Godot 4.6.1 / Windows 单机黑白线稿 RPG。三个原房间支持二维地面走动、家具底座碰撞与前后遮挡；保留 F01–F12 全部玩法。

## 运行

当前分支 feature/f12-6c-encounter-authoring，F12.6C VERIFIED。Godot导入project.godot后F5运行；“内容工具箱”新增“敌人”和“遭遇”页，原NPC/房间/对白页保留。Windows试玩运行builds/F12_6C/OffDutyPermit.exe（保留同目录PCK），或Start-Portable.cmd。详见docs/test_reports/F12_6C.md与docs/CONTENT_TOOLS_USER_GUIDE.md。

WASD / 四方向键走动，斜向等速；E靠近互动，关闭后须松开再按。I背包、C人物、K技能、Esc暂停/保存；鼠标或方向键+Enter选择选项。失焦会清移动键并在稳定探索打开暂停。

## 试玩路线

酒馆：老板在后排左侧，柜子后排右侧，工具箱前排；绕中央桌子前后可见遮挡。向老板借钥匙或拿工具箱撬棍，开柜后另选取表。右侧门去街道。
街道：告示牌在后排，急救标记在前排；右侧办事处门，前排守门人与出口。可以办证放行，也能从告示牌取停业牌直接挂牌；两条主线均无需战斗。
办事处：后排办事员、抽屉、须知、急救架、催办柜，前排旧衣箱。催办柜仍是可选正常/演练战斗；战后回原合法脚点。老板保留补给、旧装备、整理与休息；手册/属性判定/成长/技能/状态全部保留。

保存继续回该房间的稳定安全入口，未承诺原像素点；root6/schema5旧档无需加版本，库存/HP/装备/XP/技能/账本/Buff剩余场数保留。发布包未签名，仅本机验证，人类试玩/实际听音单列NOT_RUN。

测试：pwsh -File tools/verify.ps1 -BranchId F12.6C；导出：pwsh -File tools/export_windows.ps1 -BranchId F12.6C。地面制作说明docs/ROOM_GROUND_AUTHORING.md。F13任务卡READY，本轮未启动。

最新门口坐标小更新见docs/test_reports/F12_5_EXIT_ACCESS.md，采用用户校准的Exit Access；原F12.5包保留为历史验收版本。

## F12.6A 内容工具箱（VERIFIED）
Godot 4.6.1打开project.godot后，右侧“内容工具箱”提供NPC定义、地面房间、家具/出口模板、校验和隔离预览。详见[操作指南](docs/CONTENT_TOOLS_USER_GUIDE.md)。正式游戏保留原三房间与全部RPG玩法，WASD/方向键走动、E互动、Esc返回。制作样例不进正式目录和导出包。当前测试与交付门槛见[进度](docs/PROJECT_STATE.md)；F13等待F12.6C。

F12.6A历史试玩：[Windows ZIP](builds/OffDutyPermit-F12_6A-Windows.zip) / [EXE](builds/F12_6A/OffDutyPermit.exe)。B的稳定节点/选项、引用保护、撤销重做、安全保存与七类隔离对白预览保持。

## C制作样例

敌人、舞台与遭遇分别由enemies.json、arenas.json、encounters.json拥有；不复制战斗控制器。可编辑敌人参数/现有周期状态、创建舞台、摆放地图触发器或从对白进入，支持独立一次性奖励、目标共享结算和无奖练习。

工具页可直接启动当前敌人或遭遇草稿预览。完整练习房间为examples/content_authoring/dev_combat_lab.tscn：两侧纸包挑战分别7/11XP及凉茶1，中间老板免费休息，两场后18XP/茶2。按操作指南用prepare_c --authored启动隔离房间；每次会话单独保存，不影响正式进度。dev样例不包含在Windows正式包。

编辑器冻结后创建样例已证明核心/插件零diff。最终分类测试、失败修复和包SHA均见[C报告](docs/test_reports/F12_6C.md)；下一张完整卡为[F13](docs/branches/F13.md)，不自动执行。

[F12.6C Windows试玩ZIP](builds/OffDutyPermit-F12_6C-Windows.zip) / [EXE](builds/F12_6C/OffDutyPermit.exe)。正式包只包含原三房间；制作功能在Godot编辑器内使用。
