# 阶段 5 执行单：已知问题收尾与总验收（2026-11-04）

> **给 Codex：** 这是 `CODEX_TASK_slice-review-2026-11-03.md` 第 6、7 节的执行单。两者冲突时以本文件为准。工作约定仍按原任务书第 0 节：不提交、不推送、不切分支、不改 `CLAUDE.md`、`project.yaml`、`.gitignore`、`exports/`、`production/session-logs/`、根目录 `project.godot`。阶段 4 已提交为 110f5a4。
>
> **范围上限：** 做能满足验收的最简版本。不加新系统、新类、配置文件。不改 Elias 的动作和尺寸。所有决定已写明，不要反问；确实走不通时停下，写明原因。

## 1. #3 贴图重叠（D7）

**目标：** 身体相碰时，敌人前缘贴图盖住 Elias 不超过 3 px（原 7–20 px）。

- 只加宽 `body_ratio.x`：`game/enemies/hound/hound.gd`（1.05）、`game/enemies/bulwark/bulwark.gd`（1.15），变体场景若覆盖此值也要同步。高度不动。Elias 不动。
- 先在 `enemy_body_checks.gd` 写测试：用 manifest 帧的不透明像素，测 Elias 贴住猎犬、Bulwark 正面时的贴图重叠量，保存红灯。
- 取满足目标的最小值。**加宽会影响以下行为，必须都仍成立：** 能跳过猎犬、从头顶滑开、滑铲停在身体前并受保护、被压住时的重叠与分开、两只猎犬排队、R6 的 C2/C3、R2 伏击位置。任何一项被破坏，就减小加宽量，并在报告里写明最终重叠量和取舍。
- 重拍 `production/qa/evidence/enemy-body-blocking/` 全部截图（覆盖原文件），打开查看。

## 2. #4 炮弹受击证据

运行 `game/tests/capture_shot_reaction.gd`（真实窗口），输出到 `production/qa/evidence/elias-shot-reaction/`。脚本因后续改动跑不通时只修脚本。打开确认能看到地面和空中两种受击、爆点效果。

## 3. #5 素材总览图

重新生成 `assets/environment/kit_v1/previews/pre_kit_sheet.png` 和 `mem_kit_sheet.png`，用 `assets/environment/kit_v1/source/scripts/` 里现有的生成脚本。

- 只有这两张图可以变化。运行后用 `git status` 确认没有改动 kit 部件或其他预览图；有改动就还原，并改用只生成这两张图的方式。
- 现有脚本跑不通时，写一个只读取现有部件的小脚本拼图，放在 `assets/environment/kit_v1/source/scripts/`，并说明原因。
- 打开确认里面是新舱盖。

## 4. #6、#7 v0.28 开场两套测试

**只排查，不修，不删，不跳过。**

- `foreground_freight_checks`（2/9 失败）：找到失败的直接原因，是测试过时、开场被改过、还是真实缺陷。
- `foreground_motion_checks`（卡死）：设短超时运行，确定卡在哪一步、为什么。
- 写进报告：原因、证据（文件和行号）、建议（修复 / 隔离 / 保留），以及修复的大致规模。

## 5. 总验收测量

**帧耗时和输入延迟。** 写一个小脚本 `game/tests/measure_slice_perf.gd`，在真实窗口运行，不用 headless：
- 在 R1–R8 各停留并走动约 5 秒，记录平均、95 分位、最差帧耗时，以及超过 16.7 ms 和 33.3 ms 的帧数；
- 输入延迟：从注入按键到状态首次改变的物理帧数，测跳跃、攻击、滑铲、切层；
- R4、R6、R7 分别测一次战斗或大量特效下的结果；
- 输出 CSV 到 `production/qa/evidence/slice-review-2026-11-03/stage-5/`。

根据结果判断剩下的"卡顿"属于哪一类（掉帧、输入延迟、动画节奏），写进报告。不做优化。

## 6. 文档同步

- 新建 `production/qa/known-issues-2026-11-04.md`，列出 11-02 清单每一项的最新状态，以及本轮新增的遗留项：
  - Elias 动作修改（跑停、跳跃腿部、三段攻击），已由主程延后，需 `sprite-gen`；
  - 音频系统和音效缺失（清单见阶段 3 报告）；
  - 首次玩家试玩未做；
  - 美术缺件（R1 隔断、R4 埋堵重复板纹、R4 屋顶上方天空直边、R8 暖灯）；
  - `reachability_checks` 必须加 `--fixed-fps 60`。
- 核对 `game/README.md` 的通关说明与现状一致（R4 断层、R7 新流程、结束画面），不一致就改。
- 核对 `design/levels/vertical-slice-outer-core.md` 的 P2、P4、R7、R8 与现状一致。

## 7. 总验收清单

在报告里逐条对照原任务书第 7 节，每条写"通过 / 未通过 / 待主程"和依据。全量回归由 Claude 在沙箱外运行，这一条写"待 Claude"。

## 8. 检查与汇报

Codex 只跑这些，输出存 `.scratch/stage5-red.txt`、`.scratch/stage5-green.txt`：

`enemy_body_checks`、`combat_checks`、`hound_interaction_checks`、`vertical_slice_checks`、`room_readability_checks`、`slice_route_playthrough`（约 2 分钟，要等它跑完）。

最后写 `production/qa/slice-review-2026-11-03-stage5.md`（中文）。做完就停。
