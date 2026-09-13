# F10 · READY，未启动

本轮F09已VERIFIED。下一轮仅做F10：经验等级、属性点、技能学习与升级。
目标分支feature/f10-progression-skills，从当前F09最终真实HEAD串行派生；受测提交8933cd67fa450ac1e89b04a683e86c8caeea38a1，后续仅文档/夹具。

完整任务卡：[branches/F10.md](branches/F10.md)；启动文本：[F10_PROMPT](rpg_expansion/prompts/F10_PROMPT.md)。
共享规则：[CONTRACTS](rpg_expansion/CONTRACTS.md)、[CONTENT_CATALOG](rpg_expansion/CONTENT_CATALOG.md)、[SAVE_MIGRATIONS](rpg_expansion/SAVE_MIGRATIONS.md)、[QA_RULES](rpg_expansion/QA_RULES.md)。

实际入口：GameStateModel独占inventory/equipment/base_attributes/player.hp/xp_total/reward_ledger。
StatCalculator.calculate(base,allocated,passive,equipment,statuses)返回effective/derived/sources；F10接allocated和被动，不改base。HP上限增长不治疗。
当前根3/schema2，F10根4/schema3；保留装备和已获得XP，点数按等级与已花记录派生，重复加载不能发点。真实F09夹具11份在tests/fixtures/f09。

范围：等级1–5，累计门槛0/12/32/62/102；属性点、技能点、据理力争/重重盖章/仔细核对；人物加点、技能页、技能战斗列表、非战斗XP来源、无奖励演练。
非战斗手册12+整理8+放行12即可XP32/Lv3；原两主线不可增加强制战斗。
本轮未实现其中任何F10功能；不提前做F11属性判定、F12Buff或F13新场景。
先核对现有Git与未提交用户文件。F09报告docs/test_reports/F09.md，最终包builds/OffDutyPermit-Windows-F09.zip。
