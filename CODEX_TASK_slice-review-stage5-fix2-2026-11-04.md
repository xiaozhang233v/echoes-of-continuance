# 阶段 5 第二次返工单（2026-11-04）

> **给 Codex：** 不提交、不推送、不切分支。只改 `game/tests/plunge_pulse_checks.gd` 并更新报告，不改游戏代码。

全量回归里 `plunge_pulse_checks` 失败两项：`P1: the landing locks him 14 ticks (0)`、`P3: Elias lands as usual, no deflect`。

原因：两处测试把猎犬放在 x=660，Elias 在 x=600 下砸，中心相距 60 px。猎犬加宽到 108 px 后，两者半宽之和是 70 px，Elias 改为落在猎犬头上弹起，不再落地。这是测试布置过时，游戏行为符合规则。

修法：在 `test_plunge_landing()` 和 `test_plunge_reactions()` 里，把贴近的猎犬放到紧贴 Elias 落点外侧、仍在落地判定框内的位置，用身体尺寸计算，不写死，例如 `600.0 + p.body_size.x / 2.0 + hound.body_size.x / 2.0 + 2.0`。需要先生成再改位置的话，就在生成后设置 `global_position`。其他同类布置如果也依赖旧宽度，一并这样改。断言内容不变。

只跑 `plunge_pulse_checks`。在 `production/qa/slice-review-2026-11-03-stage5.md` 补一行说明。
