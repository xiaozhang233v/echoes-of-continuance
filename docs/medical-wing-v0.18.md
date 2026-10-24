# 治疗区与原型实验区完整场景 v0.18.0

2026-10-08。根据用户对 v0.17 的三项反馈修订：桌宽误差、精细美术未覆盖整片背景、两个区域挤在一屏。保持 Godot 2D／2.5D 项目及既有主角。

## 本次结果

- 治疗区宽 1600，原型实验区宽 1650；开场 1280×720 画面完全属于治疗区。出生点至实验区入口 1270，按正常速度约走 5.1 秒。
- 医疗舱、记录终端在治疗区，原型实验台在实验区内部。真实地面、左墙、镜头范围、交互与检查点同步更新；后续转运与液压机关坐标保持一致。
- 新材质连续覆盖两间房的顶棚、墙体、窗内设备、近侧地面和下部结构。原来两个小窗口及简陋前景块退出这两间房的显示路径。玻璃内部保留有限视差，墙壳固定于地面。
- 实验台改为按实际轮廓取样；双层统一可见宽度 306，保持各自原图比例，桌脚落在 y=610，原型独立绘制、拾取后消失。
- 现实层主灯关闭且环境昏暗；记忆层明亮冷青。固定治疗区取样的平均亮度为 0.1358／0.3910，亮度比 2.88。此比值仅为该取样的验收数据。

## 素材与制作

完整房间由内置 imagegen 生成并保存于项目；不是 API／CLI 生成。未制作或修改主角。

- [治疗区双层图集](../game/assets/environment/medical-wing/ward-room-v018.png)
- [实验区双层图集](../game/assets/environment/medical-wing/lab-room-v018.png)
- [本次最终提示词](../game/assets/environment/medical-wing/room-prompts-v018.txt)
- [来源记录](../game/assets/environment/medical-wing/ART_CREDITS.txt)
- [房间绘制与实验台尺寸](../game/opening/medical_wing_art.gd)
- [真实关卡区域与交互坐标](../game/opening/facility_layout.gd)

## 验证

Godot 4.7.2，Compatibility／OpenGL 3.3，RTX 4070 Laptop GPU。自检并实际打开最终截图与行走过程中的代表帧。

| 检查 | 通过项 |
|---|---:|
| 新房间范围与连续地面 | 14 |
| 场景视差 | 56 |
| 双层美术对应 | 17 |
| 设施布局 | 12 |
| 结构对应 | 7 |
| 路径与移动平台 | 50 |
| 第一机关 | 15 |
| 动作 | 38 |
| 战斗 | 45 |
| 防御动作 | 51 |
| 核心移动、交互与存档 | 88 |
| 医疗翼实际渲染 | 18 |
| 全设施外景遮挡 | 42 |
| 总计 | 453 |

新房间检查在修改前复现了 5 项失败，再于修订后全部通过。旧视差测试在瞬移后等待物理相机更新；原本硬编码的出生点验收改用项目检查点。这些调整保持原有断言要求。

导出的 Windows 程序实际输入完整通关：PLAYTHROUGH PASSED，抵达出口 (5086.789,405.9252)，生命 5。验证不修改玩家存档。

[实际导出包路线记录](../production/qa/evidence/medical-wing-v018/exported-playthrough.log) · [房间截图与渲染检查](../production/qa/evidence/medical-wing-v018/medical_wing_render_checks.log)

## 查看

[13 秒实际行走、拾取与切层预览](../production/qa/evidence/medical-wing-v018/medical-wing-v0.18.webp)。游戏以 60 帧固定步进录制，预览以每秒 10 帧采样，共 130 张源帧；没有为录制赠予原型。

[Windows 试玩程序](../builds/EchoesOfContinuance-v0.18.0/EchoesOfContinuance.exe)。选择 Begin / New game 从新的治疗区开场查看；继续存档会从已有检查点开始。

本次完整覆盖治疗区与原型实验区；更右侧转运、维修与液压区仍保留既有美术。当前工作区未提交、未推送。最终艺术风格仍可继续依据试玩反馈调整。
