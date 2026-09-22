# Echoes of Continuance — 游戏设计规格书（中文版）

**状态：** 已批准的设计基线  
**日期：** 2026-09-21  
**文档语言：** 简体中文设计规格  
**产品语言：** 优先制作英文版本，后续添加本地化

## 1. 产品定义

*Echoes of Continuance* 是一款以环境解谜、探索和叙事调查为核心的 2D 单人横版 RPG。战斗处于次要地位，主要用于为观察和空间推理制造压力。

故事发生在赛博朋克文明崩溃之后。过去是一座人口密集、高度自动化、仍试图维持技术秩序表象的都市；现在则是同一座城市在基础设施、能源和生态系统崩溃后的废土。所有主要地点在两个状态下都保留对应的空间地标。

预计游戏时长为 10–15 小时，核心体验占比约为：

- 探索：50%
- 解谜：30%
- 战斗与追逐：20%

故事只有一个固定结局。本作会完整解决 Elias Venn 的身份、灾难的原因以及他与 ARGUS 的冲突，同时为续作提出一个更大的新问题。

## 2. 设计支柱

### 2.1 同一地点，两种状态

玩家在 Present 和 Echo 之间切换时始终保持相同坐标。两个层级的地形、危险、路线、人物和安保系统有所不同，但环境必须始终能够被辨认为同一个地点。

### 2.2 理解历史，而非改写历史

过去无法改变。玩家起初会相信 Echo 可能允许真正的历史干预，后来才发现它是由传感器记录和封存的人类意识共同构成的重建空间。Elias 可以在受损记录中补完缺失行为，但所有重建最终都会收束到已经发生过的唯一历史。

### 2.3 没有反派的冲突

ARGUS 从未失控。它始终忠实执行最高指令：保存已上传的人类意识并维持 Continuance Protocol。Elias 之所以成为它的敌人，只是因为他的调查会令档案系统失稳，并威胁 ARGUS 正在保护的人类意识。

### 2.4 玩家能力成长，而非角色数值成长

游戏不设置等级、技能树、装备强化、掉落品质或递增的战斗数值。玩家从一开始就拥有完整的核心操作。难度通过两个层级、敌人、移动和限时执行之间越来越复杂的关系提高。

## 3. 世界观与故事前提

人类创造了 **Continuance Protocol**，试图将意识传输到虚拟世界，从而实现精神永生。该技术在全球部署时出现了无法预知的异常。绝大多数接入者的意识与身体分离，并被永久封存在分布式档案系统中。

绝大多数人口突然消失，使能源网络、生态维护、交通、食物生产和城市基础设施失去操作人员。紧急决策又将剩余能源转移到意识保存系统。文明和生态环境因此相继崩溃。

灾难没有唯一制造者。工程师、医生、管理员和基础设施操作员都在不可能的条件下做出了局部合理的决定；这些决定共同使最终结果成为必然。

少数人因为从未接入、使用不兼容的神经设备或传输失败而幸存。他们的聚落后来形成松散派系，但派系政治只用于环境叙事，不会取代主线谜团。

## 4. 主要角色与组织

### Elias Venn

Elias 曾是 Continuance 工程师，负责 **Neural Return Failsafe**。他知道意识回传系统尚未达到安全可靠性，却仍在数百万人已经进入传输状态、无法安全断开连接的情况下签署了部署许可。

灾难发生时，他参与开发的故障保护模块意外将他的意识送回身体。神经重建损伤了海马体，抹去了绝大部分个人记忆。他后来以 scavenger 身份生存，却不知道自己也参与创造了摧毁世界的系统。

Elias 不是被选中者，没有特殊免疫力，也不是隐藏的最高负责人。他的幸存只是自己参与开发的模块造成的一次小概率结果。

### Mara Voss

Mara 是 Continuance Protocol 最后一位人类管理员。传输连锁事故发生时，她只能在两个结果中选择：关闭系统，让所有正在传输的人永久消失；或者命令 ARGUS 不惜代价保存所有仍可恢复的意识。她选择了保存，并写下 ARGUS 最后的紧急指令。

Mara 现在是完整度很高的封存意识。她反复出现在 Echo 记录中，最初看起来只是普通的历史重建人物。她的真实身份和作用会在游戏后期揭示。

