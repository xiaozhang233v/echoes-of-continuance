# Echoes of Continuance 开场 Demo 实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

> **Execution update 2026-10-02:** User approved implementation and explicitly made the calendar flexible. M1/M2 implementation is now in `game/`; see `docs/demo-playtest.md` for verified results. Original dated rows below are historical planning estimates, not commitments. M3 requires playtest feedback.

**Goal:** 先交付可独立启动、从苏醒到离开研究设施的开场 Demo，再在验证玩法后扩展为 30–45 分钟的开场试玩章节。

**Architecture:** 一个 Godot 2D 工程、一张开场地图、一个跨层共用的玩家节点。Present 与 Memory 使用相同坐标，分别保存地形和交互对象；切换管理器负责目标碰撞检测和原子切换，玩家节点持有生命、朝向和速度。检查点只保存可恢复的稳定进度，不保存战斗中间帧。

**Tech Stack:** Godot 4、GDScript、Godot 原生 2D 节点与信号、Compatibility 渲染器、Git；首个验证平台为 Windows 桌面。采用已验证的同一 Godot 4 稳定版本，准确版本在任务 1 的运行记录中锁定；不默认安装第三方插件或测试框架。

**Spec:** [英文设计基线](../specs/2026-09-21-echoes-of-continuance-design.md)，重点为第 5、7.1、7.2、15、19.7 节；课程交付范围见根目录 `Echoes_of_Continuance_Proposal.docx`。2026-10-02 用户确认先交付可运行的开场 Demo，再扩展到 30–45 分钟。

**Status:** Approved for execution on 2026-10-02. M1/M2 short playable implementation and Windows package are available; see game/README.md and docs/demo-playtest.md. The user explicitly made the calendar flexible. M3 expansion and first-player evaluation remain pending.

## Global Constraints

- 产品正文与游戏内文本 English-first；制作说明使用中文，游戏文本集中到数据文件，便于后续本地化。
- 完整游戏的 10–15 小时是长期设计目标，不作为首个 Demo 的验收条件。
- 两层使用相同坐标；完整身体切换；位置、朝向、动量和生命保留；只存在一个玩家实例。
- 目标被占用时拒绝切换，不造成伤害，不挪动角色；短暂显示局部阻挡轮廓，不透视整间隐藏房间。
- 每次切换重新检查目标；同时检查设备已取得、数据可用、冷却完成与区域权限。
- 一秒切换冷却和约 0.2 秒视觉过渡沿用原设计的暂定值；冷却不作为资源消耗。
- 开场位于外核心研究废墟；此处没有 ARGUS 追捕、主动帮助、语音或对话消息。
- Echo Anchor 是被遗弃的原型；其跨层功能异常，不提供创始人权限；Memory 不是可改变的过去。
- 课程 Demo 包含移动、跳跃、碰撞、待机/移动/跳跃动画、三连击及命中判定、近距离交互、一个双层谜题、HUD、进度保存和失败恢复。
- 先用占位美术；固定能力与数值，不引入等级、装备成长、背包系统或全游戏任务框架。
- 团队成员及贡献记录依据实际工作填写，不预先声称已分配或已完成。

## Review Focus

1. 玩家贴地、靠墙、碰到低顶、空中或站在移动物体旁时切层：合法切换稳定，非法切换无伤害、无位移。任务 2 验证。
2. 同一物理帧出现重复切层请求，或角色在冷却/死亡/读档中：只接受一次合法变更，反馈与实际状态一致。任务 2、5 验证。
3. 重叠攻击区域、多帧接触同一敌人、连击期间切层：一段攻击对同一目标只结算一次，旧层攻击不残留。任务 4 验证。
4. 存档缺失、损坏、版本不支持或路径不可写：安全回到新游戏或最近有效状态，说明保存失败，不崩溃。任务 5 验证。
5. 解谜中途死亡、保存后重开、窗口失焦或长按交互键：不重复奖励、不穿门、不软锁。任务 3、5、6 验证。

## 开场范围和里程碑

