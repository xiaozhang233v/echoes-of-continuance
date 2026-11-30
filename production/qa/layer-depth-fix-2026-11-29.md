# 世界隔离与场景纵深修正 · 2026-11-29

基线是本轮开始时、已经包含上一轮场景修整的本地源码快照；不是旧 Git HEAD。项目入口为 game/project.godot。此次准备修改 23 个运行或测试文件，碰撞快照 65 项完全一致。

## 本轮改变

| 用户指出的问题 | 最终处理 |
| --- | --- |
| 悬崖底下黑块、桥下平涂色块 | 改用带原始混凝土纹理、支撑和渐暗的内凹井壁；向两侧破损边缘延伸，防止透明缺口露出黑色竖框。深坑仍清晰可辨。 |
| 人物身后的物块和矮墙感 | 移除把竖直墙板当作路面的做法，改用连续浅顶面、细颗粒和低对比伸缩缝，保留原地基裂纹与石材细节。 |
| 障碍物和楼梯突兀的大框 | 取消自动把碰撞包围盒画成矩形装饰；R6 平台恢复原结构材质，R7 保留真实阶梯和扶手。 |
| 崩塌尘土、狗爆炸跨世界残留 | 粒子、闪光、爆炸动画、烟雾、附身电弧记录来源世界；切换立即隐藏，隐藏期间继续到期清理。废土延迟事件不再在记忆层产生震屏、停顿或新增伤害。切换前已受到的伤害不会被撤销。 |
| 白色记忆世界水桶 | 仅移除该世界的桶，废土世界的桶保留。 |
| 废土陷阱图案出现在记忆世界 | 删除重复绘制的记忆层检修口，恢复连续地板；废土机关仍照常开关，两个世界碰撞保持独立。 |
| R7 电缆改为亮灯 | 六条发光线路不再绘制；拉杆、分流器和锁销增加断电、等待、通电、锁定状态灯。隐藏线路仅保留原来的计时回调，原谜题联锁不变。 |
| 台阶不能穿越 | 实测两段楼梯均可双向步行，原先大框是视觉包围盒，并非真实墙体；没有删除谜题门。顶部平台增加 Q 切回现实层的提示，完整操作路线验证可达 R8。 |

参考用户提供的《明日方舟》截图采用连续地面、前后遮挡、背景对比收敛和接触阴影来区分层次；保留本项目的横向二维移动。窗外原有近远城市视差继续保留。没有声称使用该游戏的内部实现，也没有复制其资产。

## 复现证据

同一场景切到记忆层后再触发废土崩塌和爆炸：可见异世界特效从 6 降为 0，震屏强度从 1.0 降为 0；自动矩形框从 15 降为 0；记忆层水桶和检修口贴图均从 1 降为 0。断桥在玩家切换之后才落下也覆盖在回归测试中。

## 验证

15 套相关回归通过；完整 R1→R8 路线 52 项通过（战斗阶段设无敌，验证路线可解而非玩家难度）。两段楼梯双向步行和顶部安全切换 12 项通过。原有 65 项静态及登记移动地形快照一致。

| 测试 | 结果 |
| --- | --- |
| layer_fx_depth_checks | LAYER FX DEPTH CHECKS PASSED (41), failures=0 |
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

压力桥震停的旧测试仍有偶发恢复位移问题：本轮开始前失败 2/431（第 13、14 次冲击），修改后失败 1/435（第 17 次）。均按 --headless --max-fps 60 实时运行，未修改断言或放宽容差，不能宣称全部测试通过。资源退出清理提示、沙箱 shader cache 写入提示另行保留在原始日志；未发现脚本或着色器编译错误。

画面对照共 23 组，使用原生 Godot 窗口渲染；固定人物位置和禁用敌人 AI，仅用于比较场景。爆炸、崩塌额外按真实接口触发。浅坑画面对照单独向下取景以露出坑底；游戏摄像机参数未改。参见 [并排画面对照](layer-depth-fix-2026-11-29.html) 与 [机器可读记录](evidence/layer-depth-fix-2026-11-29/results.json)。

本轮修改保存在本地工作副本，并按文件哈希校验安装到桌面项目；没有执行 Git 提交或推送。
