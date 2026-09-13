# RPG 共享契约：状态、数据、数值与事件

版本：2.0。这里是项目自定义接口，不是 Godot 内置 API。首次实施时把概念映射到现有实现；已有等价结构优先复用，不创建第二套 GameState。

## C1. 事实源与模块边界

| 概念 | 唯一职责 | 接入分支 |
|---|---|---|
| ContentRegistry | 读取、验证只读内容；按稳定 ID 查询 | F08 |
| InventoryModel | `item_id -> owned_count`；保护装备/任务持有量 | F08，F09 扩展 |
| RewardService | 来源去重、掉落确定、XP/物品/世界完成状态一次提交 | F08 |
| CharacterState / StatCalculator | 持久 HP、基础/成长来源；计算有效属性和派生数值 | HP 在 F08，计算在 F09 |
| EquipmentService | 校验槽位和持有量，原子换装 | F09 |
| ProgressionService | XP 到等级、可用点、技能学习升级 | F10 |
| CheckService | 无副作用预览；确认时重新判定并执行一次性效果 | F11 |
| StatusService | 实例、时钟、修正来源、到期、解除与事件防重入 | F12 |
| BattleController | 战斗阶段、合法命令、动画请求、敌人行动和结束 | 复用 F06/F07 |
| SaveService | 版本验证、迁移、备份、稳定快照保存/加载 | 扩展现有服务 |

这些可以是普通对象、Resource 定义或现有模型中的小模块，不要求每项都变成一个 Autoload。每种状态只有一个可写持有者；对外返回快照/只读视图，不能把内部可变字典交给 UI 任意修改。

静态定义不含 `current_hp`、库存数量、装备者、技能剩余次数或 Buff 剩余期限。Godot Resource 会按路径缓存引用，不能把共享定义当每个实例的可变状态；本包默认对运行态单独建记录。[S3，见 SOURCE_NOTES]

## C2. 标识符与数值规范

- 用稳定小写英文 ID：`cool_tea`、`office_urge_cabinet`。显示名称可以改，ID 不随翻译、UI 文案或分支号变化。
- 遭遇来源 ID：`encounter:office_urge_cabinet:v1`。F08/F09/F10 更新不更换它，避免版本升级重复发奖。
- 总数量、XP、计数均为非负整数值；数量上限 1,000,000，XP 上限 1,000,000,000，用于防损坏数据，不是背包格子限制。
- 普通物品不设重量或格子上限。唯一任务物品上限 1。数量为 0 的条目删除。
- JSON 数值先检查数值类型、有限、无小数部分和范围，再转 int；`true`、`"2"`、`2.5`、负数量均拒绝。不要因解析结果为 `2.0` 就拒绝合法计数。[S4]
- 所有概率使用整数基点 `chance_bp`：0=不掉落，10000=必掉落。

## C3. 通用命令接口

只规定语义，不强制给现有类改名。F08 创建/更新 IMPLEMENTATION_MAP，后续修改同步调用者和测试。

```text
CommandResult = {
  ok: bool,
  code: String,
  message: String,
  changed: bool,
  consumes_turn: bool,
  events: Array[Dictionary]
}

get_item_count(item_id: String) -> int
preview_item_use(item_id: String, context: String) -> CommandResult
try_use_item(item_id: String, context: String, command_id: String) -> CommandResult
apply_reward_once(source_id: String, reward: Dictionary, resolution: Dictionary) -> CommandResult
try_equip(item_id: String, slot: String, command_id: String) -> CommandResult
try_unequip(slot: String, command_id: String) -> CommandResult
get_effective_stats() -> Dictionary
allocate_attribute(attribute_id: String, command_id: String) -> CommandResult
learn_or_upgrade_skill(skill_id: String, command_id: String) -> CommandResult
preview_check(check_id: String) -> Dictionary
try_resolve_check(check_id: String, command_id: String) -> CommandResult
apply_status(target_id: String, status_id: String, source_id: String) -> CommandResult
process_status_event(event: Dictionary) -> Array[Dictionary]
to_save_dict() -> Dictionary
load_from_dict(data: Dictionary) -> Error
```

