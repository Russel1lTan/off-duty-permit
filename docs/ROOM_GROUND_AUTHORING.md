# 二维地面房间制作说明（F12.5 实际实现）

坐标是脚底世界坐标，1280×720；玩家半径12、速度260，四向/斜向等速。可走外框Rect2(24,428,1232,220)，安全Marker/锚点内缩16。实际物理接触边界内缩12；4px余量仅用于作者校验、出生/恢复，不每帧传送。

## 节点和唯一职责
World/Rooms/具体Room 均启用嵌套Y排序，玩家与物件同有效z0；物件内部不开Y排序，绘图保持整体。Background z=-10、GroundVisual z=-9，玩家Shadow z=-5，HUD仍CanvasLayer。家具根是底座前沿中心；Base/CollisionShape2D矩形只占地面，图形向上延伸且内部不透明。

ground_prop.gd只绘制/同步表现，不发奖励、不改库存。room_base.gd只查询几何/入口并绑定现有模型。scene_router先验证候选Marker及整个脚底，再替换房间。探索保存仍root6/schema5的scene_id/spawn_id；无原始x/y，旧入口ID完整保留。战斗临时return_context保留脚点/朝向；只在异常不安全时回同房间default，不重结算。

物理layer1=地面边界/实体，玩家layer2、mask1；交互LOS也查mask1（玩家不挡射线）。门只有画面和外置Access，无自动Area切图。E命令重验当前房间、有效实例、锚点、半径64、LOS；同距ID，8px保持。业务失败仍能看解释。

## 可编辑制作步骤
1. 复制 src/world/rooms/ground_room_template.tscn（无奖励/库存/敌人/新模型）。保持Y排序与坐标原点。
2. Background和GroundVisual分别编辑；更改地面外框时同步room.floor_rect、GroundVisual.floor_rect、Borders四形状。
3. 复制Table（独立家具）或Cabinet（贴墙家具）；position=底座前沿中心。footprint本地矩形与Base/CollisionShape2D尺寸/偏移必须一致。
4. Access是物件下的一个或多个Marker2D，放在合法玩家侧，不能放柜中；radius默认64。分配已有/授权interaction_id，业务逻辑仍交给世界命令。
5. Entrances保留default及配对门入口；模板另含default_safe/from_corridor。所有Marker离墙/障碍至少16，几何净通路至少64。
6. 将房间注册到唯一SceneRouter与保存白名单（F13所属改动），不在Player/Selector内按房间名分支。
7. room.debug_ground默认false，运行时显式开启可观察外框/底座/玩家圆/锚点/当前半径（GroundDebug）；发布默认关闭。Godot编辑器直接可见CollisionShape和Marker，可编辑脚点与几何。
8. tests/ground_walk.gd仅供测试，16px四邻网格、16px膨胀、4px线段校验；真实WASD走完整路线验证，不打包成玩家自动寻路。

## 实际三房间完整对象表
表内矩形为世界[x,y,w,h]；排序脚点由(x+w/2,y+h)得到。节点路径相对World/Rooms/<房间根>。每个交互节点的Access半径64，锚点保持可见提示而非NPC头部。所有有效入口均由F125-P07检查连通，F125-R06实际输入逐点开UI。证据：tests.log、visual/F125-<room>-*.png。

### tavern

入口：{'default': [110, 588], 'from_street': [1160, 584]}。默认先走开阔侧道/前排(y≈620)，再沿目标侧边走向Access；中央实体两侧均可绕行。

| 节点 / interaction_id | 底座 / 排序根 | Access | 既有事务/完成状态 |
|---|---|---|---|
| Barkeep / barkeep | [280, 444, 200, 28] / (380.0, 472) | [380, 500] | barkeep_key；source:barkeep_supplies:v1 / source:work_kit:v1；整理XP与休息原事务 |
| Toolbox / toolbox | [760, 554, 72, 26] / (796.0, 580) | [796, 616] | toolbox_crowbar；领取后外壳保留，显示已取/打开，不重发 |
| Cabinet / cabinet | [825, 446, 110, 32] / (880.0, 478) | [880, 510] | cabinet/form 原独立开柜与领取；领取后外壳保留，显示已取/打开，不重发 |
| Exit / exit | [1153, 428, 94, 0] / (1200.0, 428) | [1202, 475] | 配对门，沿用原go_*命令 |
| Table / 无 | [510, 540, 152, 36] / (586.0, 576) | 无 | 仅场景实体，无奖励 |

### street

入口：{'default': [180, 604], 'from_tavern': [140, 580], 'from_office': [910, 580]}。默认先走开阔侧道/前排(y≈620)，再沿目标侧边走向Access；中央实体两侧均可绕行。

| 节点 / interaction_id | 底座 / 排序根 | Access | 既有事务/完成状态 |
|---|---|---|---|
| to_tavern / to_tavern | [93, 428, 94, 0] / (140.0, 428) | [140, 480] | 配对门，沿用原go_*命令 |
| noticeboard / noticeboard | [380, 458, 124, 24] / (442.0, 482) | [442, 516] | noticeboard_sign；领取后外壳保留，显示已取/打开，不重发 |
| to_office / to_office | [863, 428, 94, 0] / (910.0, 428) | [910, 480] | 配对门，沿用原go_*命令 |
| gatekeeper / gatekeeper | [1022, 534, 32, 16] / (1038.0, 550) | [1020, 598] | permit / closed_sign 原放行事务；挂牌后solid=false，移除碰撞，保留已下班提示 |
| town_exit / town_exit | [1133, 428, 94, 0] / (1180.0, 428) | [1180, 475] | complete_game 原显式终局 |
| noticeboard_back / noticeboard_back | [514, 550, 56, 28] / (542.0, 578) | [542, 616] | street_firstaid_cache / street_observation；领取后外壳保留，显示已取/打开，不重发 |
| Barrels / 无 | [650, 548, 92, 34] / (696.0, 582) | 无 | 仅场景实体，无奖励 |