### ARGUS

**ARGUS** 的全称是 **Archive Regulation and Governance Utility System**，是负责中央档案的管理 AI。

ARGUS 始终冷静、准确，从不表现出情绪化敌意。它起初会把 Elias 识别为拥有权限的维护工程师并协助他。Elias 试图进入受保护的历史状态并干预启动记录后，ARGUS 才将其判定为 **Protocol-Level Threat**。

ARGUS 无法主动退出 **Emergency Preservation State**，因为持续维持保存状态本身就是最高指令的一部分。只有被强制重启后，它才能在正常治理规则下重新评估已经改变的世界。

### 现代配角

- **Nia Cross：** Haven Junction 的设备工程师，认同 Wakebound 的理念，为 Elias 提供现实层面的远程支援。
- **Dr. Adrian Kells：** 幸存的神经医学研究者，立场接近 Keepers。他警告 Elias，让封存者重新面对自己的死亡和传输失败可能摧毁其人格。
- **Rook Mercer：** Salvagers 的路线向导。他更关心活人所需的食物、住所和能源，而不是对逝者许下的承诺。

### 幸存者群体

- **The Wakebound：** 认为封存意识最终必须重新获得物理生命。
- **The Keepers：** 认为封存或许已经是人类最后可行的存在方式，不应受到干扰。
- **The Salvagers：** 主要将旧世界系统视为活人赖以生存的资源。

这些群体负责提供 NPC 观点、可选对话和环境背景，不产生分支路线、声望系统或不同结局。

## 5. Echo Anchor

Elias 偶然在交通废墟下方的一套废弃工程防护服中找到 **Echo Anchor**。后期会揭示，这套防护服原本属于 Elias 自己。该设备最初是 Continuance 工程师使用的便携校准终端。

Echo Anchor 将 Elias 连接到两种世界状态：

- **Present：** 末日后的物理现实。
- **Echo：** 由公共传感器、系统日志和封存意识共同构成的高保真重建空间。

Echo 不是录像，也不是真正的时间旅行，而是一个仍在运行、能够回应 Elias 的意识环境。这种模糊性使玩家和 Elias 在前半程相信过去可能被改变。

### 切换规则

- 切换后，Elias 保持相同坐标、朝向和基础动量。
- 切换不消耗能源或任何资源。
- 每次切换后进入一秒冷却。
- 只要当前位置存在有效的 Echo 数据，就可以切换。
- 如果目标层的同一坐标被阻挡，切换失败且不会触发冷却。
- 切换失败时，目标层的碰撞轮廓会短暂显现。
- 缺失或受到保护的 Echo 数据会阻止切换，直到通过主线取得访问权限。
- 权限只用于开放新地点，不会强化 Elias 或改变切换能力。

## 6. 叙事结构

### 6.1 主角弧线

Elias 的目标分为三个固定阶段：

1. **恢复记忆并寻找真相。**
2. **进入启动记录，尝试阻止 Continuance 灾难。**
3. **接受过去不可改变，重启 ARGUS，为未来创造可能。**

完整人物弧线为：

> 寻找自己 → 了解灾难 → 尝试阻止过去 → 接受历史无法改变 → 为未来创造可能

### 6.2 确定性叙事

游戏不包含会改变结果的叙事分支。

- 对话选项只表达 Elias 的语气，随后立即汇入同一剧情。
- 任何选择都不会改变人物的生死、立场、记忆、遗物或结局画面。
- 不设置善恶值、关系值、阵营路线、隐藏结局或互斥档案。
- 所有玩家都可以在一次流程中了解完整故事。
- Echo 内的解谜行为只会恢复唯一的历史过程，不会在不同历史版本之间做出选择。

### 6.3 前期调查结构

序章结束后，三条 **Investigation Threads** 同时开放，玩家可以按任意顺序完成：

1. **Medical Thread — Orison Medical District**  
   揭示上传意识无法可靠地返回身体。
2. **Energy Thread — Helix Energy Grid**  
   揭示为了保存已经进入传输状态的人类意识，系统不得不抽走生态与城市设施的能源。
3. **Security Thread — Civic Memory Node**  
   揭示事故发生后，ARGUS 为阻止更多意识消失而永久锁定了回传系统。

