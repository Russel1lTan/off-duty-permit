# F12 · READY，未启动

F11已VERIFIED，下一轮只执行F12：Buff、Debuff与统一状态效果。
从当前feature/f11-attribute-checks最终真实HEAD串行派生feature/f12-buffs-effects。受测代码947bbfdca7218944a4891735edd7be10f7401349，之后仅文档/夹具；启动时核对实际Git。

完整任务卡：[branches/F12.md](branches/F12.md)，包含真实接口映射、D7四种状态/三种道具、严格时钟、迁移与28项必测。
启动文本：[F12_PROMPT](rpg_expansion/prompts/F12_PROMPT.md)。共享规则：[CONTRACTS](rpg_expansion/CONTRACTS.md)、[CONTENT_CATALOG](rpg_expansion/CONTENT_CATALOG.md)、[SAVE_MIGRATIONS](rpg_expansion/SAVE_MIGRATIONS.md)、[QA_RULES](rpg_expansion/QA_RULES.md)。

- 实际状态唯一持有者GameStateModel；get_effective_stats由StatCalculator合并来源，F12把状态接第五个参数，F11判定自然读取最新值。
- BattleState player/enemy/waiting/finished边界接自身回合开始/结束事件；不用表现倒计时算Buff，不由UI改remaining。
- 同一效果刷新max而非叠强度；食品meal互斥整件拒绝；有效组合效果才耗道具，周期死亡复用同一结果通道。
- settle_battle包含独立奖/绑定目标/演练，F12统一在结算前清回合状态、扣参与的encounters次数，一场一次；失败最终HP1。
- 当前根5/schema4；F12根6/schema5。只持久化encounters状态；13份真实F11旧档tests/fixtures/f11，源提交与哈希见PROVENANCE。
- D7状态补给架接原办事处空位，不覆盖抽屉x320、须知板455、旧衣箱610、办事员825或催办柜1145。

前置证据：[F11报告](test_reports/F11.md)，37阶段1507/0、GPU1687/0、最终包四阶段、13份夹具。
最终Windows路径 builds/F11/OffDutyPermit.exe；ZIP builds/OffDutyPermit-Windows-F11.zip。
复制确切提交验收时记得将原artifacts/templates两份4.6.1模板带入副本；git archive不会包含忽略目录。不能静默升级或改全局模板。
核对用户project.godot和两份未跟踪原规划，不覆盖，不push/merge；本轮未开始F12，不提前新增F13档案室。
