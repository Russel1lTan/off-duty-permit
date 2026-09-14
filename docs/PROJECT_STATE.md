# F12.6A IN_PROGRESS

当前feature/f12-6a-npc-room-authoring；父4bfad4a44c947ea4c3adb5a5df4537e5f2ecc511。F12.5含Exit Access修正已验收，本轮49阶段基线PASS，见artifacts/F12_6A/baseline-summary.json。用户文件完整备份与hash见baseline.json及user-baseline/。
T1完成；T2–T7待实现/验收；F12.6B/C PLANNED，F13等待C。没有启动B/C/F13。

T2–T5实现已集成：保护写入/绑定/模板/真实dock/候选目录/独立预览。原回归2286/0，专项34/0；真实编辑器试跑已创建并互连两房间（trial7，错误0）。尚未冻结。失败记录：保存JSON数字规范化、SceneState ./前缀、测试驱动Popup独立窗口与绘制等待，均保留日志。下一步重开/预览玩法/安全用例、冻结后正式UI演练及最终统一验收。

T5补齐：49专项断言通过；50阶段集成PASS；真实编辑器重开/换皮/撤销/冲突/恢复/三次启停errors=0；原生鼠标拖放与浮动dock errors=0；双预览/崩溃隔离13/0；柜台样例实际GPU走动/对话/保存60/0。冻结演练与最终导出尚未执行，仍IN_PROGRESS。
