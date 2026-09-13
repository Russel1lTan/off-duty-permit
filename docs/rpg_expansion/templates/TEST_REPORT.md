# Fxx 测试报告模板（不是已运行报告）

复制到实际 `docs/test_reports/Fxx.md`，把每项值替换为本轮真实证据。无执行数据保持NOT_RUN；这里没有游戏测试已通过的声明。

## 执行环境与版本

| 字段 | 初始状态 |
|---|---|
| feature | 记录实际当前Fxx |
| feature_status | IMPLEMENTED_UNVERIFIED |
| actual_branch / base_commit / tested_code_commit | UNVERIFIED |
| engine_version / template_version / renderer | UNVERIFIED |
| original_user_diff | 未检查，不能写工作区干净 |
| implementation_worktree / config_sha256 / patch_sha256 | UNVERIFIED |
| content_schema / save_root_version / rpg_schema_version | UNVERIFIED |
| package_path / sha256 | NOT_BUILT |
| human_playtest | NOT_RUN |

## 本分支逐项验收

从当前规格复制每个测试ID，每行填：前置夹具、执行命令/路线、预期、实际、PASS/FAIL/NOT_RUN/BLOCKED、日志/截图路径。禁止只保留一行“所有测试通过”。

## 分层汇总

| 层级 | 状态 | 真实数量/命令/证据 |
|---|---|---|
| 内容与静态 | NOT_RUN | 尚无执行证据 |
| 引擎导入/冒烟 | NOT_RUN | 尚无执行证据 |
| 纯逻辑 | NOT_RUN | 尚无执行证据 |
| 场景与真实输入 | NOT_RUN | 尚无执行证据 |
| 可见画面三档 | NOT_RUN | 尚无执行证据 |
| 前版迁移/损坏回滚 | NOT_RUN | 尚无执行证据 |
| 跨进程继续 | NOT_RUN | 尚无执行证据 |
| Windows导出 | NOT_RUN | 尚无执行证据 |
| 实际EXE闭环 | NOT_RUN | 尚无执行证据 |
| 人类试玩 | NOT_RUN | 自动化不能代填PASS |

## 回归、失败与限制

记录F01–F07和已完成扩展的回归结果。失败写首个最小复现、根因、修复提交、重测证据；保留未执行原因。代码/配置变化后如未重新验证，旧测试不覆盖新版本。

## 最终结论与交接

所有必测均有证据才VERIFIED。存在外部阻塞明确最小恢复动作；没有安全真实基线则后续不READY。写实际用户试玩入口、操作变化、旧档注意事项、next feature以及其状态。
