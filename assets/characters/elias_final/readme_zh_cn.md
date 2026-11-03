# Elias 最终版（final）

主角 Elias 的最终动作集：Dead Cells 式像素风，共 35 个游戏片段。设计、Godot 素材和全部源文件都在这一个文件夹里。

**2026-10-26：人物高度从 88 改成 120 美术像素。** 主程定的，世界画布 1280×720，一个美术像素对应一个画布像素。画和时长都没改，只是从同一批高清原画用更细的像素重新导出，`godot/` 里现在是 120 版。88 版可以用参数重建，见 [source 说明](source/readme_zh_cn.md)。

最终版定于 2026-10-08，开发时叫 v13：

- **形象：** 就是 v6，131 张 v6 原画一张没改。
- **奔跑：** v6 的 16 张递归补帧到 48 张（16 → 32 → 48），每 tick 一张，不再抖。
- **其他动作：** 在 81 处换姿势的地方补了 243 张中间帧，总时长和攻击判定时间不变。

## 目录

| 目录 | 大小 | 内容 |
|---|---|---|
| [`godot/`](godot/readme_zh_cn.md) | 2.1 MB | **直接导入 Godot 4.7.2 用的素材**（120 像素版）：41 张人物条图、23 张特效和光弹、`manifest.json` |
| [`design/`](design/readme_zh_cn.md) | 32 MB | 设计资料：基准立绘、关键姿势、攻击概念、调色板、跑步骨架、动作总表，以及最终版的预览 GIF 和对照视频 |
| [`source/`](source/readme_zh_cn.md) | 约 170 MB | sprite-gen 原画行、48 张奔跑、中间帧、构建和导出脚本，可以从这里重建 `godot/` |

`design/` 和 `source/` 各有一个 `.gdignore`，Godot 只会导入 `godot/`。`source/out_final/` 是构建中间产物，已被 `source/.gitignore` 排除，不进 git。

## 在 Godot 里使用

1. 纹理过滤设为 Nearest，关闭 mipmap；
2. 每帧 228 × 135 像素，轴心 (114, 133)，节点缩放 1（1280×720 世界画布）；
3. 按 `manifest.json` 播放：每帧显示多少 tick（60 tick/秒）、下一个片段、事件和特效叠加层。

详见 [godot 说明](godot/readme_zh_cn.md)。这些素材还没接入游戏代码。

## 先看什么

- `design/previews/all_moves_v6_vs_final.mp4`：全部动作，v6 与最终版并排；
- `design/previews/run_v6_vs_32_vs_48.mp4`：奔跑三版对照；
- `design/previews/clips/`：34 个片段的 GIF（88 版，动作和时长与 120 版相同）。

## 清理记录

整理这个文件夹时，删掉了 v7–v12 的试验版本、旧导出和旧预览，共 17 个文件夹、20 个脚本，都移到了 Windows 回收站，可以还原。清单见 [art/cleanup/2026-10-08-elias-final-cleanup.json](../../../art/cleanup/2026-10-08-elias-final-cleanup.json)。
