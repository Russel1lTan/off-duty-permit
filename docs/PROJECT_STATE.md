# 项目状态

```yaml
project_id: off_duty_permit
plan_version: "1.0"
project_root: D:/Game/Godot Games/MatchstickRPG
engine_version: 4.6.1.stable.official.14d19694e
engine_path: D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe
os: Windows
renderer: Compatibility / OpenGL 3.3 / NVIDIA GeForce RTX 5070 Ti Laptop GPU
current_feature: F05
feature_status: VERIFIED
actual_git_branch: feature/f05-playable-release
branch_base_commit: 61bdc723863e2da2ede37cddef59250771d88367
last_verified_feature: F05
tested_code_commit: ecfdcf84580f55ce52e2f2f6e8016f6223144190
visual_status: PASS_VIEWPORT_AND_EXPORTED_WINDOW_OBSERVED
human_playtest_status: NOT_RUN
export_status: PASS_EXPORTED_PACKAGE_ROUTES_AND_RESUME
export_templates: official 4.6.1.stable Windows x86_64 custom templates
release_status: RELEASE_READY
next_feature: none
next_status: DEFAULT_SCOPE_COMPLETE
```

完成能力：F01–F04 三场景三 NPC、钥匙/撬棍取表、办证或无表挂牌两种结尾、标题/暂停/单槽保存与备份继续；F05 统一中文字体与场景文字、三种原创提示音、静音开关、便携启动、Windows 导出与原生键盘包验证。

F05 检查点：
1. F04 基线复测通过，从真实最终 HEAD 派生；用户配置哈希一致。
2. 取得官方匹配模板并校验 ZIP CRC，使用官方中文字体及许可证。可变字体显示偏细，最终改用静态 Noto Sans CJK SC Regular。
3. 引入音效后发现 Dummy 后端 playback 退出泄漏；无输出后端只记录事件，真实音频后端实测非零 PCM，复测无泄漏。
4. 正式模板不能运行开发路径覆盖测试；改用原生 Windows 键盘扫描码操作真正 EXE，独立便携存档。修复测试注入扫描码与高 DPI 截图。
5. 工程 671 自动 / 720 GPU、17 阶段已通过；实际 EXE 两条路线保存退出/重启结尾已通过。最后修复窗口节点标题并补记 PCK 哈希，ecfdcf8 已重新全部通过：671 自动、720 图形/混音、17 阶段、4 次原生包进程。
6. 最终包从纯提交独立副本导出；验收完成，RELEASE_READY；提交交接，不启动 F06。

用户 project.godot 编辑器规范化差异原样未提交，备份 artifacts/F05-user-project.godot，SHA256 F1DFDDC9007150DBA10BC99F9B79254F676F2F07F1D62027FAA5850F92151503。本轮没有修改该文件；运行时设置窗口标题。旧 F01–F04 分支保留，无推送、无合并 main。

证据 artifacts/F05，工程日志、混音峰值、实际导出包两路线截图、native-*.json 中 EXE/PCK 哈希；完整报告 docs/test_reports/F05.md。
测试只写独立 artifacts 子目录：原生包复制到 artifacts/F05/native-* 并用 --portable 保存；正式 user:// 槽未写。
人工试玩 NOT_RUN；10–20 分钟为设计目标未人工计时。未代码签名，尚未覆盖所有 Windows/显卡组合，不承诺断电绝对原子存档。F06 OPTIONAL_NOT_AUTHORIZED。
默认沙箱辅助进程仍有 setup refresh 错误，本地命令通过宿主审批执行；Git 使用命令级 safe.directory，无全局配置更改。

最终交付 builds/OffDutyPermit-Windows-F05.zip（约 52 MB），解压运行 OffDutyPermit.exe；便携模式 Start-Portable.cmd。ZIP SHA256 98F800133DE8BD7A1CFB6C5C3AA14590F85317C5221267F1E71FBAAC4206B4A3；PCK SHA256 48CB60F1C98C09EF4F5CB3119790E7037EB122DEFFA7D2C506BA388C3EC903B0。4 次原生验证的 PCK 均匹配，ZIP 9 文件 CRC 通过。无已知 F05 必测缺项。