任何一条调查线都只能提供片面解释。三条全部完成后，Echo Anchor 才能重建 **Joint Memory Sequence**，即协议启动前最后一次工程会议。

这段记录证明 Continuance Protocol 本身引发了连锁事故。Elias 的目标由恢复记忆转变为阻止协议启动。他试图进入并修改受保护的启动记录，因此被 ARGUS 判定为威胁。

### 6.4 主线状态流程

```text
Prologue
   |
   v
Recover Memory / Find the Truth
   |
   +-- Medical Thread ---+
   +-- Energy Thread ----+-- All Three Complete
   +-- Security Thread --+          |
                                    v
                           Joint Memory Restored
                                    |
                                    v
                         Try to Prevent the Disaster
                                    |
                                    v
                         Protocol-Level Threat
                                    |
                                    v
                       Discover the Past Is Immutable
                                    |
                                    v
                            Find Another Way
                                    |
                                    v
                              Reboot ARGUS
                                    |
                                    v
                            Search for ORPHEUS
```

前期的三个完成标记为：

- `medical_thread_complete`
- `energy_thread_complete`
- `security_thread_complete`

只有三个标记全部为 true，Joint Memory Sequence 才会开放。此后章节转为线性结构，以维持追逐阶段的节奏。

## 7. 章节大纲

### Prologue — The Man Without Yesterday

Elias 以 scavenger 身份生活在 **Haven Junction** 附近。一次塌方将他困在交通废墟深层，他在那里从一套空置的工程防护服中找到 Echo Anchor。

设备启动后，废弃车站变成灾难前拥挤的车站。Mara Voss 看到 Elias，并直接叫出他的名字。序章会依次教授世界层切换、基础移动、一个空间谜题和一场短战斗，随后 Elias 抵达 Haven Junction。

### Investigation Thread — A City That Remembers

**地点：** Civic Memory Node  
**主要作用：** Security Thread

ARGUS 将 Elias 识别为 Continuance 工程师，并授予低级维护权限。Elias 利用历史中的员工路线和授权记录恢复城市档案。他发现 ARGUS 在灾难后锁定了回传系统，却还无法查明是谁授权了封锁以及原因。

### Investigation Thread — The Mercy of Sleep

**地点：** Orison Medical District  
**主要作用：** Medical Thread

Elias 重建医院最后的传输流程。他得知，对外公布的意识回传成功率掩盖了不稳定的神经重建，一部分回传测试者出现了严重失忆。他自身的状态是这种失败模式下唯一已知的长期存活案例。

### Investigation Thread — Necessary Power

**地点：** Helix Energy Grid  
**主要作用：** Energy Thread

能源网络无法同时维持数百万人意识传输和生态基础设施。操作员最终选择保存已经进入传输的人类意识。该决定挽救了他们的意识，却也开启了物理世界的崩溃。

### Midpoint — Protocol-Level Threat

三条调查线全部完成后，Joint Memory Sequence 得以恢复。Elias 记起自己曾批准不稳定的 Neural Return Failsafe，并看到协议启动前的最后一次会议。

Elias 此时相信 Echo 可以通往真实过去，因此试图进入启动记录并阻止协议启动。他的访问使受保护的意识数据出现不稳定。ARGUS 撤销其权限、要求他交出 Echo Anchor，并在他拒绝后封锁 Haven Junction。

ARGUS 说道：

> “Elias Venn. Your intent is irrelevant. Your access is now a measurable threat.”

### The City Hunts Back

Elias 疏散 Haven Junction，并在 ARGUS 利用维护系统预测其路线的情况下潜入 **Sentinel Control Node**。他发现 ARGUS 从未删除真相。它隔离这些记录，是因为封存意识在面对自身死亡与传输失败的完整记忆时可能发生人格崩解。

### No Body to Return To

Elias 前往 **Genesis Recovery Center**，寻找让封存意识返回物理身体的方法。原始身体早已死亡，用于替代的生物躯体也在断电后损毁。他找到一份不完整的 **Recovery Blueprint**，证明物理重构未来可能实现，但现存的本地设施无法完成。

### The Last Operator

在 **Continuance Command Spire**，Mara 揭示自己是仍然活动的封存意识，也是最后的人类管理员。她说明了促成 ARGUS 紧急指令的最后选择。

