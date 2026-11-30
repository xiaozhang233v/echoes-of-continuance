# 移动桥命中震停修复 · 2026-11-30

修复对象是 R7 移动桥上命中后的冻结与恢复。对照基线为已上传的 new-demo 提交 a7558f2c1eb9e62ba4a0b4951be5bd4684ba6511；本报告记录随后本地修复的验证，不修改上传快照的原始失败结果。

## 根因与改动

实际故障：机关在物理回调中为 sync_to_physics 的 AnimatableBody2D 排队了下一次移动；如果敌人命中发生在该回调之后，仅关闭游戏回调不能取消已排队的移动。下一次同步时桥上移 5px，人物却已经冻结。新增的帧末命中复现器能稳定捕获这种接触位置漂移。

修复在 SliceWorld._freeze_gameplay_callbacks 中，暂停游戏回调前，将移动实体的物理目标重设为当前场景姿态，取消未完成的移动。两世界的桥和闸门一起保持位置，震停结束后原有速度、碰撞和机关状态继续生效。没有更改全局时间缩放、角色操作或两世界机关的独立性。

另一个问题在旧测试：一次渲染轮询可能跨过多个 60Hz 物理帧，旧检查却使用固定的单次轮询位移上限；还可能在桥已经到站时要求继续上升，在 FX 尚未执行渲染更新前检查其衰减。这些会产生误报，不能把旧上传报告的三条失败都认定为实际瞬移。新检查按每个物理帧采样，保留速度上限检查（桥速 × delta + 2px 的人物接触容差；平台为对应速度 × delta + 0.1px），冻结时另检查人物及四个实体必须保持命中位置，容差 0.1px。

## 对照与真实计时检查

同一份增强测试运行在原提交的游戏代码上，失败 **189 / 5023** 项，捕获排队移动导致的冻结漂移。修复后结果如下；全部使用真实计时的 --max-fps，未使用 --fixed-fps。每次 64 次平台命中包含初始 20 次、两世界 × 上升/下降 × 各 10 次帧末命中，以及每种情况到站后的 1 次命中。实际物理步长峰值为人物 5.084px、平台 5.000px，没有冻结时漂移。

| 渲染帧率上限 / 模式 | 平台命中次数 | 检查项数 | 结果 |
| --- | ---: | ---: | --- |
| 15 FPS / headless | 64 | 8839 | 通过 |
| 30 FPS / headless | 64 | 6176 | 通过 |
| 60 FPS / headless | 64 | 4812 | 通过 |
| 144 FPS / headless | 64 | 5072 | 通过 |
| 60 FPS / Intel Iris Xe，真实 OpenGL 窗口 | 64 | 5696 | 通过 |

四个 headless 帧率档合计 **256 次**平台命中；实际显卡运行另外完成 64 次。检查项数随真实计时采样数变化，不是固定用例数。

覆盖两世界升降及到站、角色持续站在桥上、新生投射物冻结、FX/HUD/镜头继续更新、原先停用的敌人保持停用、阅读界面的暂停不被震停解除。

故意注入真实错误作为反向验证：人物跳变 64px 的测试按预期失败 10/5111；平台跳变 64px 的测试按预期失败 7/5018，逐物理帧检查均明确捕获越界。注入开关只存在于测试脚本，不进入正常游戏流程。这些预期失败不计为修复后回归失败。

## 关联回归

以下 9 套使用 --headless --fixed-fps 60，用于验证逻辑与路线，不能替代上述真实计时检查：

| 检查 | 实际结果 |
| --- | --- |
| motion_feel_checks | MOTION FEEL CHECKS PASSED (575) |
| hound_interaction_checks | HOUND INTERACTION CHECKS PASSED (108) |
| variant_and_feel_checks | VARIANT AND FEEL CHECKS PASSED (55) |
| layer_fx_depth_checks | LAYER FX DEPTH CHECKS PASSED (38), failures=0 |
| independent_world_checks | INDEPENDENT WORLD CHECKS PASSED (24), failures=0 |
| memory_machine_route | MEMORY MACHINE ROUTE PASSED (12), failures=0 |
| slice_route_playthrough | SLICE ROUTE PLAYTHROUGH PASSED (52) |
| room_return_visibility_checks | ROOM RETURN VISIBILITY CHECKS PASSED (10084), failures=0 |
| enemy_body_checks | ENEMY BODY CHECKS PASSED (47) |

全部日志已检查 SCRIPT ERROR、SHADER ERROR、解析错误和测试失败。实际显卡运行有本机 user:// 着色器缓存目录无法创建的诊断，测试继续完成；未出现脚本或着色器编译失败。路线类检查按原测试设置使用无敌、受控敌人等条件，不作为真人难度或所有硬件的验收。

## 复验

使用 Godot 4.7.2，从仓库根目录运行：

```powershell
& '你的Godot控制台版.exe' --headless --max-fps 60 --path game --script res://tests/moving_bridge_hitstop_checks.gd
```

帧率矩阵将 60 分别换为 15、30、144；真实窗口检查去掉 --headless 并使用 --rendering-method gl_compatibility。负向检查在命令尾追加 -- --inject-player-jump 或 -- --inject-platform-jump，应以失败退出。

[原始日志与结构化结果](evidence/hitstop-fix-2026-11-30/results.json) · [原上传快照](demo-upload-2026-11-30.md)。Godot 的 [AnimatableBody2D 文档](https://docs.godotengine.org/en/stable/classes/class_animatablebody2d.html)说明同步到物理帧的行为；本报告的具体故障结论来自上述本地复现和 A/B 日志。

## 桌面安装复验

修复已同步到 C:/Desktop/echoes-of-continuance-demo。69 个交付文件逐一通过 SHA-256 对照；原有文件已备份。实际桌面项目导入无脚本或着色器错误，随后以真实计时 60 FPS 运行同一增强测试，通过 5104 项检查 / 64 次平台命中。日志见 installed-import.log 和 installed-60.log。
