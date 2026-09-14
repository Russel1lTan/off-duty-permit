# 当前继续 F12.6B

IN_PROGRESS：B36 和全部 editor checks 已修复，统一回归、Windows 导出及最终 EXE 已通过。尚需恢复后只执行 F126G-08 的“对话预览保存后终止已验证 PID，再跨进程恢复”单项；上次命令在启动前被自动审批服务容量错误阻断，不是代码失败或用户拒绝。详见 `docs/test_reports/F12_6B.md`。

完成该必测并核对文档/Git 后才能将 B 置 VERIFIED、C 置 READY。不启动 C/F13。