常用错误码：`UNKNOWN_ID`、`INVALID_QUANTITY`、`NOT_OWNED`、`NO_EFFECT`、`WRONG_CONTEXT`、`WRONG_PHASE`、`ALREADY_APPLIED`、`INSUFFICIENT_POINTS`、`REQUIREMENT_NOT_MET`、`SLOT_MISMATCH`、`INVALID_SAVE`。给玩家显示中文原因，不把异常栈当提示。

装备/加点/购买确认面板在打开时生成一个 command_id；确认成功后关闭并等待输入释放，不在双击的第二个事件生成新购买。业务层保留有界的本会话命令去重记录；奖励则另用持久来源账本去重，不能混用。

预览绝不扣资源、掷骰、修改状态、发放奖励或递减 Buff。执行时重新验证。失败结果必须 `changed=false`、`consumes_turn=false`。成功战斗动作只提交一次；相同 `command_id` 只能返回已处理/拒绝，不能再次扣血。

## C4. 库存与装备所有权

`inventory[item_id]` 是总持有数量，**包括已装备的那一件**。

```text
available_count(item_id) = owned_count(item_id) - equipped_count(item_id)
```

装备记录 `weapon/outfit/trinket -> item_id 或空字符串`。换装只变槽位，不减库存；卸下同理。这样不会出现“一件衣服换穿十次就多十件”。可消耗操作必须检验可用数量；任务物品不能拿去装备。

没有出售/丢弃功能；未来需要时才加入。任务消耗由原任务事务允许，例如申请表换许可证、挂停业牌会移除物品；“任务物品禁止在背包通用使用”不等于“所有任务物品永不消耗”。

## C5. 道具定义与效果指令

默认扩展已有 JSON；若真实项目已经使用 typed Resource，就保持一种主存储方式，并提供相同字段与验证。不要并行维护 JSON 和 .tres 两套权威数据。

```json
{
  "id": "cool_tea",
  "name": "凉茶",
  "category": "food",
  "description": "温度已经下班，杯子还在值班。",
  "icon_id": "cup",
  "usable_contexts": ["exploration", "battle"],
  "target": "self",
  "consume_on_success": true,
  "unique": false,
  "effects": [{"op": "heal_flat", "amount": 8}]
}
```

分类：`food / consumable / quest / material / equipment`；未到 F09 不生成可穿装备，不显示假按钮。

F09装备默认在该item定义下加 `equipment={slot,modifiers:[{stat_id,add}]}`，不另复制一份数量/名字/效果。若现有项目用独立equipment表，则由item引用唯一装备定义，同一修正只在一个地方维护。

效果操作按分支开放：F08 `heal_flat`；F10 技能中的 `damage_scaled`；F12 `apply_status`、`remove_status_by_tag`，以及状态周期效果专用的 `damage_flat`。这是有限白名单，不接受脚本路径、任意表达式或 eval。

道具操作顺序：验证定义/数量/阶段 → 在副本上预演全部效果 → 判定至少一项真正生效 → 原子扣一件并提交效果 → 发 UI/表现事件。任意硬错误则全部不提交。满血纯治疗不可用；满血但可施加新增益的组合食品可用。已有同组食品冲突时整件道具不消耗，不能只吞掉治疗部分。

## C6. HP 与战斗输入

F08 起 HP 持久化，只有一个权威玩家 HP。战斗 UI 读取该值；敌人 HP 与技能本场剩余次数属于临时 BattleState。进入战斗不自动治疗。

默认新游戏 HP=24；失败返回探索 HP=1；本场实际用掉的物品不退回。不掉 XP、不丢装备，便于原型重试。老板提供无次数限制的免费休息：稳定探索中恢复满血，不给物品/XP，也不推进 Buff 时钟。

