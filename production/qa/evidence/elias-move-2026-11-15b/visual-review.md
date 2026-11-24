# 本轮真实窗口证据目检（2026-11-15）

通过 Godot 4.7.2 的非 headless OpenGL 窗口运行 `capture_move.gd -- --movement-only`，保存窗口视口渲染结果；GPU 为 NVIDIA GeForce RTX 4070 Laptop GPU，尺寸 1280×720。采集 exit 0，`CAPTURE_MOVE 1120 rendered frames; failures=[]`。原始 PNG 全部位于 `.scratch/elias-move4-capture/frames/`，每个场景的物理帧序号连续。没有通过浏览器或 computer-use 操作窗口。

## 已打开的画面

- 原地跳、跑跳、二段跳、滑铲闪避、跑步起步到急停，左右各一套；额外加入左右弹刀 `deflect`，避免将滑铲与本轮替换补帧的弹刀混淆。弹刀由真实玩家 `EchoPlayer.recoil_from_block()` 入口触发，本段不作为敌人碰撞证据。
- 主代理打开全部左向 29 张常规展开页及 6 张下落位移展开页；证据子代理打开全部右向 29 张常规展开页及 6 张下落位移展开页，共 70 张。另打开 `gif-overview.webp`（每个 GIF 的实际解码帧）和完整窗口 `jump-pivot.png`；证据子代理还打开了原始 `run-jump-right/036.png`。
- 每个方向覆盖全部 48 张 run 姿势、rsA/rsB、stA/stB、jr1/jr2、jl2、dm1b/dm2b。三个跳跃场景分别补看 `jump_fall` tick 0–6 的七个烘焙平移位置，避免这些条图单元共用 `move_ja1` drawing 名称而被常规展开页去重。

## 观察结果

左右向人物和武器在查看的画面中完整，未见人物消失、画布裁断、背后武器脱离。起步、48 帧跑步、急停及回到待机均可见；stA/stB 背武器保持相接。单跳的 jr1→L2→jr2→L3 与 ja1 下落、三帧落地可见；二段跳显示 R1–R8 翻滚、D5、ja1 下落，云团按采样存在。七个 ja1 平移位置均有实际运行画面，左右镜像均完整。

弹刀 dm1b 的竖直举武器及 dm2b 的向前防守姿态可见，两侧实际累计后退均约 11 px；完整数值在 `capture-verification.json`。滑铲证据单独标为 `dodge-*`，保留原实现。

## GIF 验证及边界

`make_move_evidence.py --movement-only` 生成 24 个 GIF，常速严格每 2 tick 取一帧、30/40 ms 交替；四倍慢放采用同一批采样图，时长为 120/160 ms。所有 GIF 全部解码，逐帧确认帧数、时间、共享调色板后的源 RGB 像素一致，未合并相同帧；细节见 `capture-verification.json`。GIF 调色无抖动，展开页保留原截图 RGB，未修改角色源像素。

每 2 tick 采样会跳过个别只持续 1 tick 的显示，例如这次 `run-stop` 的 stB 出现在原始 frame 85；完整 60 Hz 原图和展开页已保留该帧。30/40 ms 的平均值为 35 ms，常速播放比每两帧理想值 33.33 ms 略慢，这是任务规定的 GIF 时间量化。

窄幅展开页部分长标签在栏边截断；完整 scenario、drawing 和 tick 均保存在 `samples.csv`。目检是实际运行视口的静态帧与 GIF 解码结果核对，没有使用桌面播放器按墙钟动态观看 GIF，也未进行玩家手动操作评估；不代表手感已确认。

日志保留系统根证书读取、GL shader 缓存保存和退出时 RID/ObjectDB/资源释放提示；它们未阻止采集和逐帧验证通过。
