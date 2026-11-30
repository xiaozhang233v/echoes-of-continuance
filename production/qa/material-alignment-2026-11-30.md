# 材质、物件对齐与通风口修整 · 2026-11-30

本轮基线为开始修改时的桌面源码快照，包含 11 月 29 日的修正；没有使用旧 Git HEAD 作为对照。入口仍是 game/project.godot。

## 对应截图的处理

| 用户反馈 | 已完成处理 |
| --- | --- |
| 图1：顶棚长排线难看 | 移除贯穿房间的双横线及密集重复横梁，改为原生纹理的单层结构梁与间隔安装的管件。 |
| 图2：障碍物和装饰难区分 | 可穿过的柜子、推床等后移 7 像素并降低对比；实体障碍保留较亮表面、轮廓接触阴影与少量旧漆痕。没有重新加矩形边框，碰撞未改变。 |
| 图3、9：路面和高台色块 | 将原始裂纹和颗粒压缩投影成浅顶面，压低原贴图粗黑分缝与亮边；正面地基仍用原始细节与固定随机分段。 |
| 图4–7：柱子、吊架、柜子切换位移 | 审查 90 对实际放置物件；38 对固定主体在两层共用相同轮廓和落点，用锈蚀与污渍材质区分世界。其余成对贴图统一水平中心及相应接地锚点；有意倒塌或缺失的设施仍保持时间差异。 |
| 图8：废土水桶 | 移除服务通道剩余桶体，两个世界都不再出现。 |
| 图9：地面光缆 | 删除服务通道地上的废弃线束，两层一起移除。 |
| 图10：主开关右侧无用盒体 | 删除 R7 主开关右侧只作装饰的接线盒两组状态图，保留主开关和已接入谜题的局部状态灯。 |
| 图11：插销是纯色条 | 改成原生钢材纹理的推杆，增加圆柱明暗、车削沟槽、端部倒角；原有 52 像素行程、锁定状态与供电联锁保留。 |
| 图12–13：升降区域背景太突兀 | 井壁与桥槽改用相邻房间的原生墙面及纹理底层；升降设施共用固定结构，避免另外叠深蓝或深黑整块背景。记忆层完整楼梯、废土破损楼梯的玩法区别保留。 |
| 图14：狗出现后有两个盖子 | 不再使用自带悬挂盖子的破损通风口图片，改为相同位置的空框；只生成一块独立盖板，0.6 秒落地。重复触发不会再生成一块，切换世界时仍按层隐藏。 |

## 修复纯色块的原因

部分自绘对象只在绘制函数内临时加载纹理，函数结束后没有对象持续保留资源，绘图指令就可能只剩填充色。井壁改为实际 Sprite2D 持有纹理，顶棚与插销也持续保留各自绘图纹理。回归检查包含临时加载引用到期之后纹理仍然有效，实机截图在连续运行后再次核对。

## 拉杆范围

本轮将“右侧无用拉杆”按图10的 R7 冗余盒体处理。图9的 R6 墙边拉杆实际控制检修口陷阱，保留其功能和外观。已给出可选澄清；没有把有效解谜入口直接删除。

## 验证

- 17 套相关回归通过，日志见下表。完整 R1→R8 路线通过 52 项；战斗阶段设置无敌，验证路线可解而非玩家难度。
- 90 对物件位置及 38 对固定主体轮廓通过审查。固定物件使用两层相同主体，并非仅仅对齐画布边缘。
- 65 项登记地形/碰撞快照与本轮修改前完全一致。人物移动、跳跃和切换输入未改。
- 21 组原生 Godot 窗口前后截图；截图时固定人物、关闭伤害和敌人行为，另按真实入口触发盖板坠落与插销动作。
- 上轮已记录压力桥震停恢复位置的偶发问题，本轮没有改时停逻辑，也没有将该遗留问题声明为已修复。退出时旧资源清理提示保留在日志；最终导入和截图未发现脚本或着色器编译错误。

| 回归套件 | 结果 |
| --- | --- |
| material_registration_checks | REGISTRATION AUDIT pairs=90 shared_chassis=38; MATERIAL REGISTRATION CHECKS PASSED (1508), failures=0 |
| r1_natural_prop_checks | R1 NATURAL PROP CHECKS PASSED (49), failures=0 |
| layer_fx_depth_checks | LAYER FX DEPTH CHECKS PASSED (40), failures=0 |
| stair_walk_layer_checks | STAIR WALK LAYER CHECKS PASSED (12), failures=0 |
| scene_revision_checks | SCENE REVISION CHECKS PASSED (52), failures=0 |
| visual_environment_checks | VISUAL ENVIRONMENT CHECKS PASSED (138), failures=0 |
| foundation_texture_checks | FOUNDATION TEXTURE CHECKS PASSED (2298), failures=0 |
| layer_state_checks | LAYER STATE CHECKS PASSED (2836) |
| puzzle_feedback_checks | PUZZLE FEEDBACK CHECKS PASSED (78) |
| vertical_slice_checks | VERTICAL SLICE CHECKS PASSED (74) |
| slice_route_playthrough | SLICE ROUTE PLAYTHROUGH PASSED (52) |
| hound_interaction_checks | HOUND INTERACTION CHECKS PASSED (108) |
| variant_and_feel_checks | VARIANT AND FEEL CHECKS PASSED (55) |
| combat_checks | COMBAT CHECKS PASSED (45) |
| defense_checks | DEFENSE CHECKS PASSED (51) |
| enemy_body_checks | ENEMY BODY CHECKS PASSED (47) |
| room_return_visibility_checks | ROOM RETURN VISIBILITY CHECKS PASSED (10084), failures=0 |

查看 [前后对照和两世界叠加检查](material-alignment-2026-11-30.html)、[机器可读结果](evidence/material-alignment-2026-11-30/results.json)。本轮工作保存在本地；按哈希校验备份并同步到桌面 Demo，没有执行 Git 提交或推送。