有效行动状态机：

```text
PLAYER_COMMAND -> RESOLVING_PLAYER ->（敌死：FINISHING）
  -> ENEMY_TURN -> RESOLVING_ENEMY ->（玩家死：FINISHING）
  -> 下一 PLAYER_COMMAND
FINISHING -> 原子结果处理 -> RESULT_UI -> EXPLORATION
```

先接受命令并锁定，再扣资源/解析结果，再驱动动画；不能靠动画回调重复扣资源。动画丢回调也要有超时恢复或明确失败出口。打开道具/技能子菜单处于 PLAYER_COMMAND 的模态子状态，禁止其他按钮穿透；取消回到原焦点，不产生回合。

死亡后立即阻止新行动和后续无效反击。战斗内不能换装、加点、升级技能、保存、切场景或手动新游戏。角色页允许只读查看；关闭回到原战斗。

## C7. 奖励事务与概率

```json
{
  "xp": 12,
  "drops": [
    {"item_id": "admin_staples", "min_qty": 2, "max_qty": 2, "chance_bp": 10000},
    {"item_id": "cool_tea", "min_qty": 1, "max_qty": 1, "chance_bp": 10000},
    {"item_id": "sandwich", "min_qty": 1, "max_qty": 1, "chance_bp": 2500}
  ]
}
```

同一个 `source_id` 在同一条存档时间线上最多应用一次。去重键不是 UI 按钮 ID，也不是场景实例 ID。掉落、XP、遭遇已解决、奖励账本一起校验和提交；所有显示用已经确定的 RewardReceipt，不能关闭结果页时再次掷骰。

每个新游戏保存一个范围受控的 `run_seed`。奖励用 `run_seed + 稳定遭遇 ID + loot规则版本` 经显式稳定算法生成独立种子，不能使用进程相关 hash、帧数、现实时间或当前全局战斗 RNG 状态。F08 记录算法并给固定向量测试；相同存档、同一遭遇结果不受之前打开菜单次数影响。测试可注入固定 roll 序列。

- 掷出整数 r∈[0,9999]，`r < chance_bp` 成功；概率 0/10000 可直接判定。
- 掉落行先独立决定，再按 `item_id` 合并数量；数量区间包含两端。
- 重复结算返回 `ALREADY_APPLIED`，不重新掷骰。
- 切场景、关闭结果、存档恢复不重发。失败与练习战斗不给奖励。
- 读回战前旧存档，整个时间线回退，之后再次获得奖励是正常单机读档行为；不声称做了跨存档反作弊。
- F08 以前已解决的旧遭遇标为 `legacy_settled`，不自动补发从未存在的奖励，也不清除完成状态。

F11为遭遇增加可选 `victory_resolution={kind:"objective",objective_id,method_id}` 接口：此模式把胜利委托给同一目标事务，不再另外发敌人默认奖励。combat方法只能在匹配的真实战斗FINISHING胜利上下文使用；UI不能通过直接指定method="combat"伪造胜利。数据验证拒绝同时配置互相独立的objective奖和encounter奖。无绑定的旧催办柜照旧按遭遇奖励结算。F11做接口与fixture验证，F13用于猎犬四解法。

奖励来源有限，不需要数据库或事件溯源系统。存档只存必要的来源 ID、已发收据/解决状态；不要无限记录每次按键。

## C8. 属性计算（F09 生效）

持久基础值 `base_attributes={body:2,wits:2,will:2}`；升级分配单独记录。有效属性逐项：

```text
effective = clamp(base + allocated + passive_add + equipment_add + status_add, 0, 99)
max_hp = max(1, 16 + 4 * body + flat_max_hp)
attack_power = max(1, 4 + body + flat_attack)
skill_power = max(1, 6 + will + flat_skill)
defense = max(0, floor(wits / 2) - 1 + flat_defense)
physical_damage = max(1, raw_physical - target.defense)
special_damage = max(1, raw_special - target.defense)
```

