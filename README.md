# Echoes of Continuance v0.28.0

当前可玩版本是 **v0.28.0**。Windows 运行包与完整源码归档见 [GitHub Release](https://github.com/xiaozhang233v/echoes-of-continuance/releases/tag/v0.28.0)。

这是 Godot 4.7.2 / GDScript 制作的开场原型，包含治疗区、连接长廊、原型实验区、可行走双跑楼梯和压力桥谜题。现实层与记忆层共用结构坐标，物体状态、光照与破损区分两层。

## 本版场景

沿用像素色块与成组明暗的材质方向，收整地基裂纹的重复感，补充墙角、墙根和设备接触阴影，加强楼梯及平台边缘，压暗前景运输带下侧。

![现实层实机画面](production/qa/evidence/art-v028/after/13-stairs-present.png)

![记忆层实机画面](production/qa/evidence/art-v028/after/13-stairs-memory.png)

## 运行

下载 Release 中的 EchoesOfContinuance-v0.28.0-Windows.exe 后直接运行，无需安装 Godot。新游戏从治疗区开始；继续游戏会使用已有检查点。

| 操作 | 按键 |
| --- | --- |
| 移动 | A / D，或方向键左右 |
| 跳跃、从地面跳上楼梯 | Space |
| 从楼梯及其平台下落 | S / 方向键下 |
| 切换现实层与记忆层 | Q |
| 互动 | E |
| 连击 | J |
| 闪避 | Shift |
| 防御推击 | K |
| 折叠任务栏 | T |
| 暂停 | Esc |

双跑楼梯跳上后使用左右移动；到转折平台后向左走即可进入上跑。

## 工程与素材

用 Godot 4.7.2 打开 game/project.godot。项目使用 GL Compatibility 渲染。导出 Windows 程序时，在 Godot 导出设置中配置本机的 Windows 导出模板；项目内的自定义模板路径是原制作环境的路径。

- game/：游戏工程、所需素材及检查脚本。
- docs/art-v0.28.md：当前场景调整说明。
- game/assets/environment/facility-v7/ART_CREDITS.txt：素材来源。
- production/qa/evidence/art-v028/：v0.28 实机截图与验证记录。
- Release 的源码 ZIP：与本地 v0.28 交付相同的完整归档。

本版验证记录包含 769 项逻辑检查、314 项实机/渲染检查和导出程序完整通关。素材图集保留原始生成结果及完整提示词。