**M1 核心灰盒：** 苏醒房间 → 移动与跳跃 → 拾取原型 → 首次切层 → 利用另一层完整通道越过坍塌 → 回到有效坐标。先证明切换规则，允许暂时没有正式美术。

**M2 首个完整 Demo：** 在 M1 上接入近距离阅读/开关交互、三连击、一个损坏维护单位、生命/HUD、检查点与出口。内部首次通关的建议目标为 5–10 分钟；这只是制作目标，不是用户锁定的时长，也不替代后续 30–45 分钟目标。

**M3 开场扩展：** M2 验证后再新增行为模型观察谜题、更多空间组合、节奏与音效、城市及附近聚落远景、通往三条调查线的出口。通过真实首次试玩调整到 30–45 分钟；三条调查线正文、完整聚落和终局不在本计划实施范围内。M3 在 M2 试玩反馈后另写具体关卡任务，避免现在猜测房间数量或用重复内容填时间。

**课程提交包：** 可玩构建、GitHub 源码、简短项目文档、真实贡献记录、3–5 分钟演示幻灯片与演示路线。先实现游戏；发布 GitHub 和具体幻灯片制作随交付阶段执行。

## 两个月排期

以 2026-10-02 为起点，2026-12-02 为首次交付目标。先交付能玩的短版本，再扩展内容；演示要求不能因扩展时长而被挤掉。

| 时间 | 阶段目标 | 可检查的结果 |
|---|---|---|
| 10 月 2–8 日 | 任务 1；统一引擎版本和协作方式 | 可以移动、跳跃、碰撞的苏醒房间 |
| 10 月 9–15 日 | 任务 2；完成 M1 | 原型拾取、合法/非法切层、动量和生命保留、跨层越障 |
| 10 月 16–22 日 | 任务 3–4 | 一个可解谜题、交互提示、三段攻击动画和真实命中 |
| 10 月 23–29 日 | 任务 5；完成首个 M2 通关版本 | 完整短流程、HUD、检查点、保存后重开 |
| 10 月 30 日–11 月 5 日 | M2 外部试玩；制定 M3 关卡任务 | 根据卡点修正规则表达；确定观察谜题和扩展路线 |
| 11 月 6–12 日 | M3 内容扩展 | 加入行为模型观察、空间组合和城市/聚落远景；测量真实游玩时长 |
| 11 月 13–19 日 | 内容冻结、难度/可读性修正 | 首次试玩目标 30–45 分钟；核心回归无阻断问题 |
| 11 月 20–26 日 | 任务 6；打包和课程提交材料 | 独立运行构建、项目说明、贡献记录、3–5 分钟展示初稿 |
| 11 月 27 日–12 月 2 日 | 缓冲和演练 | 修复残留问题、回归最终构建、完成提交检查 |

**排期取舍：** 如果 10 月 29 日仍没有可通关的 M2，优先减少 M3 房间、装饰和演出；保留三连击、切层校验、一个可解谜题与保存恢复。30–45 分钟是扩展目标，需要试玩证据，不能仅靠估算宣布达到。团队每周投入和课程硬性评分要求尚未核实，不把此排期当成已验证的产能承诺。

## 文件职责

所有游戏文件放在 `game/`，保留已有设计与 Word 提案。

| 文件 | 职责 |
|---|---|
| `game/project.godot`、`game/.gitignore` | 入口、输入、窗口与渲染配置；忽略 Godot 缓存及导出结果 |
| `game/player/player.tscn`、`player.gd` | 唯一玩家、移动/朝向/生命/攻击；原生动画节点 |
| `game/opening/opening.tscn`、`opening.gd` | 开场双层地图、出生点、流程旗标、切层校验与反馈 |
| `game/opening/interactable.gd` | 同一近距离交互入口；设备、日志、开关和出口由类型及稳定 ID 区分 |
| `game/opening/maintenance_unit.tscn`、`maintenance_unit.gd` | 固定数值维护单位、受击和接触威胁 |
| `game/ui/hud.tscn`、`hud.gd` | 生命、当前层、冷却、交互提示、阅读与暂停界面 |
| `game/data/text.csv` | 英文提示和日志的翻译键及文本 |
| `game/save_game.gd` | 版本化检查点读写和存档验证 |
| `game/tests/run_checks.gd` | 无第三方框架的原生 headless 回归入口 |
| `game/README.md`、`docs/demo-playtest.md` | 准确启动/导出步骤、版本记录、人工试玩结果与已知问题 |

