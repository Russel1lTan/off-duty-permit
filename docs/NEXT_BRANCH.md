# F11 · READY，未启动

本轮F10已VERIFIED，下一轮仅实现F11：对话、环境与解谜属性判定。
从当前feature/f10-progression-skills最终真实HEAD派生feature/f11-attribute-checks；运行时受测57d45ac5c9a2faa2f9d3952bf0a466c74b02cc97，后续仅文档、夹具、原生测试脚本修复。

完整可执行卡：[branches/F11.md](branches/F11.md)，包含实际接口映射、三项内容、事务顺序、迁移及21项必测。
启动文本：[F11_PROMPT](rpg_expansion/prompts/F11_PROMPT.md)。共享规则：[CONTRACTS](rpg_expansion/CONTRACTS.md)、[CONTENT_CATALOG](rpg_expansion/CONTENT_CATALOG.md)、[SAVE_MIGRATIONS](rpg_expansion/SAVE_MIGRATIONS.md)、[QA_RULES](rpg_expansion/QA_RULES.md)。

- 当前唯一状态：GameStateModel，属性分配/技能/装备/库存/HP/XP/账本；判定实时读取get_effective_stats().effective。
- 当前根4/schema3，F11根5/schema4；10份真实旧档tests/fixtures/f10，不能手写替代迁移输入。
- 体魄撬抽屉/机敏找药水/意志说服三个可选目标；每项都有非属性替代解法，不破坏原办证和挂牌主线。
- 预览只读，执行重验；多解法同一目标只结算一次，成本/奖励/目标结果原子提交。
- 受限victory_resolution仅fixture覆盖，不能提前新增F13剧情或重复独立敌人奖励。
- F10自然XP最多44；F11线索+4，不冒称当前内容可达等级5。

先核对AGENTS、状态、Git、F10报告与用户改动；不重建、不覆盖project.godot、不自动push/merge。
继承证据：[F10报告](test_reports/F10.md)，33阶段1332/0、GPU1484/0、同包四原生阶段、10份夹具。
本轮未开始F11，不提前实施F12 Buff或F13内容。
