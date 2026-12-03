# Demo 上传验证 · 2026-11-30

2026-12-03 后续快照：最新本机成品的贴图、办公室与接缝清理说明见[更新记录](../../docs/demo-update-2026-11-30.md#final-cleanup-2026-12-03)，[19 套新验证结果与原始日志](evidence/demo-final-2026-12-03/results.json)另存。本文历史失败结果保留。

后续修复：本文保留上传快照的原始失败记录；根因定位、修复及新回归结果见 [移动桥命中震停修复](hitstop-fix-2026-11-30.md)。下文的“尚未完成根因定位”描述的是本次上传时的状态。

目标为已有的 new-demo 分支；上传前远程头为 9df58380c55e2b6aa8aba243ebd8272eeba3d1e0，与本地父提交相同。本次按正常追加提交上传，保留全部已有历史。

运行入口为 game/project.godot，验证引擎为 Godot 4.7.2 / GL Compatibility。当前源码与桌面 Demo 的功能代码一致；配置差异仅为编辑器格式化及默认设置的显式保留。最新 R1 检查确认两个世界各只有一台中间壁挂电视。

## 本次检查

25 套逻辑和场景检查通过，使用 --headless --fixed-fps 60。路线与追击回归设置玩家无敌、按需停用无关敌人，用于验证触发和可通行性，不作为真人难度或性能验收。

| 检查 | 实际输出 |
| --- | --- |
| office_model_checks | OFFICE MODEL CHECKS PASSED (56), failures=0 |
| independent_world_checks | INDEPENDENT WORLD CHECKS PASSED (24), failures=0 |
| memory_machine_route | MEMORY MACHINE ROUTE PASSED (12), failures=0 |
| bulwark_hatch_chase_checks | BULWARK HATCH CHASE CHECKS PASSED (9), failures=0 |
| refuse_hatch_checks | REFUSE HATCH CHECKS PASSED (24), failures=0 |
| encounter_activation_checks | ENCOUNTER ACTIVATION CHECKS PASSED (10), failures=0 |
| pursuit_recovery_checks | PURSUIT RECOVERY CHECKS PASSED (7), failures=0 |
| stair_walk_layer_checks | STAIR WALK LAYER CHECKS PASSED (12), failures=0 |
| layer_state_checks | LAYER STATE CHECKS PASSED (2956) |
| layer_fx_depth_checks | LAYER FX DEPTH CHECKS PASSED (38), failures=0 |
| puzzle_feedback_checks | PUZZLE FEEDBACK CHECKS PASSED (74) |
| room_readability_checks | ROOM READABILITY CHECKS PASSED (76) |
| slice_route_playthrough | SLICE ROUTE PLAYTHROUGH PASSED (52) |
| vertical_slice_checks | VERTICAL SLICE CHECKS PASSED (74) |
| enemy_body_checks | ENEMY BODY CHECKS PASSED (47) |
| hound_interaction_checks | HOUND INTERACTION CHECKS PASSED (108) |
| variant_and_feel_checks | VARIANT AND FEEL CHECKS PASSED (55) |
| combat_checks | COMBAT CHECKS PASSED (45) |
| defense_checks | DEFENSE CHECKS PASSED (51) |
| material_registration_checks | REGISTRATION AUDIT pairs=88 shared_chassis=35; MATERIAL REGISTRATION CHECKS PASSED (1487), failures=0 |
| foundation_texture_checks | FOUNDATION TEXTURE CHECKS PASSED (2298), failures=0 |
| visual_environment_checks | VISUAL ENVIRONMENT CHECKS PASSED (137), failures=0 |
| scene_revision_checks | SCENE REVISION CHECKS PASSED (54), failures=0 |
| r1_natural_prop_checks | R1 NATURAL PROP CHECKS PASSED (49), failures=0 |
| room_return_visibility_checks | ROOM RETURN VISIBILITY CHECKS PASSED (10084), failures=0 |

## 实时移动桥已知问题

此项使用 --headless --max-fps 60，独立于固定帧检查。当前结果为：

- FAIL: impact 18 has no teleport
- FAIL: impact 18 resumes without a jump
- FAIL: impact 19 resumes without a jump
- MOVING BRIDGE HITSTOP CHECKS FAILED 3/427

从上次上传提交精确导出的 game 基线，本次对照结果为：

- MOVING BRIDGE HITSTOP CHECKS PASSED (423; 20 impacts)

历史记录已出现过本机间歇性的震停恢复位移失败。此次保留失败结果及基线对照，不将整批验证描述为全部通过；该问题尚未完成根因定位。见 [上次基线与修改版多次对照](demo-upload-2026-11-27.md)。

## 提交范围

- 当前游戏脚本、着色器、翻译、6 个可编辑 3D 办公房间及生成入口。
- 新增回归检查、最新更新说明，以及各轮的画面对照和验证记录。
- 截图沿用仓库已有 Git LFS 规则；不提交 .godot 缓存、引擎程序、本机备份或压缩包。
- 本次只推送 new-demo，不合并到其他分支。

[当前版本改动及运行方法](../../docs/demo-update-2026-11-30.md) · [原始结果](evidence/demo-upload-2026-11-30/results.json)
