# 医疗区与原型实验区美术样板 v0.17.0

日期：2026-10-08。基线：codex/opening-demo / ea2b93f1dbf602c6d973c21f6246acca78ee31f8。当前改动未提交、未推送。

本次按[第四版概念图](art/concepts/medical-lab-dual-world-v4.png)制作并接入 Godot 的第一组场景样板，范围为开场治疗区与原型实验区。保持既有 2D／2.5D 工程，没有引入三维引擎流程或角色模型。后续转运段、维修井和出口仍使用既有美术。

## 已实现

- 横向打开的空医疗舱：完整冷蓝 Memory／积尘磨损 Present。
- 原型实验台：夹具、支撑柜、工作灯；原型由游戏状态独立绘制，拾取后移除，实验台保持存在。
- 玻璃后的治疗设备室与实验设备室：独立后景，镜头移动只改变窗内采样，窗框保持固定；无外景泄漏。
- 厚窗框、梁柱、管线、墙板与暴露线槽，前景低矮构件沿既有视差运动。
- 现实层主照明关闭，保留微弱备用电源指示和局部工作灯；记忆层保留明亮冷青科技感。
- 现实层与记忆层共用建筑位置、地面和交互位置。主角参考只影响现实层的材质语言。
- 原碰撞、相机、玩家模型和 HUD 没有修改；下游恢复供电不会点亮隔离治疗翼。

## 文件与素材

| 用途 | 文件 |
|---|---|
| 原生分层建筑与部件绘制 | [medical_wing_art.gd](../game/opening/medical_wing_art.gd) |
| 双层医疗舱与实验台图集 | [paired-props.png](../game/assets/environment/medical-wing/paired-props.png) |
| 双层内部设备室图集 | [paired-recesses.png](../game/assets/environment/medical-wing/paired-recesses.png) |
| 部件最终提示词 | [generation-prompt.txt](../game/assets/environment/medical-wing/generation-prompt.txt) |
| 设备室最终提示词 | [recess-generation-prompt.txt](../game/assets/environment/medical-wing/recess-generation-prompt.txt) |
| 素材来源记录 | [ART_CREDITS.txt](../game/assets/environment/medical-wing/ART_CREDITS.txt) |

两张新图集由内置 imagegen 生成。建筑框架、窗口遮罩、视差、状态装置和前景仍由 Godot 绘制，不把概念图直接铺成整屏背景。

## 验证

环境：Godot 4.7.2.stable.official.ed1daf0bf，Windows，Compatibility / OpenGL 3.3，RTX 4070 Laptop GPU。

| 检查 | 结果 |
|---|---|
| medical_wing_render_checks | 13 项通过；真实截图检查明暗、取物、供电隔离、范围边界及坍塌源 |
| scenery_checks | 56 项通过 |
| era_art_checks | 17 项通过 |
| facility_checks | 12 项通过 |
| structure_checks | 7 项通过 |
| traversal_checks | 50 项通过 |
| first_puzzle_checks | 15 项通过 |
| facility_render_checks | 30 项通过；实际渲染检查室内不泄漏城市 |
| Windows 导出包完整路线 | PLAYTHROUGH PASSED，到达出口，生命 5 |
| 导入与导出 | 完成，无脚本错误 |

新渲染验收在修改前确实失败：记忆／现实平均亮度比仅 1.10；本版为 2.63。此数值只衡量固定取样区域，不等于整个游戏的照度标准。

一次独立复核发现并修正两处美术边界问题：第一块地板碰撞体跨越多个房间，现按 x=850 分段着色而不切分碰撞；CL-04 坍落源曾被新顶棚覆盖，现于房间外壳之后绘制。两项都先用真实像素验收复现失败，再验证修正通过。

## 画面证据与试玩

- [现实层游戏内截图](../production/qa/evidence/medical-wing-v017/present-gameplay.png)
- [记忆层游戏内截图](../production/qa/evidence/medical-wing-v017/memory-gameplay.png)
- [镜头移动与切层预览](../production/qa/evidence/medical-wing-v017/medical-wing-v0.17.webp)
- [导出包完整路线记录](../production/qa/evidence/medical-wing-v017/exported-playthrough.log)
- [实际渲染验收记录](../production/qa/evidence/medical-wing-v017/medical-render.log)
- [Windows 试玩程序](../builds/EchoesOfContinuance-v0.17.0/EchoesOfContinuance.exe)

短动画为 6 秒、30 帧每秒的录制预览，使用测试初始化以展示移动和切层；它不代替完整路线验证。完整路线验证单独运行，实际通过输入取得原型、搭乘平台、恢复供电并解开液压机关，不瞬移或赠予进度。

这是首批可玩的场景美术样板，后续区域尚未按此风格扩展。人类首次试玩和最终画面风格验收仍由用户评估。
