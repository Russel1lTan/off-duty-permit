# 初始内容与数值目录

所有名称、台词和数值都是本项目的可执行默认值，不复制原作资产。ID 若与实际仓库已有同义稳定 ID 冲突，以显式映射解决，不把旧存档 ID 静默更名。

## D1. 旧任务道具必须保留

| ID | 名称 | 通用背包使用 | 任务消耗 |
|---|---|---|---|
| cabinet_key | 柜子钥匙 | 不可用，显示开柜用途 | 不消耗 |
| crowbar | 撬棍 | 不可用，显示开柜用途 | 不消耗 |
| blank_form | 空白申请表 | 不可当食品或装备 | 办证时消耗 |
| stamped_permit | 盖章许可证 | 不可当食品或装备 | 出示后保留 |
| closed_sign | 今日停业牌 | 不可当食品或装备 | 挂出时移出库存 |

五者 unique=true、最多 1 件；同一一次性来源不能重发。

## D2. F08 新道具与来源

| ID | 名称/类别 | 实际效果 | 使用范围 | 唯一来源/数量 |
|---|---|---|---|---|
| cool_tea | 凉茶 / food | heal_flat 8 | 探索与战斗 | 老板补给×2；催办柜必掉×1 |
| healing_tonic | 简易药水 / consumable | heal_flat 12 | 探索与战斗 | 老板补给×1 |
| sandwich | 便宜三明治 / food | heal_flat 12 | 仅探索；战斗解释“需要坐下来吃” | 老板补给×1；柜子 25% 掉×1 |
| admin_staples | 行政订书钉 / material | 无主动效果，收藏/说明用途 | 不可使用 | 催办柜必掉×2 |

老板新选项“领一份外出补给”，来源 `source:barkeep_supplies:v1`，整份只给一次；重复显示“这一份已经领走了”。旁边有不发物品的“歇一会儿”免费恢复 HP 选项。

material 分类只是可展示的物品类型，不意味着实现合成或交易；说明明确“当前没有合成用途”，不能显示假的制作按钮。

催办柜奖励：来源 `encounter:office_urge_cabinet:v1`，XP=12。物品/概率见 CONTRACTS C7。每个新的正常游戏可获得一次，旧已完成存档不自动补发。

## D3. F09 装备

| ID | 名称 | 槽位 | 加法修正 | 来源 |
|---|---|---|---|---|
| rubber_stamp | 橡皮公章 | weapon | attack_power +2 | 老板“领旧工作装备” |
| work_apron | 工作围裙 | outfit | defense +1 | 同上 |
| reading_glasses | 老花镜 | trinket | wits +1 | 同上 |
| padded_coat | 加厚外套 | outfit | max_hp +4 | 办事处侧面的旧衣箱 |

前 3 件来源共用 `source:work_kit:v1`，只给一次；旧衣箱 `source:padded_coat:v1`。这些来源不依赖战斗胜利。

装备不需要 instance UUID：同模板没有随机属性，库存计数即可。每槽只能一件，拥有多件也只有该槽的一件生效。图像使用公章、围裙、眼镜、外套轮廓；没有制作自定义人物纸娃娃的要求。

## D4. F10 经验来源

| source_id | 触发 | XP | 是否强制战斗 |
|---|---|---:|---|
| encounter:office_urge_cabinet:v1 | 原催办柜胜利，F08 已定义 | 12 | 是，但整个遭遇可跳过 |
| objective:read_handbook:v1 | 办事处阅读完整简短工作手册 | 12 | 否 |
| objective:organize_supplies:v1 | 老板交互中协助整理一次补给箱 | 8 | 否 |
| milestone:gate_resolved:v1 | 首次成功办证放行或挂牌放行 | 12 | 否 |

三条非战斗来源合计 32 XP，可到等级 3。加催办柜为 44 XP，仍为等级 3。重复读手册、整理或另一种放行方法不能再次给经验。

手册通过真实交互展示至少两句有意义的内容，不是按一次看不见的后台赠送。整理用一次简短交互解决，不增加小游戏系统。F10 以前已经完成 gate_resolved 的旧档标记此旧目标已结算，不补发 XP；新手册和新整理仍可完成。

F10 为练习新技能开放催办柜的“演练副本”：只出现在原遭遇已解决后，清楚写“演练，无战利品与经验”。使用原敌人表现和数据；伤害、耗药、失败处理与状态次数都真实生效，不清除原完成状态，不恢复补给。不加入无限成长刷怪。

## D5. F10 技能

| ID | 名称 | 类型 | rank 1 / 2 / 3 效果 | 解锁等级 | 每级价格 |
|---|---|---|---|---|---|
| reasoned_appeal | 据理力争 | special 主动 | raw=skill_power + 0 / 3 / 6，减防御 | 默认1级；升2需角色2级，升3需角色3级 | 初始1免费，之后每级1技能点 |
| heavy_stamp | 重重盖章 | physical 主动 | raw=attack_power + 4 / 6 / 8，减防御 | 学1需角色2级；升2需3级；升3需4级 | 每级1技能点 |
| careful_review | 仔细核对 | 被动 | wits +1 / +2 / +3 | 学1需角色2级；升2需3级；升3需4级 | 每级1技能点 |

主动技能每场限用一次，满级也不额外增加次数。没有冷却/MP；使用不同已学主动技能时各用自己的计数。技能升级数值必须同时显示在说明和实际伤害中。

```json
{
  "id": "heavy_stamp",
  "name": "重重盖章",
  "kind": "active",
  "damage_type": "physical",
  "scale_stat": "attack_power",
  "rank_offsets": [4, 6, 8],
  "rank_required_levels": [2, 3, 4],
  "rank_point_costs": [1, 1, 1],
  "uses_per_battle": 1,
  "target": "enemy",
  "icon_id": "stamp"
}
```

