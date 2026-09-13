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

## F11末版当前映射（早期F08段落为历史记录）
- GameStateModel唯一inventory/player/base_attributes/allocated_attributes/skills/equipment/xp_total/content_flags/reward_ledger/objective_resolutions。
- StatCalculator.calculate(base,allocated,passive,equipment,statuses)为所有有效属性入口；F11检查通过CheckService.preview实时查询，F12接status来源。
- ContentRegistry读取items/rewards/skills/progression/checks/objectives/encounters；目标set_flag归属从数据推导并校验。
- ObjectiveService.preview/execute与Rewards.prepare、GameState.commit_prepared_reward共用候选验证和单次提交；公开try_resolve_check/try_resolve_objective没有战斗token。
- BattleState.configure(model,practice,encounter_id)共享玩家；注册victory_resolution绑定仅在finished胜利由模型委托，默认奖旁路拒绝，演练不发奖。
- src/world/objective_interactions.gd是F11 UI接入；DialoguePanel RichTextLabel滚动正文、原生Button、focus/mouse hint。新热点街道550/办公室320，须知与办事员保留旧选项次序。
- 保存根5/schema4；SaveService保留slot.f07/f08/f09/f10.original.json，纯迁移与所有交叉不变量验证后一次更新。
- tests/f11_tests.gd及f11_process.gd、tools/verify.ps1 37阶段、verify_f11_package.ps1原生流程。真实夹具tests/fixtures/f11共13份。
- 受测947bbfdca7218944a4891735edd7be10f7401349，Windows builds/F11/OffDutyPermit.exe；详见docs/test_reports/F11.md。


## F12 实际接口（VERIFIED 2026-09-14）

- content/statuses.json四定义；content/items.json三用品；rewards.json唯一小架source；encounters.status_actions敌方规则。
- src/rpg/status_service.gd独立实例、refresh_max、meal互斥、快照/代数、事件去重、finish、persistent/restore、可读view。
- src/rpg/effect_resolver.gd有限op全候选预演；GameStateModel.try_use_item再验证/扣一件/一次changed通知，保留快照。
- GameStateModel.statuses唯一玩家状态；敌人只在BattleState.enemy_statuses。get_effective_stats/preview_equip/normalize_save全部使用统一第五来源。
- BattleState按角色开始/结束管理时钟与DOT死亡；BattleController负责反馈与等待。新状态立即生效，旧snapshot不扣刷新后的期限。
- GameStateModel.settle_battle在独立奖、目标绑定奖、演练和失败共同入口先锁清理；一场一次，失败HP1；奖励/XP随后提交。
- SaveService根6/schema5，仅encounters进探索快照；F11旧档空状态，slot.f11.original.json保留，恢复序号防覆盖。
- office急救架x990/radius60，重复领取拒绝；world交互不改变旧热点。
- BattleUI血条旁4状态与+N列表；名称/增减/期限、焦点说明及滚动详情。CharacterPanel首屏状态；ItemPicker依op显示，不再假设全是治疗。
- tests/f12_tests.gd纯模型+真新游戏路线+真演练+三尺寸；f12_process.gd状态/F11跨进程；verify.ps1 F12共41阶段；verify_f12_package.ps1最终原生键鼠。


根6/schema5，20份真实迁移夹具。F13实际继承卡见docs/branches/F13.md；默认敌人模板/外观/奖励入口的阶段A适配不属于已完成的新敌人内容。

## F12.5 地面交接

实际节点/坐标/层级/制作映射见docs/ROOM_GROUND_AUTHORING.md，实施见docs/branches/F12_5.md。三房间共享room_base/ground_prop，player负责脚底物理，interaction_controller负责Access/LOS，scene_router验证入口，battle_controller暂存返回上下文。唯一RPG模型和数值未改。F13复用ground_room_template，继承26份tests/fixtures/f12_5档案，执行G01–G08。F12.5 VERIFIED，F13 READY未启动。
