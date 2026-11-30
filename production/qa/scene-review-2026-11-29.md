# 场景修整与解谜反馈说明

日期：2026-11-29。对照基线：`9df58380c55e2b6aa8aba243ebd8272eeba3d1e0`。

## 按图片落实的修改

| 图片 | 处理 |
|---|---|
| 1、2 | 将上方纯色填充补成连续的混凝土顶棚、梁架和管线；两层采用对应的原素材。路面增加 32 px 的可见顶面、前沿暗部和斜向透视接缝，形成 2.5D 厚度，人物仍在原来的横向平面运动 |
| 3 | 保留 R3 的切层教学堵路，增加常亮检修灯和坍塌警示，顶层表现为封闭设备夹层；没有新增一条会绕过教学的上层通路 |
| 4 | 补齐断裂屋顶两侧的结构，保留中央真正露天的破口；移除四处黄色／高亮落脚条，给裂缝和大断层四个实际岸边增加参差断面、暴露骨料与弯折钢筋 |
| 5、6 | 按现实层为较晚废土、记忆层为早期完整设施处理。移除吊架后方中间墙柱的主体，只保留顶部安装板和落地底座；记忆层保留完整柱体，吊架位置和其他地标保持对应 |
| 7 与最后一张面板图 | R5 的三段可见光缆全部隐藏，改为断路器及主拉杆下方的实体状态灯；灰暗表示未接通、半亮琥珀表示接通过程、青色表示接通、橙色表示跳闸复位。没有预先点亮正确操作顺序 |

第 8 张与第 6 张内容重复，拉杆反馈按第 7 张及最后一张所示的 R5 两层面板理解。本轮仅修改 R5 的线路显示；R7 压力桥仍使用原线路反馈。

R5 仍需观察记忆层人员操作后在现实层执行 A → C → 主拉杆；原通电延迟、错误复位、门的碰撞状态和检查点保留。内部通电完成／取消计时保留，因此去掉可见光缆不会令门提前开启或卡住。

## 第三张堵路：可执行建议

1. 保留“现实层被埋、记忆层可通行”的空间关系；玩家在进入废料前切层，通过后到现实层已清空的位置再切回。
2. 用局部检修灯照亮废料和门框，增加坍塌标识，让不可通过看起来是环境结果。此次已落实这两项。
3. 上方封闭设备夹层以梁、管线和封板表现，避免画出类似可站立平台的亮边。如果未来决定让上层可走，应作为路线改版单独调整碰撞、跳跃距离和教学，不能仅添加一盏灯。

## 两个时间层如何融合

- 用相同的吊架、窗口边框、安装孔和柱脚作为视觉参照；较晚世界的缺失部分在原位置留下断头与连接痕迹。此次中柱采用此方式。
- 瓦砾应从破坏源向下堆积，保留原有受力方向；后续补美术时，优先画“同一设施的损坏版本”，避免换成位置不同的新设施。
- 两层保持相同光照大方向和材质色系，用积灰、锈蚀、掉漆、断电与环境明暗区分年代，减少整块素材像被贴上去的感觉。
- 继续使用脚边接触阴影和前后遮挡统一前景、吊架与背景；人物的行走平面不改变。

## 实际运行对照

[打开可切换图层的对照页](scene-review-2026-11-29.html)。共 19 对同位置实际 Godot 窗口采集，不是概念图；记忆层接通图直接调用原有演示操作，未改写玩家的解谜状态。

| 位置 | 修改前 | 修改后 |
|---|---|---|
| 开场与路面 | ![前](evidence/scene-review-2026-11-29/before/r1-present.png) | ![后](evidence/scene-review-2026-11-29/after/r1-present.png) |
| 记忆层顶棚 | ![前](evidence/scene-review-2026-11-29/before/r3-memory.png) | ![后](evidence/scene-review-2026-11-29/after/r3-memory.png) |
| 断层 | ![前](evidence/scene-review-2026-11-29/before/r4-fault-present.png) | ![后](evidence/scene-review-2026-11-29/after/r4-fault-present.png) |
| 废土中柱 | ![前](evidence/scene-review-2026-11-29/before/r4-platform-present.png) | ![后](evidence/scene-review-2026-11-29/after/r4-platform-present.png) |
| 拉杆接通 | ![前](evidence/scene-review-2026-11-29/before/r5-powered.png) | ![后](evidence/scene-review-2026-11-29/after/r5-powered.png) |

## 验证

11 套最终检查通过：

| 套件 | 实际输出 |
|---|---|
| `scene_revision_checks` | SCENE REVISION CHECKS PASSED (52), failures=0 |
| `puzzle_feedback_checks` | PUZZLE FEEDBACK CHECKS PASSED (78) |
| `layer_state_checks` | LAYER STATE CHECKS PASSED (2836) |
| `foundation_texture_checks` | FOUNDATION TEXTURE CHECKS PASSED (2298), failures=0 |
| `visual_environment_checks` | VISUAL ENVIRONMENT CHECKS PASSED (156), failures=0 |
| `vertical_slice_checks` | VERTICAL SLICE CHECKS PASSED (74) |
| `slice_route_playthrough` | SLICE ROUTE PLAYTHROUGH PASSED (52) |
| `room_return_visibility_checks` | ROOM RETURN VISIBILITY CHECKS PASSED (10084), failures=0 |
| `r1_natural_prop_checks` | R1 NATURAL PROP CHECKS PASSED (79), failures=0 |
| `room_readability_checks` | ROOM READABILITY CHECKS PASSED (75) |
| `background_seam_checks` | BACKGROUND SEAM AUDIT: 0 observations {  }, 11 accepted |

- 修改前后 65 个静态碰撞体的矩形及碰撞层快照逐项一致；玩家、敌人、镜头、动画和项目配置未修改。
- 接缝审计最初准确报告了移除中柱造成的两处时间层差异。本轮根据用户明确要求，只为 x=8736 的这一处墙柱增加精确范围的 bays／footprint 例外及原因；其余检查保留。最终为 0 个新观察、11 个已说明的例外，原始输出均保留。
- 实际窗口采集未发现脚本或着色器编译错误；已有 shader-cache 用户目录提示与部分退出资源清理诊断保留在日志中。
- 性能记录是同一台 Iris Xe 上 R1、R4、R7 各 120 帧的短样本，仅供同环境比较，不代表稳定 60 FPS 验收。
- 既有移动桥时序敏感检查的问题见 11 月 27 日上传报告；本轮没有修改其实现或断言，也不把本轮相关检查当作全项目测试通过。

[结果与证据](evidence/scene-review-2026-11-29/)包含前后图、原始日志、几何快照与测试结果。