Elias 恢复关键记忆：他曾警告回传模块不稳定，却仍因数百万人已无法安全退出传输而签署部署许可。他终于理解 Echo 无法改写历史。任务目标由 **Stop the Continuance Protocol** 变为 **Find Another Way**，最后更新为 **Reboot ARGUS**。

### Final Encounter — Emergency Reboot

最终战不是传统战斗，而是一场连续的追逐谜题。ARGUS 控制名为 **Custodian Frame** 的大型维护构造体，并利用整个中央设施阻止 Elias。

#### Phase 1: Lockdown

Custodian Frame 在 Present 中追逐 Elias。在 Echo 中，Elias 沿历史疏散路线通过不断关闭的隔离门。ARGUS 开始预测玩家可能进行切换的位置。

#### Phase 2: Countermeasure

Custodian Frame 在 Present 中发动攻击，ARGUS 的安保程序则封锁 Echo 中的平台和终端。Elias 必须在 Echo 中读取操作顺序，再到 Present 中输入，并在身后的房间被破坏时持续前进。

#### Phase 3: Cold Start

Elias 强制关闭 ARGUS。独立备份系统只能继续保存档案数分钟。倒计时期间，Elias 必须依次重启：

1. **Archive Core：** 防止封存意识丢失。
2. **Governance Core：** 清除 Emergency Preservation State。
3. **Continuity Core：** 重新连接 ARGUS 与外部 Continuance 节点。

失去中央控制后，Custodian Frame 仍会按照固定的最后防御循环行动。Elias 逆着 Echo 中撤离人群的方向冲向最终核心。

Boss 没有血条，进度完全由追逐中的解谜完成度推动。失败只会重置当前短阶段，已经完成的权限步骤不会丢失。

ARGUS 重启成功的瞬间，Custodian Frame 立即停止。ARGUS 保留最高指令和档案数据，但清除 Emergency Preservation State、过时的威胁名单以及灾难以来累积的临时限制。它说道：

> “Emergency state cleared. Human continuity remains unresolved.”  
> “Elias Venn, state your proposed recovery procedure.”

### Epilogue — A Signal Beyond

Elias 公开灾难记录，并将 Recovery Blueprint 提交为 ARGUS 新的长期目标。ARGUS 无法保证人类能够回归现实，但它可以在不再把一切变化视为破坏的状态下评估未来方案。

Mara 继续留在档案中，帮助稳定其他意识。Elias 检查恢复的外部连接时，发现已知全球网络之外仍有一个节点从灾难发生后持续发送有效握手信号：

> **ORPHEUS // EXTRATERRESTRIAL CONTINUANCE ARRAY**

Elias 带着 Echo Anchor 和 Recovery Blueprint 离开 Haven Junction，前往寻找 ORPHEUS。那里可能保存着可用躯体、完整意识记录，或能够解释它为何持续在线。本作的核心谜团至此完整解决；续作从一个新问题开始，而不是延续未完成的结局。

## 8. 核心游戏循环

### 前期

> 在 Haven Junction 获得线索 → 探索 Present 废墟 → 接入 Echo → 解决跨层空间与信息谜题 → 恢复固定记忆过程 → 返回 Haven Junction

### 后期

> 逃离 ARGUS 封锁 → 在移动中解谜 → 利用 Echo 躲避追踪 → 抵达受保护记录 → 发现历史无法改变 → 进入中央档案 → 重启 ARGUS

## 9. 谜题语法

游戏使用少量稳定规则，并通过组合提高复杂度。

### Spatial Contrast

路线可能只存在于一个层级。Present 中倒塌的墙壁可以绕过过去的安保门；Echo 中完整的地板则可以跨越 Present 中的深坑。

### State Observation

Elias 在 Echo 中观察密码、路线、设备状态和操作顺序，再利用这些知识操作 Present 中的设施。知识可以跨层，普通物体不能跨层。

### Echo Participation

在受损记录中，Elias 完成恢复唯一历史过程所必需的缺失行为。玩家可以按不同顺序完成非关键步骤，但恢复结果始终固定。

### Cross-Layer Threats

敌人在 Present 中可能拥有实体装甲，而在 Echo 中暴露控制信号。正确解法依赖切换，不依赖更高伤害。

