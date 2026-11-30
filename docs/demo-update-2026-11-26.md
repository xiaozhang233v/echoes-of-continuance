# new-demo 与原版的改动说明

本文保留 11 月 26–27 日上传时的历史说明。当前版本请查看 [2026-11-30 更新与运行方法](demo-update-2026-11-30.md)。

整理日期：2026-11-26；地基回修：2026-11-27。

## 对照版本

本文的“原版”指上传前远程 `demo` 的提交 **`66a29c501c49fde4e9ac2c4fb842fce2596320e3`**，标题为 `chore(demo): rebuild demo as one tidy snapshot`。

`fix/slice-review-2026-11-03` 的 `7819e43` 是更早的工作分支。检查发现远程 `demo` 已包含 11 月 22 日的跑步、起停和镜头像素对齐修正及其素材制作脚本，因此这些内容由本分支继承，没有重复算作本次新增。

## 玩家能看到的差别

| 项目 | 原版表现 | new-demo 的变化 |
|---|---|---|
| 相邻房间往返 | 人物身体横跨边界后立即返回，可能未重新触发房间进入，镜头仍限制在相邻房间，人物看起来消失 | 房间归属改为按人物身体中心判定；回到上一房间时正确更新镜头范围。伤害、检查点等其他触发器继续使用原来的身体相交判定 |
| 地面下方的砌块 | 同一纹理重复出现，砖缝、裂纹排列规律 | 保留原贴图的裂缝、剥落、污渍与颗粒，按世界坐标进行不等宽分段取样、错缝、镜像和轻微色差；保持原像素比例，切层或重进时不会重新乱排 |
| R1 左侧黑洞 | 一块前景废料剪影放在地面以下 120 px，盖住地基，视觉上像缺口 | 移除这块错误遮挡，并为纹理下方保留不透明底层；地面碰撞体不变 |
| 地面障碍物 | 容易与背景装饰混在一起，体积不清楚 | 结合已有碰撞体添加顶面、侧面、接地阴影；装饰物降低对比，帮助识别实际障碍 |
| 开场柜体、悬垂线缆 | 原有贴图的受光和接地感较弱 | 沿原贴图透明轮廓添加自然受光、暗面与投影；两处不使用外加矩形轮廓。柜体跳跃高度和滑铲间隙保持原样 |
| 背景建筑 | 主要依赖重复墙面和静态背景，空间较平 | 增加现实、记忆两种城市远景和透明近景建筑层，采用不同水平视差产生纵深 |
| 窗户与墙体破洞 | 窗内景色烘焙在墙面上，中间窗户与部分破洞缺乏外景 | 通过窗框保留区域显示连续城市景观，随镜头水平移动产生视差；保留框体厚度与玻璃反光 |
| 环境明暗 | 角色、墙面和杂物之间的层次接近 | 调整墙面材质与环境明暗，让受光面、背光面、主体和装饰更易区分 |
| 供电线路 | 主要是一条细的青色折线 | 增加实体护套、侧光、墙面卡扣、设备端子和圆滑转角；断电后实体仍可见，通电脉冲继续服从原机关状态 |
| R8 瞭望台 | 旧塔楼与聚集地剪影分散放置 | 改为与其他房间一致的连续城市景观和暖色窗灯，消除新远景前方重复漂浮的旧剪影 |

人物仍只在原来的二维横向平面运动，背景纵深没有增加前后方向的可行走区域。

## 前后画面对照

以下为 11 月 25 日同一位置、同一世界层的实际游戏窗口采集。表中的“原版”取自本轮视觉升级前的桌面工程；相对于上传基线，其人物和玩法代码一致，工程配置仅有编辑器保存格式和默认值省略的差别。截图展示画面差异，不作为性能或真人手感结论。

| 场景 | 修改前 | 修改后 |
|---|---|---|
| R1 现实层 | ![R1 修改前](../production/qa/evidence/visual-upgrade-2026-11-25/before/r1-present.png) | ![R1 修改后](../production/qa/evidence/visual-upgrade-2026-11-25/final/r1-present.png) |
| R3 记忆层窗景 | ![R3 修改前](../production/qa/evidence/visual-upgrade-2026-11-25/before/r3-memory.png) | ![R3 修改后](../production/qa/evidence/visual-upgrade-2026-11-25/final/r3-memory.png) |
| R8 瞭望台 | ![R8 修改前](../production/qa/evidence/visual-upgrade-2026-11-25/before/r8-present.png) | ![R8 修改后](../production/qa/evidence/visual-upgrade-2026-11-25/final/r8-present.png) |