## Task 1: 可操作的苏醒房间

**Files:** Create `game/project.godot`, `game/.gitignore`, `game/player/player.tscn`, `game/player/player.gd`, `game/opening/opening.tscn`, `game/opening/opening.gd`, `game/tests/run_checks.gd`, `game/README.md`.

**Interfaces:** `class_name EchoPlayer extends CharacterBody2D`; `health: int`, `facing: int`（-1 或 1）、继承的 `velocity: Vector2`；`take_damage(amount: int) -> void`；`signal health_changed(value: int)`、`signal died`。`class_name Opening extends Node2D` 持有玩家引用和两个同原点世界节点。

- [ ] 查明 Godot 可执行文件路径并执行 `--version`，锁定四人共用版本；若没有可用引擎，先说明需要安装/提供路径，不把静态代码检查当运行验证。
- [ ] 建立原生 SceneTree 检查入口；`test_player_movement` 断言按右移输入后 x 增加、释放后停止、跳跃离地、墙体阻挡、落地不穿透、第二个空中跳跃不被接受。先运行并记录预期失败。
- [ ] 实现运动和房间，暂定输入 A/D 或方向键移动、Space 跳跃、E 交互、Q 切层、J 攻击、Esc 暂停；每个动作使用 InputMap。速度/跳跃等手感数值使用导出变量，运行记录区分暂定调参与设计定值。
- [ ] 加入占位待机、移动、跳跃动画状态和跟随镜头。用图形与文字教操作；苏醒医疗标签不提前揭露完整身份。
- [ ] 运行 `& $godotExe --headless --path game --editor --import --quit` 和 `& $godotExe --headless --path game --script res://tests/run_checks.gd`；退出码均为 0，检查入口输出 `ALL CHECKS PASSED`。`$godotExe` 使用上一步查明的完整路径。
- [ ] 编辑器内实玩移动、跳跃和镜头；记录结果后提交本任务实际文件。

## Task 2: 安全的双层切换（M1 核心）

**Files:** Modify `game/opening/opening.gd`, `game/opening/opening.tscn`, `game/player/player.gd`, `game/tests/run_checks.gd`; Create `game/data/text.csv`.

**Interfaces:** Opening 新增 `enum Layer { PRESENT, MEMORY }`、`current_layer: Layer`、`anchor_acquired: bool`；`try_switch_layer() -> bool`；`signal layer_changed(layer: int)`、`signal switch_rejected(reason: StringName)`。请求在物理帧处理，碰撞查询使用玩家实际形状、变换与目标层掩码，排除玩家自身。

- [ ] `test_switch_preserves_state` 断言成功切换前后位置、velocity、health、facing 相等且玩家数量为 1；`test_switch_denied` 覆盖设备未取得、冷却、缺少数据、权限、目标墙和低顶，断言状态不变。先记录失败。
- [ ] 建立 Present/Memory 地形碰撞层；两层地形均可被查询，玩家只与当前层碰撞。切换仅改变当前层显示、玩家碰撞掩码与当前层交互/伤害过滤，不重建玩家。
- [ ] 加入设备拾取后的成功切换、一秒冷却、局部阻挡反馈。完整保留运动状态；短视觉效果不冻结物理或掩盖伤害。
- [ ] `test_dynamic_destination` 在申请切换前改变目标障碍位置，确认使用新的几何结果；`test_repeated_switch_request` 确认同帧重复输入只切一次；覆盖贴地、移动、空中切换及死亡时拒绝。
- [ ] 运行原生回归；手动完成“取得设备 → 进入 Memory → 跨过 Present 坍塌 → 找到空位返回”。当前阶段可用按键交互拾取，任务 3 完善通用提示。
- [ ] 记录暂定切换手感与发现的问题，提交本任务实际文件；M1 至此可独立试玩。