无暴击、命中、闪避、百分比修正或元素。状态周期扣血是独立固定真实伤害，不经 defense；治疗不受 defense。所有伤害/治疗之后 HP 限制在 `[0,max_hp]`。

无装备、无分配、无被动、无状态时得到 `24 / 6 / 8 / 0`（HP/攻击/技能/防御）。这是 F09 起的目标基线，**不是断言 F07 的特殊技能伤害已经是 8**。若变更影响原战斗平衡，记录为本轮明确规则变更并回归，不强行让旧硬编码断言通过。

最大 HP 增加不自动治疗；降低时 `current_hp=min(current_hp,new_max_hp)`。升级、换装、Buff 获得或到期都使用同一规则，防止反复穿脱无限回血。属性页显示每种来源和最终值，不只显示一个无法解释的总数。

修正 `stat_id` 白名单为 body/wits/will/max_hp/attack_power/skill_power/defense；前三项先累加到有效属性，后四项分别累加成公式的 flat_max_hp/flat_attack/flat_skill/flat_defense。敌人直接使用模板给定HP/攻击/防御及适用修正，不套玩家16+4×body公式。

修正记录结构为 `{source_id, stat_id, add}`；F09 用固定加法与固定顺序已足够，F12 复用。不实现百分比乘法栈或通用依赖图。

## C9. XP、等级、技能点（F10 生效）

等级是满足累计门槛的最高等级。`xp_total` 不因加点或学习减少。

```text
thresholds = [0, 12, 32, 62, 102]
level = count(threshold <= xp_total)，上限 5
attribute_points_earned = level - 1
skill_points_earned = level - 1
attribute_points_available = earned - sum(allocated_attributes)
skill_points_available = earned - sum(每项已购买技能等级的价格)
```

“据理力争”默认拥有第 1 级，该一级免费，不能再扣 1 点；其第 2/3 级各 1 点。“重重盖章”“仔细核对”和 F13 新技能，学第 1 级及每次升级各 1 点。任何点数不足、等级不够、重复点击、满级请求都是无副作用失败。F08–F13内既有技能价格不变；未来更改价格时必须迁移已购买等级的记账，不能直接重算导致旧角色突然超支。

技能定义另支持可选 `unlock_flag`（空字符串=无额外发现要求）。它只查询ContentRegistry注册的已知内容旗标；F10实现并用测试验证，F13附录技能会使用。旗标保存在唯一 `rpg.content_flags`，通过受限交互事务设置，不执行任意条件代码。

技能已知等级存 `skill_id -> rank`；剩余每战次数不写进持久技能定义。主动技能每场限 1 次，打开菜单不消耗，确认有效行动才扣次数。不做 MP 和战外技能攻击。

技能参数见 CONTENT_CATALOG 与 F10。被动技能只通过数值来源生效，不在行动栏出现。战斗外可学习/升级；战斗中只读。

## C10. 判定（F11 生效）

```json
{
  "id": "street_observation",
  "attribute": "wits",
  "threshold": 3,
  "resolution_id": "objective:street_firstaid_cache:v1",
  "success_text": "你在告示牌背面发现了一个急救包。",
  "failure_text": "你只看见另一张告示。也许可以仔细翻找。"
}
```

显示 `[机敏 3｜当前 2，还差 1]`。同一目标替代操作可叫“仔细翻找（无需属性）”，与判定共享 `resolution_id` 和相同奖励。选项显示与真正执行都调用同一套 CheckService，但执行必须重新查询状态。

失败不扣资源、不发奖励、不设永久失败；提高属性后可再试。成功后重复互动只给完成文本。原五件主线物品与两条终局路线不增加新的硬性属性门槛。

## C11. Buff/Debuff（F12 生效）

### 两类持久性

- `owner_turns`：战斗内状态，战斗结束全部移除，不写入探索存档。
- `encounters`：玩家持久增益，剩余完成遭遇次数≥1；作用于探索与战斗，稳定探索可保存。