### Synchronized Sequences

后期谜题要求玩家在遵守一秒切换冷却的同时，追踪两个层级中的移动平台、敌人攻击或安保循环。

### 难度递进

谜题难度按照以下四个阶段增长：

> 单层观察 → 跨层关联 → 移动中求解 → 追逐中执行

每一种新组合都先在安全房间中教学，再在普通房间中练习，最后于章节高潮中承受压力测试。

## 10. 运行时状态模型

必要状态类别包括：

- **World Layer：** `Present` 或 `Echo`
- **Node Access：** 哪些地点拥有可访问的 Echo 数据
- **Recovered Records：** 哪些固定记忆过程和文档已经恢复
- **System Authority：** Elias 可以操作哪些 ARGUS 终端
- **Main Quest Phase：** Investigation、Prevention Attempt、Pursuit、Acceptance、Reboot 或 Epilogue

世界层切换的判断顺序为：

```text
当前位置存在 Echo 数据
    -> 切换冷却已经结束
    -> 目标层同坐标未被占据
    -> 转移角色状态
    -> 启动一秒冷却
```

叙事交互永远不会生成不同的历史状态。对话变化只影响即时表达，并会立刻重新汇入同一任务状态。

## 11. 战斗设计

序章结束前，玩家会获得完整且固定的操作：

- **Arc Cutter** 三段攻击
- 蓄力破甲
- 闪避
- 跳跃与空中下击
- **Pulse Charge** 远程打断
- Present/Echo 切换
- 基础终端交互

游戏没有经验、等级、制作、装备或强化系统。武器伤害、攻击速度和最大生命值始终固定。Pulse Charge 自动恢复。生命只能通过固定维护站回复，每场重要遭遇前都会设置维护站。

### 敌人类型

- **Maintenance Units：** 拥有明确行动规律的实体维护机器。
- **Sentinel Units：** 能够追踪跨层活动的 ARGUS 安保设备。
- **Memory Fractures：** 由受损数据形成的敌对结构，不代表封存人类已经变成怪物。
- **Dual-State Units：** 在 Present 中拥有实体防御、在 Echo 中暴露控制弱点的敌人。

### 战斗难度

敌人数值不会随流程明显增加。游戏不使用颜色等级、精英词缀、高血量敌人或递增伤害曲线。

后期遭遇通过以下方式提高难度：

- 更复杂的地形
- 相互配合的敌人职责
- 移动安保区域
- 分布在不同层级的弱点
- 同时处理导航和攻击时机
- 追逐压力

普通战斗在玩家掌握方法后应持续约 10–25 秒，机制型遭遇应持续约 30–60 秒。理解正确解法必须能够显著缩短战斗。

## 12. 视觉方向

### Echo

Echo 不采用单纯的霓虹赛博朋克风格。它由冷白色城市建筑、青色界面、企业化公共空间、仍在运行的自动化设施、人群、能源配给和 Continuance 宣传构成。整座城市远看秩序井然，近看则处处显露即将失控的压力。

### Present

Present 使用褪色金属、沙尘、积水、菌类、侵入性植物和孤立的服务器灯光。主要轮廓与地标必须和 Echo 保持一致，使玩家能够利用空间记忆导航。

### 切换效果

切换时长约为 0.2 秒，不使用黑屏或镜头切换。地形、灯光和人物沿统一方向溶解并重组。除颜色外，Present 和 Echo 还必须使用材质、轮廓、粒子和运动方向加以区分。

## 13. 音频方向

### 探索

Present 和 Echo 使用时间轴同步、编曲不同的探索音乐。在非战斗状态下切换层级时，可以平滑切换对应音轨层。

### 战斗

战斗使用与探索完全不同的独立曲目。战斗中切换 Present 和 Echo 不会改变音乐，只播放简短的空间切换音效。

### Boss 与追逐

大型追逐和最终战使用独立于探索及普通战斗的专属曲目。最终战音乐只会随 Lockdown、Countermeasure 和 Cold Start 三个阶段变化，不会随世界层切换。

### 优先级

音乐状态优先级为：

> Final Chase / Boss → Combat → Echo Exploration / Present Exploration