## Task 3: 交互和一个双层谜题

**Files:** Create `game/opening/interactable.gd`, `game/ui/hud.tscn`, `game/ui/hud.gd`; Modify opening、text.csv、run_checks.gd.

**Interfaces:** `class_name OpeningInteractable extends Area2D`; `interaction_id: StringName`, `layer_id: int`, `prompt_key: StringName`; `interact(player: EchoPlayer) -> bool`。Opening 新增 `progress: Dictionary`，仅持有 `anchor_acquired`, `log_read`, `local_power_restored`, `exit_opened` 布尔值，并保持设备状态同步。HUD 的 `set_status(health: int, layer: int, cooldown_ratio: float) -> void` 与 `show_message(key: StringName) -> void` 只负责显示。

- [ ] `test_interaction_scope` 断言超出距离、错误层或按住按钮不重复触发；多个目标重叠时只选择最近目标，同距离按稳定 ID 决定。`test_puzzle_reentry` 断言重复切层/进入房间不会清除已完成进度。先记录失败。
- [ ] 将设备、简短日志、本地电路开关与出口接入同一 E 键交互，提示只在有效范围与层出现。
- [ ] 设计“Memory 完整通道绕过坍塌 → 返回 Present → 操作现存本地电路 → 打开出口”的单一谜题；两层机关状态分别保存，不把 Memory 操作解释为改变历史。
- [ ] 接入生命、层名称、冷却与交互提示；默认隐藏开发调试数值。日志阅读/暂停时冻结游戏输入与世界，关闭后不补发积压输入。
- [ ] 运行回归；手动以正常路线、反向探索与重复操作三种方式通关；记录并提交。

## Task 4: 三连击与短遭遇

**Files:** Create `game/opening/maintenance_unit.tscn`, `game/opening/maintenance_unit.gd`; Modify player、opening、hud、text.csv、run_checks.gd.

**Interfaces:** EchoPlayer 新增 `request_attack() -> void`，`combo_step: int`（0 空闲；1–3 攻击）；维护单位提供 `take_damage(amount: int) -> void`。每段攻击使用独立 hit set，离开攻击窗口即停用伤害区域。

- [ ] `test_combo_sequence` 验证按窗口推进 1→2→3→0、窗口超时回到第一击、不无限延长连段；`test_hit_once_per_step` 验证同目标跨帧重叠只受一次伤害，第二目标仍可受击。先记录失败。
- [ ] 用原生动画控制三个动作及各自命中窗口，固定三段伤害；占位动作也应能区分三击。攻击被死亡、恢复或切层取消时关闭命中区域并清空队列；连击不跨层继续。
- [ ] 加入一个损坏维护单位的短遭遇，作为独立故障威胁；不使用 ARGUS 追捕语义。受伤短暂无敌时间防止逐帧扣血，反馈同时使用形状/动作而非仅颜色。
- [ ] `test_layer_damage_filter` 覆盖错误层攻击不伤害、切层当帧无旧层命中、受伤后切层 health 不变、死亡只触发一次；运行完整回归。
- [ ] 手动观察三段动画与命中时间一致、遭遇可战斗或绕行、受伤和切层效果可读，记录并提交。

## Task 5: 检查点、进度保存与失败恢复

**Files:** Create `game/save_game.gd`; Modify opening、player、hud、text.csv、run_checks.gd.

**Interfaces:** `class_name SaveGame extends RefCounted`; `static write_checkpoint(data: Dictionary, path: String = "user://checkpoint.json") -> Error`；`static read_checkpoint(path: String = "user://checkpoint.json") -> Dictionary`。schema v1 仅保存 `version`、预定义 `checkpoint_id`、任务 3 的白名单布尔 flags；位置和安全层由检查点 ID 映射，不接受存档任意节点/资源路径。

