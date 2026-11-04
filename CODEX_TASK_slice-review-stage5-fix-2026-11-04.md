# 阶段 5 返工单（2026-11-04）

> **给 Codex：** 工作区已有阶段 5 改动，在此基础上修。不提交、不推送、不切分支。只做这一项。

## Bulwark 宽度用 120 px，陷阱测试放宽等待窗口

上一轮把 Bulwark 退到 112 px，是因为 120 px 时 `vertical_slice_checks` 的 `the open hatch drops it` 超时：`until(..., 120)` 的等待上限是 120 帧，120 px 宽的身体要到第 128 帧才落下。

这不是陷阱解法被破坏，只是脚本等待上限太紧：Bulwark 仍然会掉下去，只晚约 0.15 秒。把 3 px 目标让给一个等待常数不划算。

- `game/enemies/bulwark/bulwark.gd`：`body_ratio.x` 改为 `1.35`（120 px）；
- `game/tests/vertical_slice_checks.gd`：只把这一条断言的等待上限改成 `150`，断言内容不变，注释写明原因；
- 确认盖板在 Bulwark 落下前不会关闭，陷阱提示、绕后和重生断言全部通过；
- 确认 `enemy_body_checks` 的 Bulwark 重叠不超过 3 px，全部通过。

重拍 `production/qa/evidence/enemy-body-blocking/10-bulwark-holds-at-elias-shift-0px.png`，打开确认。

## 检查与汇报

只跑 `enemy_body_checks`、`vertical_slice_checks`、`room_readability_checks`。全量回归由 Claude 运行。

更新 `production/qa/slice-review-2026-11-03-stage5.md` 和 `production/qa/known-issues-2026-11-04.md`：把 Bulwark 结论改成最终值，取舍段落按新情况重写，不要留下与结果矛盾的旧结论；第 7 节对应行同步。
