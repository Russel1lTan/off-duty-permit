# 项目状态

```yaml
project_id: off_duty_permit
plan_version: "1.0"
project_root: D:/Game/Godot Games/MatchstickRPG
engine_version: 4.6.1.stable.official.14d19694e
engine_path: D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe
os: Windows
renderer: Compatibility / OpenGL 3.3 / NVIDIA GeForce RTX 5070 Ti Laptop GPU
current_feature: F04
feature_status: VERIFIED
actual_git_branch: feature/f04-save-and-resume
branch_base_commit: 981fff295abc195131cbf3f2274f5fbf566dcdce
last_verified_feature: F04
tested_code_commit: 6fc67ec3b80ef9968e0a010ae0ad184fe30e816d
visual_status: PASS_VIEWPORT_OBSERVED
human_playtest_status: NOT_RUN
export_status: NOT_APPLICABLE
export_templates: matching 4.6.1.stable not found during F01; not rechecked in F04
release_status: NOT_READY
next_feature: F05
next_status: READY
```

已实现 F01–F03 三房间、三 NPC、钥匙/撬棍取表、办证或挂牌两条结尾；F04 新增标题新游戏/继续/退出，Esc 暂停/保存/返回标题，单槽版本 1 JSON，临时写验证与上一有效备份，跨进程恢复全部状态并继续通关。新游戏保留旧存档直至手动保存；读档落在保存房间的稳定入口。没有自动存档。

F04 检查点：
1. 从 F03 最终 HEAD 创建分支，原 F03 四阶段复测通过；用户配置哈希未变。
2. 记录缺少快照接口的失败，完成模型验证、SaveService、事务式恢复和原生菜单。
3. 首次集成 595 PASS / 50 FAIL：发现 JSON 数字类型及错误版本比较顺序问题。规范化数量和版本检查，测试预期同样按模型契约规范化；恢复与故障检查通过。
4. 六个检查点跨独立进程保存退出/继续通关通过，补充真实备份继续、错误提示、保存限制和三档菜单图形测试。
5. 图形发现禁用继续按钮对比度低，提交修复 6fc67ec，再完整验收：651 自动、696 GPU；全部 17 verify 阶段退出 0。最终纯提交副本也全部通过。
6. 更新交接并准备 F05 完整卡；保留 F04，不提前启动 F05。

Git：用户原 project.godot 编辑器规范化差异原样保留、未提交，备份 artifacts/F04-user-project.godot。
SHA256 F1DFDDC9007150DBA10BC99F9B79254F676F2F07F1D62027FAA5850F92151503。
本轮无需修改主场景配置，源码均提交。工作区仅该已知用户配置差异；最终代码独立副本也验收通过，下一轮有安全真实基线。F01–F03 分支不动，无推送、无合并 main。

最新报告 docs/test_reports/F04.md，证据 artifacts/F04/。测试通过注入唯一 res://artifacts/F04/ 子目录隔离存档；未写正式 user://save 槽，未自动清理玩家文件。普通主场景冒烟只读检查正式槽。
无已知 F04 必测缺项。人工试玩未执行；字体仅本机回退，音效与 Windows 分发包属于 F05。F06 未授权。
环境：沙箱辅助进程有 setup refresh 错误，本地命令通过宿主审批执行；Git 仅命令级 safe.directory，不改全局配置。

恢复：读取 AGENTS、此文件、NEXT_BRANCH、F04/F05 卡和 F04 报告。核对实际 HEAD 包含 tested_code_commit，保护用户配置及任何新增改动。下一轮才从 F04 最终实际 HEAD 创建 F05；已有未完 F05 则续做。