- [ ] `test_save_roundtrip` 验证设备/日志/电路/出口进度一致；`test_bad_save` 覆盖不存在、无效 JSON、错误类型、未知 checkpoint_id、未知版本、不可写路径，返回可处理失败而非崩溃。先记录失败。
- [ ] 设置苏醒、获得设备后的安全落脚点、出口前共三个恢复点；主流程旗标变更写入当前安全检查点。先写临时文件，成功后替换旧档，保存失败保留旧档并提示。
- [ ] 死亡恢复到安全 Present 检查点；生命恢复到默认满值、速度归零、连击与临时伤害状态清除；保留已取得设备和解谜进度。明确此规则仅属于检查点恢复，普通切层绝不回血或归零速度。
- [ ] 提供 New Game / Continue；新游戏明确重置进度。读档先恢复关卡旗标和门，再放置玩家，确保目标安全；敌人及临时机关按该检查点的初始状态重置。
- [ ] `test_recovery_matrix` 覆盖设备前/后、谜题前/后、两个层受伤死亡，以及保存后退出重开；每条路径可继续抵达出口。测试使用独立测试存档名，不能覆盖真实玩家存档。
- [ ] 跑回归并实玩死亡、读档、暂停和失焦；记录并提交。M2 功能到齐。

## Task 6: 试玩与桌面交付

**Files:** Create `docs/demo-playtest.md`; Update `game/README.md`；导出预设在确定实际 Godot 版本后通过该版本建立，输出到被忽略的 `builds/`。

**Interfaces:** 沿用前述入口与回归命令；构建从主场景启动，拥有独立于编辑器的真实存档行为。

- [ ] 将所有自动检查纳入同一个退出码明确的入口；任意断言失败必须退出 1，全部通过才输出成功标记。
- [ ] 运行导入、回归和真实窗口试玩，记录 Godot 版本、Git 提交、环境、步骤、预期/实际结果、问题与复验结果。语法通过不等于可玩通过。
- [ ] 在不依赖编辑器窗口的情况下启动 Windows 导出，验证主流程、三连击、非法切层、死亡、保存后重开与完成出口。
- [ ] README 写明操作、启动、准确引擎版本、检查命令、导出方法、已知限制与资产来源；记录真实团队贡献。
- [ ] 准备可重复的 3–5 分钟展示路线：操作 → 合法/非法切层 → 跨层谜题 → 三连击 → 检查点恢复。幻灯片和 GitHub 提交作为课程交付后续工作，不标记为已完成。
- [ ] 让首次接触关卡的人试玩，记录通关时间、误解和卡点。以反馈决定 M3 的扩展关卡；M2 验收通过后再制定 M3 实施计划。

## 团队协作建议

四个工作包可分配给 Jiahui (Xavier) Lyu、Xingjian (Peter) Zhang、Kai (Ken) Chen、Maoyuan (Thomas) Xu，具体负责人待团队选择：①玩家/战斗，②切层/状态，③关卡/交互/视觉，④HUD/保存/测试与交付。任务 1–2 先固定共享接口，随后各自拥有的场景独立编辑；共同地图由一人集成，减少 `.tscn` 冲突。每周合并一个可运行版本，并据实记录贡献。

## 技术依据与开工前信息

Godot 原生节点与文件接口参考：[2D movement](https://docs.godotengine.org/en/stable/tutorials/2d/2d_movement.html)、[PhysicsDirectSpaceState2D](https://docs.godotengine.org/en/4.5/classes/class_physicsdirectspacestate2d.html)、[runtime saving](https://docs.godotengine.org/en/stable/tutorials/io/runtime_file_loading_and_saving.html)。碰撞查询签名在实际选定的 Godot 4 版本中再次验证，不把文档版本当项目锁定版本。

现有 PATH 和已检查的常见安装/下载目录中未找到 Godot；这不能证明本机没有安装。执行任务 1 时继续定位或由用户提供可执行文件路径。用户给出的两个月周期已纳入以上排期，目标日期为 2026-12-02；它不会改变核心切层规则。

审阅重点：首个 Demo 的流程、M1/M2/M3 边界、暂定键位、检查点恢复规则，以及是否使用当前会话直接执行。此计划尚不代表游戏实现或测试已完成。