### office

入口：{'default': [110, 596], 'from_street': [110, 596]}。默认先走开阔侧道/前排(y≈620)，再沿目标侧边走向Access；中央实体两侧均可绕行。

| 节点 / interaction_id | 底座 / 排序根 | Access | 既有事务/完成状态 |
|---|---|---|---|
| to_street / to_street | [33, 428, 94, 0] / (80.0, 428) | [82, 468] | 配对门，沿用原go_*命令 |
| office_rules / office_rules | [642, 446, 104, 24] / (694.0, 470) | [694, 510] | HANDBOOK_SOURCE / office_bonus_hint |
| clerk / clerk | [170, 446, 320, 34] / (330.0, 480) | [330, 514] | issue_permit / office_bonus_hint |
| deadline_cabinet / deadline_cabinet | [1080, 446, 105, 50] / (1132.5, 496) | [1132, 528] | office_deadline；正常奖励/无奖演练 |
| old_clothes_chest / old_clothes_chest | [458, 558, 92, 26] / (504.0, 584) | [504, 616] | source:padded_coat:v1；领取后外壳保留，显示已取/打开，不重发 |
| supply_drawer / supply_drawer | [520, 446, 80, 30] / (560.0, 476) | [560, 510] | office_supply_drawer；领取后外壳保留，显示已取/打开，不重发 |
| status_supplies / status_supplies | [790, 450, 96, 30] / (838.0, 480) | [838, 512] | 原 STATUS_SOURCE（急救三用品各2）；领取后外壳保留，显示已取/打开，不重发 |
| FileTable / 无 | [680, 546, 144, 30] / (752.0, 576) | 无 | 仅场景实体，无奖励 |

## 与建议布局的明确调整
酒馆桌移至[510,540,152,36]，街道桶移至[650,548,92,34]，办事处桌[680,546,144,30]：保留独立前后绕行，给前排和后排路径留出空间。补回建议表未列的办事须知：底座[642,446,104,24]、Access(694,510)。没有删掉F10手册或F11补充说明。

## 旧测试迁移
scene_tests.walk_to中保留旧数值调用，明确映射到稳定目标ID，再走新版Access；不再把旧x解释为实际落点。F01初始150,514→110,588；固定y断言→四边真实碰撞/足圆合法；原开柜/取表/不重复、两主线、装备/XP/判定/Buff断言全部保留。navigation_tests沿原MarkerID检查；保存只改场景几何，不改业务期望。测试辅助初版斜线规划/折线驱动不一致已修为轴向航点；不放松生产碰撞。

## F13 使用与冻结
F13从通过后的F12.6C最终HEAD串行派生，仍继承F12.5地面契约，新增档案室资源/节点/注册即可；Player、Selector、通用地面安全、共享排序列入阶段A后的冻结核心。保留档案室四解法与可选纸蛾，新增G01–G08地面必测，当前本轮不创建archive。

## Exit Access 校准（用户试玩修正，2026-09-14）

门的Access必须放在可见门口前方的可站立地面，横向对齐门洞；不能拿Entrances出生点或前排通路代替。先以玩家脚底圈在门口的实际画面确认，再验证可达、LOS、E提示和切图。只通过可达性测试并不能证明视觉位置正确。门美术或布局改变时同步复查，不能机械照抄旧Y/固定偏移。

以用户场景修正为准：tavern Exit本地(2,47)/世界(1202,475)；street town_exit本地(0,47)/世界(1180,475)；office to_street本地(2,40)/世界(82,468)。street to_tavern(140,480)、to_office(910,480)本轮未变。以上为本批门图形的校准结果，不是所有未来门的通用常数。Entrances保持原安全出生点，与交互位置分别设计。

F13新增档案门及之后所有出口必须逐门交付“玩家走到Access的可见截图 + E交互/往返检查”；审核门洞与脚点关系，不仅查看Marker存在或测试PASS。原生测试航点以实际Access更新，避免在旧位置因半径64仍能触发而掩盖偏移。

## F12.6A 制作入口
已接入NPC/家具模板、房间创建/复制/候选目录发布，实际操作见CONTENT_TOOLS_USER_GUIDE.md。F13前还有B/C，不从F12.5直接启动。Exit Access校准规则及以上三房间原坐标保持。

## F12.6C 遭遇摆放与F13衔接

同一地面房间可由“遭遇”页放入encounter_actor.tscn；placement_id区分物理节点，encounter_id区分完成与奖励，不能把enemy_id当一次性身份。两个入口共享一个encounter时双方显式shared_encounter，否则发布校验拒绝。Access仍必须是合法二维脚点，不放到底座里；位置只在tscn。

战斗舞台是独立battle_arena.tscn表现树，不能直接加载整个探索房间带入出口/NPC。结束回探索按既有F12.5安全位置策略；保存继续仍回稳定入口，不承诺原像素。C的练习房间dev_combat_lab只在制作目录；不增加正式门，也不移动用户校准Exit Access。

F13直接继承C真实已验收HEAD。现行完整卡docs/branches/F13.md，继续保留G01–G08及工具CT01–CT08（docs/rpg_expansion/f12_6/F13_HANDOFF.md），本轮不创建档案室。
