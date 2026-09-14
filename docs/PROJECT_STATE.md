# 项目当前状态：F12.6C VERIFIED

2026-09-14：用户启动C，实际分支 `feature/f12-6c-encounter-authoring`，继承B最终HEAD `04a30688548b0980b5b93eec64233110c71c8a11`。37份用户文件hash记录在 `artifacts/F12_6C/baseline.json`，全部保留。B前置复验51阶段通过，日志 `artifacts/F12_6C/b-baseline-verify.log`；这不是C验收。

C已完成敌人/舞台目录、独立遭遇结算、严格存档目录、敌人/遭遇表单、对白/地图入口和隔离战斗预览。2026-09-15实现冻结于 `1d203250fc1be85ac896059f67f254aee23c4d24`，受测提交 `1b8b0601aa014b64a97bac6620080eb4499b8138`。冻结UI样例核心/插件零diff；图形双战斗18XP/茶2、跨进程恢复、PID/token匹配的异常退出恢复通过。C保存保护/双尺寸/浮动/双预览快照与B编辑器复验通过；最终52阶段、核心2286/0、A49/B55/C77、新最终Windows包9原生阶段及PCK审计/私参拒绝全部通过。详见 `docs/test_reports/F12_6C.md`。

试玩 `builds/F12_6C/OffDutyPermit.exe`，工具与dev练习房间入口见 `docs/CONTENT_TOOLS_USER_GUIDE.md`。用户37原文件hash保持；当前分支保留。下一分支F13 READY但未启动，完整卡 `docs/branches/F13.md`。从C最终真实HEAD串行继承，保留原24项、地面8项、工具8项与102XP预算，不自动开始F13。

## 已验收的 B 历史记录

当前分支 `feature/f12-6b-dialogue-editor`。受测代码 `47cc6709f715e45a29e5ac2f437b4e54eac56eca`，authoring baseline `d61e05192eda8b232823408df7e0b44de1b0123a`，最终交接为文档提交。

F126G-08 已完成：测试新建会话 token 与 PID17152 双重匹配后精确异常终止，另一进程恢复后完整私有状态一致、无重复奖励、正式存档/内容hash与正式模型保持。初次测试的JSON数值类型比较失败已定向修正，同一会话恢复重测 failures=0；临时会话归档后清理。没有产品代码变更，没有重跑大型回归。

此前必测已核对：EDITOR_B_CHECKS errors=0、专项55/0、七类图形预览、51/51阶段、核心2286/0、Windows导出与9个原生EXE阶段。EXE/PCK hash与报告一致；37份用户基线文件全部保持原hash。详见 `docs/test_reports/F12_6B.md`。试玩 `builds/F12_6B/OffDutyPermit.exe`。

下一分支F12.6C READY但未启动，完整任务卡 `docs/branches/F12_6C.md`；从B真实最终HEAD串行派生，保留用户未提交配置/场景与原规格文件。F13等待C。未push、merge、reset、stash。

---

以下为历史检查点，仅用于追溯，不代表当前状态。

检查点2：B实现已集成，专项53/0、初轮51阶段与真实编辑器演练通过；最终冻结/包验收尚未完成，继续B。

## 历史执行：F12.6B / IN_PROGRESS

2026-09-14：用户启动 B；分支 feature/f12-6b-dialogue-editor，父 HEAD 0b184586ec209b2febb5041ee8f8a1abc8cb443f。A 基线历史 2286/0、制作工具 49/0 复验通过；37 份用户文件备份及 hash 在 artifacts/F12_6B/baseline.json。C 尚未 READY；F13 等待 C。当前进行对白文档/引用与真实运行适配。

# 历史：F12.6A完成时状态

当前分支：feature/f12-6a-npc-room-authoring。F12.6A **VERIFIED**，本轮只完成A；F12.6B READY但未启动，C/F13 PLANNED。F13直接前置C，旧F12.5→F13 READY记录已撤回。

