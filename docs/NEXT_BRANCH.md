# F09 · READY，尚未启动

F08完整验收通过。下一轮仅做F09：装备、基础属性与人物界面。
目标分支 feature/f09-equipment-character-stats，从当前 feature/f08-items-inventory-loot 最终真实HEAD串行派生；受测运行时代码 b9e613713e3d205982b52dfe0405307e9800196b，其后仅交接文档/夹具。

完整任务卡：[branches/F09.md](branches/F09.md)。
启动入口：[rpg_expansion/prompts/F09_PROMPT.md](rpg_expansion/prompts/F09_PROMPT.md)。
共享规则、数据和迁移：[CONTRACTS](rpg_expansion/CONTRACTS.md)、[CONTENT_CATALOG](rpg_expansion/CONTENT_CATALOG.md)、[SAVE_MIGRATIONS](rpg_expansion/SAVE_MIGRATIONS.md)、[QA_RULES](rpg_expansion/QA_RULES.md)。

交付：公章/围裙/眼镜/外套、三个槽位，真实领取/穿脱/比较，C人物页、唯一StatCalculator，装备影响真实战斗与保存。
库存包含已装备总量，穿脱不增减数量；提高最大HP不治疗，降低夹取。基础目标24/6/8/0，明确将F08技能12改为F09技能8并回归。
保持F08食品/药水/奖励、原两非战斗主线和F07图形，不提前做F10等级/技能点、F12状态。

F08现存唯一HP为model.player.hp、XP为model.xp_total，保存root2/schema1；F09升root3/schema2，原数量/HP/XP/种子/账本保留并补空装备。真实夹具 tests/fixtures/f08。
完成全部F09必测表、历史回归、三尺寸实际画面、旧档迁移、跨进程、Windows实际装备战斗闭环后才VERIFIED。
不自动启动F09；用户原project.godot与原始规划文件保持未提交，禁止覆盖。人工试玩仍NOT_RUN。