开场两个障碍物又经过一次去框润色，最终效果如下；上表 R1 的“修改后”是第二次润色前的阶段画面。

![开场障碍物最终细节](../production/qa/evidence/r1-props-polish-2026-11-25/after/present-detail.png)

动态预览：[窗景视差](../production/qa/evidence/visual-upgrade-2026-11-25/motion/window-parallax.png)、[供电光缆](../production/qa/evidence/visual-upgrade-2026-11-25/motion/power-cable.png)。两者是缩小后的 APNG 预览，用于观察动态层次，不表示实际运行帧率。

## 主要代码与素材位置

11 月 27 日根据试玩反馈，将前一版的程序绘制平板地基改回以原贴图为基础的变化。下图为最终地基，取代上方 11 月 25 日阶段截图中的简化地块：

![最终地基细节](../production/qa/evidence/foundation-polish-2026-11-27/after/present-floor.png)

修正前后与验证记录见 [地基回修报告](../production/qa/foundation-polish-2026-11-27.md)。

- 房间往返修复：`game/slice/props/slice_trigger.gd`、`game/slice/rooms/slice_room.gd`。
- 墙面与窗景：`game/slice/environment_surface.gd`、`game/core/shaders/environment_surface.gdshader`。
- 远近景视差：`game/slice/props/kit_backdrop.gd`、`game/core/shaders/city_panorama.gdshader`。
- 稳定砌块与障碍体积：`game/slice/props/foundation_face.gd`、`obstacle_volume.gd` 及对应着色器。
- 开场障碍物润色：`game/slice/rooms/r1_ward.gd`、`game/core/shaders/natural_prop_depth.gdshader`。
- 实体光缆：`game/slice/props/power_line.gd`。
- 环境接入：`game/slice/slice_builder.gd`、`props/kit_strip.gd`、`props/flicker_sprite.gd`、`vertical_slice.gd`、`rooms/r8_overlook.gd`。
- 新景观素材及来源说明：`game/assets/environment/visual_v2/`。保留三张 PNG、生成提示词和 `ART_CREDITS.txt`。

新环境素材由 OpenAI image_gen 生成／编辑。参考《明日方舟》基建的空间组织与照明方式，没有使用该游戏截图作为实际贴图。

## 保留的玩法与配置

- 玩家与敌人代码、战斗数值、角色贴图和动画 manifest 沿用上传前远程 `demo`。
- 镜头像素对齐、起跑／急停及固定头部跑步动画已在 `demo`，本次没有重做。
- 静态碰撞矩形、碰撞层和关卡尺寸通过前后快照比较；新光缆没有碰撞体。
- 主场景仍为 `game/slice/vertical_slice.tscn`，渲染器为 GL Compatibility。
- 沿用基线 `game/project.godot` 的明确配置，包括 60 Hz 物理和英语回退；没有纳入桌面编辑器保存时产生的格式与默认值省略。
- 沿用基线缓存排除和 LFS 规则；本地备份与 `.godot` 缓存不提交。

## 验证与已知限制

11 月 25 日的历史验证记录：

- [房间往返与人物显示修复](../production/qa/room-return-visibility-2026-11-25.txt)。
- [场景视觉升级](../production/qa/visual-upgrade-2026-11-25.txt)。
- [开场障碍物去框润色](../production/qa/r1-props-polish-2026-11-25.txt)。

本次上传副本的重新验证结果记录于 [上传验证报告](../production/qa/demo-upload-2026-11-27.md)。历史报告内提到的完整替换备份保留在本机，没有重复上传；前后截图、结果和必要日志随分支保留。

仍需关注：

- 本次没有补齐音效、持久化存档或完整菜单设置，这些仍是后续开发项目。
- 历史短样本包含孤立长帧；新环境并未通过稳定 60 FPS 的完整性能验收。
- 继承的固定头部跑步素材仍有主程已看过预览并接受的严格像素一致性未通过项，详见 [fix22 报告](../assets/characters/elias_final/source/final_move/fix22/report.md)。这些与游戏逻辑测试分别记录。
- 自动测试、截图采集不代替首次玩家盲测和真人手感确认。
