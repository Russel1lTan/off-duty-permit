# F08 实际实现映射（持续维护）
基线 b95831a，Godot4.6.1，原保存根 version=1。
| 规格概念 | 现有路径/实现与本轮映射 |
|---|---|
| 唯一库存 | src/core/game_state_model.gd.inventory，原 id->1；就地升级整数，has_item 改 count>0 |
| 五件任务道具 | content/items.json：cabinet_key/crowbar/blank_form/stamped_permit/closed_sign；保留原领取消费事务 |
| 玩家HP | 原 BattleState.player Combatant 每战24；改由 GameState.player 持有并供 BattleState 共享 |
| 遭遇ID | 原 office_deadline 保留；映射奖励来源 encounter:office_urge_cabinet:v1，不改已有存档 ID |
| 技能 | src/battle/battle_state.gd skill_used，本场一次、伤害12，F08不改成长 |
| 免费茶 | 原 Data.ACTIONS.item+item_used，本轮移除，Controller 用共享库存选择器 |
| 保存 | src/core/save_service.gd 临时写/验证/备份/替换；GameState 扩展迁移与校验，根2/rpg_schema1 |
| 模态 | world.gd+dialogue_panel.gd+session_menu.gd，增加共享 ItemPicker 并扩充同一输入锁 |
| 内容 | src/rpg/content_registry.gd，扩展单份 items.json 和 rewards.json |
| 奖励 | src/rpg/reward_service.gd 纯收据计算；GameState 原子持久提交 |
| 测试 | 原 tests/run_tests.gd、tools/verify.ps1；新 F08 用例扩充，不保留免费茶旧断言 |
| 旧档 | tests/fixtures/f07，八份真实旧保存器输出，来源哈希在 PROVENANCE.json |
| 导出 | tools/export_windows.ps1 与 Windows Desktop 预设，便携和普通路径保持不变 |
用户原 project.godot SHA256 F1DFDDC9007150DBA10BC99F9B79254F676F2F07F1D62027FAA5850F92151503。
拆分规格从用户 Codex_RPG_F08_TO_F13.md 合订版恢复；原合订版及 START 文件未覆盖。


F08完成映射：
- 库存/用品/HP/XP/账本事务实际集中 GameStateModel，不另建 InventoryModel。
- 奖励摘要复用 BattleUI.result_lines 与真实可见 detail_rows，UI只读已提交收据，不另建冗余奖励Autoload。
- 测试 tests/f08_tests.gd + tests/f08_legacy_process.gd；原生 tools/verify_f08_package.ps1。
- 旧格式1，新格式2/schema1；F09规划根3/schema2。实际F08旧档夹具 tests/fixtures/f08。
- 最终测试代码 b9e613713e3d205982b52dfe0405307e9800196b；详见 docs/test_reports/F08.md。