## D6. F11 判定目标

| check_id | 地点/互动 | 属性要求 | 不足解释/替代方案 | 共享结算 ID 与奖励 |
|---|---|---|---|---|
| office_box_force | 办事处卡住的补给抽屉 | body≥3 | “你只掰弯了自己的姿势”；持 crowbar 可撬开 | objective:office_supply_drawer:v1；凉茶×1 |
| street_observation | 街道告示牌背面 | wits≥3 | “只发现另一张告示”；仔细翻找无需属性 | objective:street_firstaid_cache:v1；简易药水×1 |
| clerk_persuasion | 办事员的多余说明 | will≥3 | “他要求你先把理由编号”；读旁边说明板无需属性 | objective:clerk_bonus_hint:v1；线索已知，XP=4 |

三项是原主线以外的可选互动，不把原办证/停业路线改为强制检定。读说明板与说服同奖，只给一次。F11 新增 4 XP 后全部原内容经验上限为 48，而不是 44；F13 总预算按此计算。

## D7. F12 状态定义

| status_id | 名称 | 类型/期限 | 效果 | 来源/解除 |
|---|---|---|---|---|
| fired_up | 振作 | beneficial，owner_turns=2 | attack_power +2 | 鼓劲药水；到期/战斗结束 |
| bureaucracy | 被流程压住 | harmful，owner_turns=2 | will -1 | 催办柜每第2、4、6…次敌方行动的附加效果 |
| paper_cut | 纸割伤 | harmful，owner_turns=2 | 自身回合开始真实伤害3 | F12 同一敌人的演练变体第1次行动附加；绷带 |
| clear_head | 头脑清醒 | beneficial，encounters=2，meal组 | wits +2 | 薄荷茶，探索和战斗可用 |

普通催办柜每次攻击仍使用已有动作与伤害数据；F12 增加上述限定状态附加，不增加第二个敌人或新 AI 系统。演练变体仅以参数切换触发纸割伤，仍用相同 BattleController。

F12 新道具：`pep_tonic` 鼓劲药水（战斗、apply_status fired_up）、`mint_tea` 薄荷茶（探索/战斗、apply_status clear_head）、`clean_bandage` 干净绷带（战斗、remove_status_by_tag harmful）。均一次成功消耗 1，无可移除状态时绷带不可用。

一次性来源 `source:status_supplies:v1`：办事处急救小架，可得鼓劲药水×2、薄荷茶×2、绷带×2。不会因退出重启再发。F12 不给旧已用食品追溯加 Buff。

状态数值和期限可由数据配置；此分支不做免疫、抗性、驱散概率、光环、反伤和跳过回合。

## D8. F13 档案室内容

新增场景 `archive`，接办事处右侧独立入口，不移动原催办柜导致失去可达性。新 NPC `archivist`“档案管理员”；支线 `archive_overtime`“把昨天归还给昨天”。

新内容上限与记录：

| 类别/ID | 内容与数据 |
|---|---|
| quest item `overtime_record` | 加班记录单；第6件任务物品，交给管理员时消耗 |
| food `cinnamon_biscuit` | 桂皮饼干；探索/战斗；heal_flat 4 + apply_status margin_notes；meal组 |
| consumable `small_restorative` | 小瓶恢复剂；探索/战斗；heal_flat 6 |
| equipment `carbon_blade` | 复写纸裁刀；weapon；attack_power +3；同现有加法操作 |
| skill `appendix_strike` | 附录打击；physical；attack_power +3/5/7；等级2/3/4，价格1/1/1，每战1次；unlock_flag=appendix_read |
| status `margin_notes` | 页边注释；beneficial，encounters=1，meal组，defense +2 |
| enemy `staple_hound` | 订书猎犬；HP40、raw physical8、defense1；普通攻击，掉/和平同奖 XP20+记录单 |
| enemy `paper_moth` | 纸蛾；HP32、raw physical7、defense0；每第2次附加 bureaucracy；XP12+恢复剂×1 |

**两个遭遇分别发生，仍然每场只有一个敌人。**

记录单目标有三种共享结果：体魄4搬开猎犬守着的抽屉、意志4说服猎犬“你其实是文具”、或战斗胜利；共用 `objective:archive_record:v1`，只给记录单×1与XP20一次。不能先说服拿奖再战斗拿第二次。

为保证任何加点路线都能无战斗完成，还有“持 crowbar 静悄悄卸下抽屉”的物品替代，奖励完全相同；原主线不要求完成此支线。

纸蛾是独立可选遭遇，`encounter:archive_paper_moth:v1`，可完全绕开。

场景一次性补给来源 `source:archive_snack:v1` 给饼干×1、恢复剂×1。登记桌短阅读通过既有受限事务设置 `appendix_read=true`，解锁新技能在技能页的可学习状态（仍需角色等级与技能点），不直接赠送已学等级。

交回记录单完成支线：`objective:archive_overtime_complete:v1`，XP22、复写纸裁刀×1；22 不等于重复给记录单目标的20。原全内容48 + 新目标20 + 纸蛾12 + 交付22 = 102 XP，刚好可到5级。完全非战斗仍能完成两条主线和档案室支线，但不承诺获得所有可选战斗经验。

新增 `archive_detail_check`，机敏≥4可直接发现饼干盒；无属性的“翻看桌下”也可取得，二者共用 source:archive_snack:v1。这是数据驱动判定的扩展示范。

这张表是上限，不需要为了凑数量新增商店、制作、队友、元素或随机词条。
