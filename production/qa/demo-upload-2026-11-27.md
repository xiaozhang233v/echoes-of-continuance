# new-demo 上传副本验证

日期：2026-11-27。基线为远程 `demo` 的 `66a29c501c49fde4e9ac2c4fb842fce2596320e3`。Godot 4.7.2 / GL Compatibility。

## 自动检查

首批 17 套检查中 16 套通过，1 套存在与基线相同的时序敏感失败。逻辑检查使用 `--headless --fixed-fps 60`；移动桥顿帧检查依赖真实时钟，单独使用 `--headless --max-fps 60`。

| 套件 | 结果 | 实际输出 |
|---|---|---|
| `room_return_visibility_checks` | 通过 | ROOM RETURN VISIBILITY CHECKS PASSED (10084), failures=0 |
| `room_return_input_checks` | 通过 | ROOM RETURN INPUT CHECKS PASSED (302), failures=0 |
| `r1_natural_prop_checks` | 通过 | R1 NATURAL PROP CHECKS PASSED (79), failures=0 |
| `visual_environment_checks` | 通过 | VISUAL ENVIRONMENT CHECKS PASSED (156), failures=0 |
| `camera_pixel_checks` | 通过 | CAMERA PIXEL CHECKS PASSED (4) |
| `motion_feel_checks` | 通过 | MOTION FEEL CHECKS PASSED (575) |
| `vertical_slice_checks` | 通过 | VERTICAL SLICE CHECKS PASSED (74) |
| `slice_route_playthrough` | 通过 | SLICE ROUTE PLAYTHROUGH PASSED (52) |
| `layer_state_checks` | 通过 | LAYER STATE CHECKS PASSED (2836) |
| `puzzle_feedback_checks` | 通过 | PUZZLE FEEDBACK CHECKS PASSED (78) |
| `room_readability_checks` | 通过 | ROOM READABILITY CHECKS PASSED (75) |
| `reachability_checks` | 通过 | REACHABILITY CHECKS PASSED (2818; 561 attempts) |
| `enemy_body_checks` | 通过 | ENEMY BODY CHECKS PASSED (47) |
| `combat_checks` | 通过 | COMBAT CHECKS PASSED (45) |
| `variant_and_feel_checks` | 通过 | VARIANT AND FEEL CHECKS PASSED (55) |
| `background_seam_checks` | 通过 | BACKGROUND SEAM AUDIT: 0 observations {  }, 9 accepted |
| `moving_bridge_hitstop_checks` | 本机间歇失败，见下文 | FAIL: impact 20 resumes without a jump；MOVING BRIDGE HITSTOP CHECKS FAILED 1/415 |

11 月 27 日地基回修后重新运行的 6 套检查全部通过：

| 套件 | 结果 | 实际输出 |
|---|---|---|
| `foundation_texture_checks` | 通过 | FOUNDATION TEXTURE CHECKS PASSED (2298), failures=0 |
| `visual_environment_checks` | 通过 | VISUAL ENVIRONMENT CHECKS PASSED (156), failures=0 |
| `r1_natural_prop_checks` | 通过 | R1 NATURAL PROP CHECKS PASSED (79), failures=0 |
| `vertical_slice_checks` | 通过 | VERTICAL SLICE CHECKS PASSED (74) |
| `room_return_visibility_checks` | 通过 | ROOM RETURN VISIBILITY CHECKS PASSED (10084), failures=0 |
| `slice_route_playthrough` | 通过 | SLICE ROUTE PLAYTHROUGH PASSED (52) |

## 移动桥检查的原版对照

首批在第 20 次受击的 `resumes without a jump` 断言失败。保留首次失败，再分别对基线和上传副本独立运行三次，未修改测试与受击逻辑：

| 对照 | 次数 | 结果 |
|---|---|---|
| 原版 demo | 1 | FAIL: impact 20 resumes without a jump；MOVING BRIDGE HITSTOP CHECKS FAILED 1/417 |
| 上传副本 | 1 | FAIL: impact 18 resumes without a jump；MOVING BRIDGE HITSTOP CHECKS FAILED 1/415 |
| 原版 demo | 2 | MOVING BRIDGE HITSTOP CHECKS PASSED (419; 20 impacts) |
| 上传副本 | 2 | MOVING BRIDGE HITSTOP CHECKS PASSED (415; 20 impacts) |
| 原版 demo | 3 | FAIL: impact 19 resumes without a jump；MOVING BRIDGE HITSTOP CHECKS FAILED 1/423 |
| 上传副本 | 3 | FAIL: impact 19 resumes without a jump；MOVING BRIDGE HITSTOP CHECKS FAILED 1/427 |

两份版本均出现一次通过、两次相同类型失败，因此保留为本机已知的间歇检查问题。本记录不把整批检查写成全绿，也不以复测覆盖首次失败。此轮没有修改物理、顿帧实现或容差。该问题的根因尚未完成定位。

## 画面、布局和范围

- 基线与地基最终回修后的全部 **65 个静态碰撞体**，矩形和碰撞层位逐项一致。
- 上传副本完成 R1–R8 两层及窗景、电缆的 **19 张实际窗口采集**，没有脚本或着色器编译错误；仓库保留 4 张代表性最终图，完整采集保留在本机。
- [最终 R1](evidence/demo-upload-2026-11-27/final/r1-present.png)、[R3 记忆层](evidence/demo-upload-2026-11-27/final/r3-memory.png)、[R7](evidence/demo-upload-2026-11-27/final/r7-present.png)、[R8](evidence/demo-upload-2026-11-27/final/r8-present.png)。
- [地基回修](foundation-polish-2026-11-27.md)包含与用户指出问题一致位置的前后图，确认左侧黑色剪影消失，原图细节恢复。桌面实际工程的新增 2298 项检查也通过。
- 玩家、敌人、镜头、角色贴图与 manifest 沿用远程 demo；项目配置保留明确的 60 Hz 与英语回退。
- 本机窗口日志有 shader-cache 用户目录写入提示；个别既有检查退出时有资源清理诊断，原始日志保留。这些与脚本／着色器编译错误分别记录。
- 自动采集脚本会定位角色并停用敌人，便于比较画面；不能据此宣称真人通关、输入延迟或稳定 60 FPS 已验收。

[原始结果与日志](evidence/demo-upload-2026-11-27/) · [与原版的逐项变化](../../docs/demo-update-2026-11-26.md)。