每个状态实例有独立 `instance_id`、`definition_id`、`source_id`、`remaining`、`generation`。定义只读。实例ID在当前运行态唯一；加载后生成器从已存在ID之后继续，不能覆盖恢复中的实例。相同状态刷新用 `max(旧remaining,新duration)`，不叠加强度；仅当期限实际延长才生成新 generation，否则 NO_EFFECT。不同来源同一个定义也只有一份有效强度。

食品 `exclusive_group="meal"` 同时最多一个；已有同组效果时新食品整体不可用，说明原因。非食品道具、技能和敌人施加的同一状态按上述有实际延长才刷新的规则处理；食品被meal互斥规则阻止，不能借刷新叠层。持久食品不提供解除后返还物品。

### 角色回合的精确顺序

1. 角色回合开始：增加该角色的 `turn_serial`；固定本回合开始时已有的 `(instance_id,generation)` 集合。
2. 对该集合执行一次 `owner_turn_start` 周期扣血/回血，按稳定实例顺序；每个效果后检查死亡，死亡则立即结束战斗，不执行其他行动。
3. 存活者选择/执行行动；新获得效果立即生效。
4. 角色回合结束：只递减第 1 步集合中、generation 未改变的 `owner_turns` 状态。归零即移除并重新计算属性。
5. 进入另一角色回合。

因此，玩家在自己回合中获得“后续 2 个自身完整回合”的状态，当回合结束不立刻损失一次；敌人在自己的回合开始前已被施加状态，则当轮正常计算一次。刷新改变 generation，本回合不扣刷新后的新期限。UI 必须使用“剩余 X 个自身完整回合”，不能含糊写“2 秒”。

事件 ID 使用 `battle_id / actor_id / turn_serial / phase` 去重；动画重复回调不能再次扣 Buff 或再次触发 DOT。不能放在 `_process(delta)` 里倒计时。

### 遭遇次数的结算

进入战斗时登记已有 `encounters` 实例；战斗中新增的持久实例也加入本场参与集合。胜利/失败/练习战结束时，先按它们的当前剩余值各减 1，一场最多一次。已取消的开战对话、单纯换场景、读档、休息不扣次数。

战斗结束顺序：锁定结果 → 清理回合状态与扣持久次数 → 重新计算并处理 HP（失败最终 HP=1）→ 一次性胜利奖励/XP/等级刷新 → 结果 UI → 探索。练习和失败无奖励，但仍消耗实际用品和参与增益次数。

状态周期伤害造成的死亡必须走同一个胜负与奖励通道。敌人已死不能再反击。遇到测试构造的双方同时死亡，默认按玩家失败处理，不发胜利奖励。

## C12. UI 与数据驱动边界

F07 图形布局保留：上方场景、双方角色与血条、下方图标操作和右侧动作说明。主按钮变为“普通攻击 / 技能 / 道具”；技能/道具打开子面板，不能重新退回大段纯文字战斗。

探索 I 打开背包；C 打开人物页；K 在 F10 后打开技能页。若已存在冲突映射，采用现行映射并更新屏幕提示和 README。Esc 逐层关闭最上层面板，不同时关闭多个窗口或触发退出。

面板有类别、图标、数量、说明和具体不可用原因；鼠标与键盘都可操作。焦点按 item/skill ID 保持，不按列表旧索引保持。数量归零后选下一个可用条目，空列表显示明确文本并可返回。

F09 装备比较显示穿脱后的差值；F10 显示剩余 XP、属性/技能点与下一级技能效果；F12 显示状态图标、正负标签、效果与剩余单位。

内容新增原则：已支持的 heal/damage/modifier/status/check 操作可纯数据扩展；真正新增机制可以在明确授权分支增加一种受测 handler。禁止 `if item_id == 某瓶药` 这类散落特例，也禁止为了支持所有想象中的机制制造通用脚本语言。
