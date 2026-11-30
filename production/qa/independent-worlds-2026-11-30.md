# 透视、追击与双世界独立机关 · 2026-11-30

基线为本轮开始时的源码快照，包含同日已完成的材质和对齐工作。修改入口仍是 game/project.godot。本轮准备同步 40 个运行与测试文件。

## 对应本轮截图

| 反馈 | 最终处理 |
| --- | --- |
| 小窗黑块与环境不一致 | 此处是巡犬出生的通风口；保留空框及唯一一块掉落盖板，内侧增加金属管壁、凹进与磨损，替换纯黑填充。 |
| 最右侧装饰箱太靠前 | R5 单柜进一步后移并降低对比，放到人物与可碰撞障碍后方。两世界落点仍配准。 |
| 路面缺少合理纵深 | 采用斜向平行四边形顶面，后缘统一向右 18、向上 26 像素投影；过去为细颗粒混凝土，废土为粗颗粒暗色铺装，配合裂纹和低对比分缝，保留地基原石材。人物仍只在横向平面移动。 |
| 机箱盖、检修盖投影不合理 | 机箱铰接侧盖改为相对平行的斜边与厚度；检修盖采用同一斜向地面投影，增加把手、铆钉、纹理；关闭时完整地基遮住黑色坑道剖面，打开时才露出陷阱。 |
| 跨越后狗原地奔跑 | 根据实际位移播放行走/奔跑；巡犬能上 120px 高台、在确认有落地面时下行，并能物理跃过驻守射击狗。未关闭敌人实体碰撞，也未让狗穿墙。 |
| 前狗受击后后狗停止 | 同一遭遇共享已发现目标；受击、离开攻击状态和超时扑空会释放失效攻击占位。服务通道内的追击范围延伸到后半段，重装犬仍在前一遭遇清理后苏醒。 |
| 过去世界掉落后不能返回 | 两段实心三角楼梯改为 6px 薄单向斜面；可正常上下，也能从底下走回。世界切换的重叠查询遵守相同的单向下侧规则，移除旧中央的两段过去栏门。 |
| R7 小人演示和窗边电脑 | 移除 R7 工程师自动回放及两个世界的回放电脑，替换为主拉杆旁的告示板。R5 的另一个独立观察解谜未移除。 |
| 粉笔图示告示板 | 原创粉笔线条、箭头、简笔小人和四步图：电源→抬桥→插销→改送出口。仅过去世界可接近按 E 放大；阅读暂停游戏，E / Esc 放下；废土板损坏且不可阅读。 |
| 两世界机关独立 | 两层分别拥有手动电源、分流、实体桥台、插销、实体出口门。过去不再由 NPC 自动启动，进入/切换房间不会重置机关。过去机关不能替废土通电或插销，反之亦然。 |
| 绿植与废土楼内灯光 | 确认观景区两侧草木不再放置；统一处理窗内视差景与外部全景中的废土暖色窗灯和光点，保留建筑、天空层次及过去世界灯光。解谜指示灯和当前房间功能照明保留。 |
| 上层办公陈设 | 服务通道上方新增 3 组配对办公室：过去有纹理桌面、多色文件夹及分隔槽、便笺；废土有磨损、破桌与散落纸张。全部为背景，不增加移动维度或隐形障碍。 |

## 修改前后实际复现

同一个真实场景、同样的输入和初始位置：

| 情景 | 修改前 | 修改后 |
| --- | --- | --- |
| 过去楼梯右侧掉落后持续向左走 | 卡在 x=16351.0，不能通过 | 可从下方走回，180 帧后 x=15313.1 |
| 前狗发现玩家后另一只狗是否接续追击 | 未接续 | 已接续 |
| 能否跨越高台及不移动的射击狗 | 不能 | 能 |
| 实际水平速度为 0 时播放什么 | run | idle |

另有 E 键/移动实走验证：原 R1→R8 路线通过 52 项；全程操作过去世界的 R7 路线通过 12 项，废土机组全程未启动。阅读界面使用实际交互输入与真实暂停/恢复路径验证。路线阶段设置无敌，用来验证可解性而非难度。

## 预期的碰撞改动

完整地形形状从 66 项变为 65 项。5 个旧形状被 4 个新形状替代/移除，差异全部属于 R7 的过去层：两段实心斜坡换单向薄斜面；两段中央栏门移除；固定出口门换成可驱动出口门；新增可承载玩家的独立桥台。其余固定地形形状保持一致。新陈设及道路投影均不产生碰撞。

## 验证记录

共 21 套相关检查通过，其中包括实时 --max-fps 60 的 20 次移动桥震停检查；本轮前后各一次均通过。历史记录中的偶发震停恢复位移问题未据此声明永久解决。最终导入与实机截图无脚本/着色器编译错误；旧资源退出清理提示及沙箱 shader cache 提示保留在原始日志。

| 套件 | 结果 |
| --- | --- |
| independent_world_checks | INDEPENDENT WORLD CHECKS PASSED (28), failures=0 |
| pursuit_recovery_checks | PURSUIT RECOVERY CHECKS PASSED (7), failures=0 |
| stair_walk_layer_checks | STAIR WALK LAYER CHECKS PASSED (12), failures=0 |
| puzzle_feedback_checks | PUZZLE FEEDBACK CHECKS PASSED (74) |
| material_registration_checks | REGISTRATION AUDIT pairs=90 shared_chassis=37; MATERIAL REGISTRATION CHECKS PASSED (1494), failures=0 |
| layer_fx_depth_checks | LAYER FX DEPTH CHECKS PASSED (38), failures=0 |
| layer_state_checks | LAYER STATE CHECKS PASSED (2836) |
| scene_revision_checks | SCENE REVISION CHECKS PASSED (52), failures=0 |
| visual_environment_checks | VISUAL ENVIRONMENT CHECKS PASSED (138), failures=0 |
| foundation_texture_checks | FOUNDATION TEXTURE CHECKS PASSED (2298), failures=0 |
| vertical_slice_checks | VERTICAL SLICE CHECKS PASSED (74) |
| slice_route_playthrough | SLICE ROUTE PLAYTHROUGH PASSED (52) |
| enemy_body_checks | ENEMY BODY CHECKS PASSED (47) |
| hound_interaction_checks | HOUND INTERACTION CHECKS PASSED (108) |
| variant_and_feel_checks | VARIANT AND FEEL CHECKS PASSED (55) |
| combat_checks | COMBAT CHECKS PASSED (45) |
| defense_checks | DEFENSE CHECKS PASSED (51) |
| r1_natural_prop_checks | R1 NATURAL PROP CHECKS PASSED (49), failures=0 |
| room_return_visibility_checks | ROOM RETURN VISIBILITY CHECKS PASSED (10084), failures=0 |
| memory_machine_route | MEMORY MACHINE ROUTE PASSED (12), failures=0 |
| moving_bridge_hitstop_checks | MOVING BRIDGE HITSTOP CHECKS PASSED (415; 20 impacts) |

查看 [20 组前后对照及 5 张新增状态图](independent-worlds-2026-11-30.html)、[机器可读记录](evidence/independent-worlds-2026-11-30/results.json)。截图固定人物并停止敌人行为；独立机关另通过真实控制入口操作。告示板放大图采用实际暂停阅读界面。

本轮只更新本地副本及桌面 Demo，先校验旧文件与本轮基线一致，再备份及复制。未执行 Git 提交、推送或合并。
