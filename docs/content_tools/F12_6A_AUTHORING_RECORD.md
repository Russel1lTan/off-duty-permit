# F12.6A 冻结后制作记录

冻结提交：aa739040c65aca5c5707858be313cea51cfe4898

在artifacts/F12_6A-final-editor全新副本，保留同一六文件用户工作区配置，启用仅该副本的编辑器测试驱动。真实Control Unicode输入/按钮操作与原生Popup确认，执行--ct-ui-suite --ct-prefix=dev：新建两名NPC、两间房、桌子、柜台/草地、外置接近点和互连出口，候选目录一次发布。重启编辑器，--ct-ui-checks --ct-prefix=dev --ct-final复核保存、视觉组合、撤销、磁盘冲突/恢复及插件三次启停。两次errors=0。

正式样例仅四文件：examples/content_authoring/npcs.json、rooms.json、dev_indoor_room.tscn、dev_outdoor_room.tscn。它们由该编辑器副本保存后逐字节复制；没有手写样例布局或补核心特例。源/工具/内容/测试/工具脚本哈希与演练前一致，证据artifacts/F12_6A/frozen-final-proof.json。诊断用dev_copy_validation没有发布，也未纳入交付目录。

原生文件树鼠标拖放与Godot原生Make Floating另在冻结前完成，日志editor-drag-4.log；不是通过实例化helper冒充拖放。1280×720请求在150%缩放下实际1536×900，扩宽窗口1920×1080，浮动面板660×900。人工试玩没有执行。