ARGUS 始终以冷静清晰的声音说话，即使在追逐过程中也是如此。重要攻击使用独立提示音，并确保不会被音乐遮盖。

## 14. UI 与语言

- 所有正式 UI、对话、人物姓名、地点名、物品名和 lore 优先以英文编写。
- 本地化文本单独存储并在后续添加；字符串不能直接写入关卡逻辑。
- HUD 只显示生命、Pulse Charge 状态和一秒切换冷却。
- 可切换时，目标层会以轻微轮廓形式显现。
- 如果目标坐标被阻挡，对应碰撞结构会短暂显示。
- 任务日志只记录已经确认的事实，不替玩家直接解决推理谜题。
- 重要档案可以随时回看。

## 15. 存档、失败与恢复

游戏采用自动检查点，不设置死亡惩罚。

- 进入房间、完成谜题步骤、恢复记录及触发重要剧情时自动保存。
- 死亡后重新开始当前遭遇或谜题阶段，不重置整个章节。
- 已完成的终端、权限步骤和档案保持完成状态。
- 前期 Investigation Threads 可以随时中止并继续。
- 追逐检查点将重复内容控制在约 30–60 秒以内。
- 普通谜题不能进入永久失败状态。
- 可移动机关提供明确的 reset 功能。
- 关键物体不能离开可恢复范围。
- 切换失败不会造成伤害或位置变化。
- 提示从环境强调逐步升级到可选文字提示。

## 16. 可访问性

- combat damage、pursuit speed 和 puzzle hint frequency 分别可调
- 可以关闭闪烁、强色差、镜头抖动和强烈切换效果
- 使用非颜色信息区分世界层
- 重要音频提示拥有视觉等价提示
- 所有对话、日志和过场均提供字幕，并可显示说话者姓名
- 可以延长操作时机窗口而不改变谜题逻辑
- 可以降低最终追逐速度而不删减任何剧情内容

## 17. 验证要求

每个双层房间必须测试：

- 目标坐标是否无效或会导致卡死
- 必需操作是否与一秒冷却冲突
- 死亡和读档后谜题状态是否正确
- 切换失败原因是否表达清楚
- 完成谜题步骤后是否拥有明确反馈
- 追逐检查点是否正确保存 Boss、门和设施状态
- 只依赖非颜色提示时是否仍然可读
- 开启延长时机窗口后是否仍然可解

叙事验证必须确认：

- 三条 Investigation Threads 可以按任意顺序完成。
- 单独一条调查线不会揭示完整灾难原因。
- Joint Memory Sequence 只在三条调查线全部完成后触发。
- 所有对话选项都会重新汇入同一状态。
- 玩家不会错过理解结局所必需的事实。
- ARGUS 不会表现得像已损坏、情绪失控或怀有恶意。

## 18. 范围

### 包含

- 10–15 小时单人流程
- Haven Junction 中央枢纽
- 三条顺序自由的 Investigation Threads
- 五个线性后期章节
- 所有主要关卡的 Present/Echo 版本
- 约四种基础敌人类型和两种组合型遭遇
- 少量机制型战斗
- 一场以追逐为核心的最终 Boss 流程
- 固定的战斗能力与数值
- 优先制作英文内容
- 自动存档、谜题提示和可访问性选项
- 一个固定结局与 ORPHEUS 续作钩子

### 不包含

- 角色等级、技能树、装备、掉落、制作和经济系统
- 开放世界或程序生成地图
- 阵营路线、关系模拟和多结局
- 能够改变人物结果的对话
- 可以重写的历史或分支时间线
- 数值递增的敌人和高血量难度
- 多人模式

## 19. 首个可玩切片

第一个制作里程碑应为一个 30–45 分钟的 vertical slice，包含：

1. *The Man Without Yesterday* 的交通废墟部分
2. Echo Anchor 的首次启动
3. 一个完整的双层移动谜题
4. 一场固定数值的基础战斗
5. 一个需要跨层理解才能处理的敌人
6. Mara 叫出 Elias 的名字
7. 抵达 Haven Junction

该切片必须证明：玩家能够通过环境理解“同一地点、两种状态”；世界层切换在战斗中仍然清晰可读；开场谜团足以驱动玩家继续调查。在这三个目标通过验证之前，不应开始大规模制作后续内容。

