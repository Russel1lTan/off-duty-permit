# F08 Codex 完整启动 Prompt

先把整个开发包放在项目根目录，保持docs子目录。复制下方整个文本块到该项目的Codex会话。只启动F08，不会自动连续开发后面的分支。

```text
现在正式执行 F08：道具、背包、食品药水与敌人奖励。

在当前《下班许可证》Godot工程根目录工作。先读取AGENTS.md、CODEX_RPG_EXPANSION_F08_F13.md、docs/PROJECT_STATE.md、docs/DECISIONS.md、docs/NEXT_BRANCH.md、真实当前分支记录与最近测试报告；再完整读取docs/rpg_expansion/branches/F08.md、docs/rpg_expansion/CONTRACTS.md、docs/rpg_expansion/SAVE_MIGRATIONS.md、docs/rpg_expansion/CONTENT_CATALOG.md和docs/rpg_expansion/QA_RULES.md。按需读取现有CODEX_RPG_MASTER_PLAN.md，不重新初始化F01工程。

首先核对真实F07状态，不把聊天中的b95831a当成已经验证的本地HEAD。比较并合并docs/rpg_expansion/AGENTS_ADDENDUM.md到根AGENTS.md及总规划入口，保留原规则。原“F08探索/战斗人物视觉统一”的未执行候选卡归档为SUPERSEDED，改按本包RPG扩展路线；已存在的实际历史和用户project.godot改动绝不能覆盖。建立IMPLEMENTATION_MAP和真实旧存档测试夹具。

本轮只交付一个完整功能分支。若本地已有当前分支未完成，续做它；若前置F07尚有必测失败/阻塞，先修复和验收，不跳过。前置通过后从其实际最新可继承HEAD创建或恢复 `feature/f08-items-inventory-loot`，不从空main开始，不重写旧分支，不自动push或merge。

核心交付：
完成整数库存、原五件任务物品兼容、食品/药水与材料分类、老板一次性补给/免费休息、探索和战斗同库存使用、催办柜固定/概率掉落、奖励摘要、唯一累计XP与HP持久化。移除F07每战免费茶；有效使用才消耗物品和回合，取消/无效请求不消耗。胜利的物品、XP、完成状态、账本同事务，旧已胜档legacy_settled不补奖。不要实现F09装备或F10升级。

先读实际源码、存档格式和测试入口，将规格中的建议路径/接口映射到现有实现；已有等价组件复用，不复制第二套库存、人物、战斗、奖励或保存系统。这里的文件名和旧报告不是已经审核的代码事实。

我使用Astra low和Godot。分支内自主完成设计细节、实现、局部失败用例、集成、统一验收、修复、重测和出包，不询问我的常规意见，不在写完一个脚本或UI后等待确认，不以只输出计划结束。不要越权修改全局设置、切模型/引擎或覆盖我的未提交更改。外部权限/工具阻塞无法解除时，保留检查点并如实记录受阻项，不伪造完成。

必须落实当轮卡里的每一个测试ID及历史回归。分别执行并记录：内容/静态、引擎导入、逻辑、真实场景与输入、960×540/1280×720/1920×1080真实画面、旧档迁移、跨进程保存恢复、Windows导出和最终EXE真实流程。截图存在不等于可见控件正确；没有人类试玩就保持human_playtest=NOT_RUN。不得复制前轮测试数量、删除断言或把未执行项记PASS。

实现中持续更新docs/branches/F08.md和docs/PROJECT_STATE.md检查点。最终更新docs/DECISIONS.md、docs/test_reports/F08.md、IMPLEMENTATION_MAP、README及docs/NEXT_BRANCH.md。测试报告注明真实tested_code_commit、工作树/配置差异、日志截图、导出包路径和哈希。

全部必测通过后才标VERIFIED；否则保留IMPLEMENTED_UNVERIFIED/BLOCKED并让NEXT指回当前修复。准备F09完整任务卡；只有本轮必测通过且真实基线安全时设READY，不自动启动。

现在直接开始实际开发。结束只统一汇报：交付玩法与入口、实际运行/包路径、按类别的测试证据、未运行/已知问题、真实Git状态和下一分支状态。
```

完整规格：[../branches/F08.md](../branches/F08.md)。此Prompt是执行入口，不能代替读取完整卡与共享契约。
