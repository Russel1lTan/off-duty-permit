# 下班许可证 · F09 试玩样章

F09 VERIFIED：装备、人物属性与比较界面已完成。原三房间、两条非战斗主线、线稿战斗、食品药水和奖励保存均保留。本轮没有等级、加点、额外技能或 Buff。

## 启动与操作

Godot 4.6.1 打开 project.godot 按 F5。Windows直接启动 builds/F09/OffDutyPermit.exe，或解压 builds/OffDutyPermit-Windows-F09.zip；EXE与PCK放在同一目录。
Start-Portable.cmd 将存档保存在包内 save；普通启动使用 Godot 用户数据目录。

A/D或左右移动，靠近E互动；I背包，C人物，Esc逐层返回/暂停。鼠标、方向键与Enter都可操作。
人物页选择装备或槽位，按→到确认，再Enter穿戴/卸下；Tab可移到滚动说明。I的“装备”分类可进入同一人物页。

## 可玩流程

老板“领旧工作装备”→C穿公章、围裙、眼镜→显示攻击8、防御1、机敏3。
办事处须知板与柜台之间的旧衣箱可领取外套；比较围裙与外套后确认。外套最大HP+4，取代围裙防御，穿脱不恢复HP，不改库存数量。
例如12/24穿外套后12/28；28/28卸下后24/24，再穿仍24/28。
战斗中C仅查看，关闭后恢复原回合；对话/转换/结算中不能换装。

老板另有一次外出补给和无限免费休息。穿工作三件套后，到办事处最右催办柜挑战：
普通攻击→据理力争→道具选择简易药水并确认→普通攻击→普通攻击。
技能基础伤害现为8；无装备时需要再多一次普通攻击。敌攻击7减防御，至少造成1伤害。
胜利给订书钉2、凉茶1、经验12，另有25%概率三明治1；返回探索后Esc保存，再启动继续。
失败返回HP1；经验本轮只累计。战斗可完全跳过：
- 办证：借钥匙或拿撬棍→开柜取表→办事员盖章→守门人放行。
- 挂牌：街道告示牌取牌→守门人旁挂牌→离开小镇。

## 保存与兼容

根version3 / rpg_schema_version2。F07/F08存档自动迁移；保留原任务、数量、HP、经验、种子与账本，补基础属性2/2/2及空装备槽，不赠装备、不补血、不补发旧奖励。
首次覆盖旧主档先保留 slot.f07.original.json 或 slot.f08.original.json。不要用旧包覆盖新存档。
只有稳定探索/暂停可保存；人物、背包、战斗、对话和转换中禁止保存。无效档整体拒绝，备份恢复沿用原机制。

## 验证与交接

tools/verify.ps1 -BranchId F09 -GodotPath <本机Godot控制台路径>：1158/0，29阶段通过。
图形：同一tests/run_tests.gd，加 --feature=F09 --capture，省略--headless；最终1283/0，三分辨率实际渲染并观察。
tools/verify_f09_package.ps1：victory-write/read、defeat-write/read；tools/verify_package.ps1 -BranchId F09：sign-write/read。
这些原生阶段全部在隔离测试目录完成，六阶段使用同一最终EXE/PCK。正式存档未用于测试。

完整逐项证据见 docs/test_reports/F09.md、artifacts/F09/evidence.json。
受测提交8933cd67fa450ac1e89b04a683e86c8caeea38a1；11份真实F09夹具在tests/fixtures/f09。
F10完整任务卡已准备（docs/branches/F10.md），READY但未启动。当前分支保留，不push、不merge。
Windows包未签名，仅验证本机；人工试玩/人工听音NOT_RUN。
