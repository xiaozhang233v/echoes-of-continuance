# 取消空中斩和下砸（2026-11-04）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图。主程决定切片里取消空中斩和下砸。最简改法：加一个开关，不删现有代码和素材，v0.28 开场和其他角色行为不变。不要动 `assets/characters/elias_final/`，那里有另一项工作在进行。

## 改动

- `game/player/player.gd` 加 `@export var air_moves_enabled := true`，`game/player/player_texel1.tscn` 设为 `false`。
- 关闭时：
  - `request_plunge()` 返回 `false`；
  - 空中按攻击什么都不发生，不进入攻击状态，不消耗输入，不播动画；
  - 落地后不会自动补出攻击（空中按的攻击不缓冲到地面）；
  - 二段跳、切层、地面攻击都不变。
- `game/slice/slice_world.gd` 的按键说明里去掉下砸和空中攻击，新文字走 `tr()`。按 `↓ + J` 在空中也什么都不发生。
- `game/README.md`、`design/gdd/enemies.md` 或其他文档如果把下砸写成必要解法，同步改；检查关卡流程和提示里有没有依赖它们。

## 测试

- 新增 `game/tests/air_moves_off_checks.gd`：切片玩家空中按攻击、`↓ + J`，状态和 `combo_step` 都不变，血量和敌人不变，落地后不出招；地面三连击仍可用。先在旧代码上看到失败。
- `plunge_pulse_checks`、`hound_interaction_checks`、`variant_and_feel_checks`、`capture_*`：涉及空中斩和下砸的部分，在测试里把 `air_moves_enabled` 打开后继续跑，断言不放宽，保证代码还能用。
- 跑这些套件和 `slice_route_playthrough`（等它跑完），输出存 `.scratch/air-moves-green.txt`。全量回归由 Claude 运行。

中文汇报，做完就停。
