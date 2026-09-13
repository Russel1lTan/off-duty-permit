# 来源与工具事实边界

核对日期：2026-09-13。

本包所有玩法数值、成长门槛、状态时机、任务内容、接口和分支拆分均为项目设计约定，不是《憎恶之西》原版数据，也不是 Godot 自动提供的功能。

项目上下文依据：本对话原有 CODEX_RPG_MASTER_PLAN.md、AGENTS.md、START_CODEX.md；用户贴出的 F01–F07 开发汇报；F07 战斗截图。实际仓库/存档/测试须由本地 Codex 再核对。没有读取 `D:/Game/...` 的能力或证据时不能声称已审核该目录。

## 官方技术参考

- **S1 — Codex AGENTS.md。** 指令按目录发现，有优先级和累计大小限制；因此根指令保留短规则，详细规格显式读取。不需要本包修改全局配置。  
  https://developers.openai.com/codex/guides/agents-md  
  当前重定向：https://learn.chatgpt.com/docs/agent-configuration/agents-md
- **S2 — Godot 4.6 命令行。** 核对 import/headless/script/quit-after/export 参数；先用实际安装版本 `--help` 验证。  
  https://docs.godotengine.org/en/4.6/tutorials/editor/command_line_tutorial.html
- **S3 — Godot Resource。** 相同资源路径可返回已缓存引用；静态内容定义与可变运行态要分开。  
  https://docs.godotengine.org/en/4.6/classes/class_resource.html
- **S4 — Godot JSON。** JSON 数字不区分 int/float；保存/加载必须做语义整数和范围校验。  
  https://docs.godotengine.org/en/4.6/classes/class_json.html
- **S5 — Godot 保存游戏。** 序列化与文件读写基础；迁移、备份、一致性和事务是本项目自己实现的要求。  
  https://docs.godotengine.org/en/4.6/tutorials/io/saving_games.html
- **S6 — Godot 导出项目。** 需要预设与模板，非资源 JSON/TXT 等需要正确过滤；导出成功不等于实际包通过。  
  https://docs.godotengine.org/en/4.6/tutorials/export/exporting_projects.html

使用4.6文档是因为用户报告项目运行于4.6.1，并非要求升级或断言它是最新版。实际版本不一致时对照匹配版本，不静默升级工程。

生成的包只包含 Markdown 规格与 Prompt，没有游戏代码、游戏EXE、测试截图或字体文件。工具 API 细节以官方文档及本机帮助为准；接口契约不应被误认成引擎原生方法。