## 真实基线与验收

F12.5/ExitAccess父4bfad4a44c947ea4c3adb5a5df4537e5f2ecc511，本轮开工49阶段基线通过。A实现冻结aa739040c65aca5c5707858be313cea51cfe4898；样例与受测代码c6b916fad251565b04e4ae05a0bfe63d1830f1d3。最终文档HEAD见artifacts/F12_6A/evidence.json。

A全部42条G/A必测通过：50统一阶段；逻辑/集成2286/0；GPU2286/0；制作专项49/0；额外坏空间12/0；真实编辑器创建/保存/重开/启停、原生拖放及浮动；最终预览60/0、双会话13/0；26份F12.5真实存档写/读各26/0；最终Windows包9原生阶段。详细命令、失败恢复和图片观察见docs/test_reports/F12_6A.md。人类试玩/听音NOT_RUN，未签名/本机验证。

## 交付

NPC/家具/出口模板、旧三NPC与酒馆柜子接入、同一地面底板、内容工具箱、安全保存及隔离预览。冻结后只用真实UI创建dev_indoor_room/dev_outdoor_room，两NPC、柜台外接近点、桌/草地和互连门，核心与工具零变化。正式三房间、原所有RPG玩法与root6/schema5保持。

运行builds/F12_6A/OffDutyPermit.exe，或builds/OffDutyPermit-F12_6A-Windows.zip。制作在Godot4.6.1打开project.godot，见docs/CONTENT_TOOLS_USER_GUIDE.md。

## 用户修改与下一轮

37份开工原文件受保护：33字节不变，3房间最小绑定及project插件后缀可完整还原；六份用户编辑器重存差异继续未提交。原始扩展规格目录/根文档未改未提交。无push/merge/stash/reset，历史feature分支保留。

下一轮读docs/NEXT_BRANCH.md、docs/branches/F12_6B.md和用户完整B Prompt，核对真实最终HEAD后串行创建feature/f12-6b-dialogue-editor。本轮不自动启动。


## 2026-09-14 B36 定向诊断检查点

B 保持 IN_PROGRESS（桌面复验受阻），C 不启动。B36 单项真实复现为错误文档 barkeep（7 选项），磁盘样例仍保留 4 选项；未证明序列化丢失。三次隔离诊断均 exit 1；尚无成功修复。桌面权限复验在启动前被自动审批服务容量错误阻断，不是用户拒绝。未修改产品代码或用户场景。详细步骤、原始错误、证据及恢复动作见 `artifacts/F12_6B/B36_DIAGNOSIS.md`。完整回归与导出尚未重跑，不沿用旧证据标记通过。

## 2026-09-14 B36 修复后最终验收检查点

B36 根因确认为测试输入驱动未聚焦 Godot 窗口就发送全局 Enter，不是保存、序列化或 dock binding 缺陷。真实鼠标点击会触发 `item_selected(3)` 并切换到 dev_frontdesk；自动 helper 现按实际 Godot PID 聚焦窗口后发送按键。收紧后单项先红，桌面连续 3 次绿；新鲜隔离副本 `EDITOR_B_CHECKS errors=0`。修复提交 `47cc6709f715e45a29e5ac2f437b4e54eac56eca`，只改测试驱动，authoring baseline 仍为 `d61e05192eda8b232823408df7e0b44de1b0123a`。

最终 B 专项 55/0，7 类图形预览为 18/0×6 与 16/0×1，奖励私有存档跨进程恢复 PASS；统一验证 51/51 阶段，核心回归 2286/0。Windows 导出 PASS，最终 EXE 9 个原生阶段 PASS，PCK 审计 PASS，伪造预览参数退出码 2 PASS。新增的“对话预览保存后终止已验证 PID”异常退出测试在命令启动前被自动审批服务容量错误阻断，不是代码失败或用户拒绝。因 F126G-08 未完整重验，B 保持 IN_PROGRESS，C 保持 PLANNED，不启动。
