# 默认范围结束后的状态

当前 F05 完成后不自动启动任何新功能分支。F06 状态：OPTIONAL_NOT_AUTHORIZED。
F06 战斗、新地图、商店、职业或装备系统均未授权。

本轮发布基线：feature/f05-playable-release，受测实现 ecfdcf84580f55ce52e2f2f6e8016f6223144190；最后交接提交仅文档。
交付目录 builds/F05，压缩包 builds/OffDutyPermit-Windows-F05.zip；测试报告 docs/test_reports/F05.md。
后续如需修复玩家反馈，应先读取 AGENTS、PROJECT_STATE、最新报告、实际 Git 状态并明确问题，在当前已验收基线上修复；不要重建。
若用户明确要求新功能，再准备新的完整任务卡；仅“下一步”不应被解释为已授权可选战斗。

保留限制：人工试玩 NOT_RUN；10–20 分钟设计时长未人工计时。当前未代码签名；未测试所有 Windows/显卡组合，不承诺断电绝对原子存档。
用户原 project.godot 修改仍未提交，SHA256 F1DFDDC9007150DBA10BC99F9B79254F676F2F07F1D62027FAA5850F92151503；任何后续修改应保护此差异。
