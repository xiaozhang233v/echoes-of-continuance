# 场景素材套件 v1：核心外层研究设施废墟

垂直切片开场地点（R1–R8，见 `design/levels/vertical-slice-outer-core.md`）的环境素材。现实层在 `present/`，记忆层在 `memory/`。按 2026-10-26 主程通过的目标画面 a 做。

> 本文件由 `source/scripts/build_kit.py` 生成，请改 `source/readme_template_zh_cn.md`，不要直接改这里。

## 尺度

- **1 EH = 120 px**，即 Elias 的身高（idle 实际 119 行）。
- 世界画布 1280×720，一个美术像素对应一个画布像素。引擎里不缩放、不旋转这些图。
- 每块素材生成时左边都画了一个 Elias 当尺子，再按尺子把像素格对齐回原生像素。所以所有部件的像素大小和 Elias 一致，没有放大过。
- 门洞要求 1.5 EH 以上，走廊净高 2.5 EH 以上：`wall_bay_door_a` 的门洞约 1.5 EH，`prop_blast_door_*_a` 约 1.6 EH，`collapse_block_*` 是 304 px 高。
- 储物柜 `prop_lockers_*`、`prop_locker_open_*` 两层都是 124 px 高（约 1.8 米，比 Elias 略高），是把柜门中段重复几行拉高的，不是缩放。

## 目录

| 路径 | 内容 |
|---|---|
| `present/` | 现实层素材，可以直接导入 Godot 的 PNG；`manifest.json` 记录每件的尺寸、平面和锚点 |
| `memory/` | 记忆层素材，和现实层同名的件就是它的孪生件（坐标、尺寸相同） |
| `previews/` | 目标画面、两层对比、接缝检查、部件总览（有 `.gdignore`，不导入） |
| `source/` | 提示词、codex 原图、参考图、脚本、picks 表（有 `.gdignore`，不导入） |

## 怎么拼（衔接规则）

画面从下往上：

1. **地面**：`floor_slab_*` 宽 256，横向无缝重复。顶行是 `#181615` 描边，也就是站立面，`surface_y = 0`。地面以下用 `floor_fill_a`（16×16 色块）填满。`floor_hatch_*` 和 `floor_slab_a` 同高，可以直接替换一格地面。
2. **墙段**：`wall_bay_*` 一律 240 px 高，宽度是 16 的倍数，底边放在地面线下 4 px，被地面顶沿压住。墙段并排摆，每个交界上居中盖一根 `wall_joint_a`。也可以换成 `wall_column_a`，在 P2 里当地标柱。
3. **上层墙**：`wall_upper_band_*` 200 px 高，宽 384，横向无缝重复。底边比墙段顶低 8 px，盖住墙段顶部。破口模块 `wall_upper_breach_*` 占一格，它底下不要再铺墙带，两侧交界各盖一根 `wall_column_upper_a`。再往上一层同样处理，引擎里用 modulate 压暗一档。
4. **天花板**：`ceiling_slab_*` 横向重复，底行是描边，也是碰撞面。梁架、风管挂在它下面，属于背景平面。
5. **道具**：底边落在地面线上，下沉 2 px。
6. **前景剪影** `fg_*` 放在画面下角和顶角，是全画面最暗的一层。

**漏缝检查：** `compose_frame.py` 拼目标画面时，会统计结构层（天花板、上层墙、墙段、接缝、地面、填充）没盖住的像素。破洞和窗格是故意留空的，不算在内。只要有一个漏缝像素，构建就报错。现在两层的目标画面都是 0。

## 两层对应

- 记忆层不是过去，是系统在同一坐标上模拟的灾难前最后一段稳定日常。
- **同名件 = 同一地标**：记忆层件是拿对应的现实层件当参考图生成的，生成后裁成和现实层件完全相同的像素尺寸。`manifest.json` 里的 `twin_of` 写着它对应哪个文件。两层摆在同一坐标就能对上，碰撞形状可以共用。
- **只在需要的地方改形状：**
  - 现实层的破洞，在记忆层是同样大小、同样位置的完好窗。
  - 两层的区分不靠冷暖：现实层暗、灰、破、光不稳；记忆层亮、干净、中性灰白、光稳定。
  - 坍塌堆、碎石、杂草、积水、垂挂电缆在记忆层没有孪生件，通道是通的。P1、P2 靠的就是这一点。
- **每个房间的地标两层都有：**
  - R1：治疗舱；
  - R3：原型工作台；
  - R4：转运吊架、地标柱；
  - R5：配电面板；
  - R6：检修盖板；
  - R7：压力桥塔；
  - R8：观景窗。
- **只有记忆层有的件**（没有 `twin_of`）：
  - `prop_security_gate_*`：R4 关着的安保闸，是被动边界；
  - `platform_side_a`：R7 只在记忆层能站的侧台；
  - `platform_balcony_a`：检修小平台。
- **记忆层的画法**（主程 2026-10-26 定，2026-10-27 按概念图选了方案 B「真实实验室（中性灰白）」）：
  - 和现实层、和 Elias 用同一种半写实像素画法，只换状态，不换画风；
  - 每块孪生件生成时有三张参考：Elias 尺子、对应的现实层件、选定的 B 概念图截取（`source/refs/style_memb_board.png`）。概念图本身在 `source/concept/`，是拿引擎里现实层同一位置的截图原地重画的；
  - 材质写实：米白和浅灰刷漆混凝土墙板、镀锌钢、深炭灰地面、带一点冷青色的玻璃；台沿下、凹槽里、管子后面和墙脚有真实的接触阴影；
  - 现实层件上没有的东西，记忆层也不加（比如不额外挂消防箱）；
  - 门、柱子、墙上都不画圆圈或标识；
  - 配电面板断路器上的圆、三角、方、菱形是 P3 的解谜信息，两层都保留，记忆层里是素灰色。
- `previews/pre_mem_wipe.png` 是同一坐标的擦除对比：接缝左边是现实层，右边是记忆层。

## 光照说明

`light_*` 是加法混合的光层（Godot 里用 `CanvasItemMaterial` 的 blend mode Add），光是分级色带，不是平滑渐变。

- **现实层**（主程 2026-10-27 定：冷色调，肃杀、清冷、荒芜，不要暖色带来的"希望感"）：
  - **失效的灯：** 灯光都很弱、发白，忽明忽暗。
    - 每盏会亮的灯，以及带灯管的墙段，都有三张图：
      - 原图：亮；
      - `_off`：灭；
      - `_emit`：只有发光像素，透明底。
    - `manifest.json` 里 `states` 写着这两张附图的文件名，`flicker` 是这盏灯的闪烁节奏：`[状态, 持续物理帧数]` 的循环，状态有 `on` / `dim` / `off`，按 60 帧/秒算。
    - 引擎可以二选一：在原图和 `_off` 之间切换；或者先画 `_off`，再叠 `_emit`，按节奏调透明度（`on` 1.0 / `dim` 约 0.45 / `off` 0）。
    - 对应的 `light_lamp_pool_*` 和 `light_floor_glint_a` 跟着同一个节奏调透明度。效果见 `previews/pre_lamp_flicker.gif`。
    - 一屏只放一到两盏壁灯或吊灯。
  - **日光：** 冷灰天光 `light_shaft_a` 从上层破口斜进来，是现实层最主要的光；光里飘灰尘（粒子）。破墙墙段后面也透出天光。
  - **治疗舱：** `light_pod_a` 冷白光，是开场唯一的主光。
- **记忆层：** 灯都亮着，稳定不闪。每根灯管在正下方墙上照出的那块亮区直接画在墙段图里，所以没有单独的光层，也没有斜束、灰尘和雾。整个画面不加泛光、不加色罩（主程 2026-10-27：不要因为光线模糊背景），窗外的城市也是清楚的。青色只出现在能操作的设备上（门控、接线盒、终端、治疗舱指示点）。抛光地面上有 Elias 很淡的倒影。

## 配色规则（由脚本强制）

- **现实层：**
  - **生成后的规则：**
    - 表面饱和度：HSL 饱和度不超过 45%。
    - 色相：青、蓝、紫、洋红、粉压成灰，红色转成锈色。
    - 亮度：表面最亮不超过 V 80%，骨白色只留给 Elias。
  - **冷调**（`picks/present.json` 的 `grade`，方案 B「清冷荒芜」）：
    - 逐色变换：暖色饱和度压到原来的 16%，绿色压到 45%；
    - 所有表面往同亮度的冷灰蓝（色相 205°）拉 42%，中间调压暗；
    - 灯光变成很弱的白残光。
    - 只是调色，不改造型和尺寸。琥珀色只留在语义用途上：危险斜纹、拒绝退出时的虚线轮廓。
  - **少植物：** 墙段、上层墙、立柱、天花板上的藤蔓和苔藓，墙上部的保留 1/4，墙根的保留 1/2。去掉的位置从同一面墙的干净处整块搬像素补上。
  - **发光：** 只有标成可操作的件保留青色。
- **记忆层**（方案 B，`picks/memory.json` 的 `rule: memory_b`）：
  - 表面基本是中性色：暖色一律变成带一点冷调的中性灰（饱和度不超过 5%），绿色不超过 8%，紫色不超过 6%（只有 R4 地标柱那条灰紫色带；再高灯管的光就会发粉）。
  - 玻璃和天空保留一点冷青色：色相 180–215°，饱和度不超过 30%；饱和度超过 15% 时亮度最高 V 70%。
  - 亮度：最亮 V 88%，留给灯管正下方的墙面。
  - 发光：青色只出现在可操作硬件上，没有琥珀色。
  - 背景平面往中性炭灰（34, 36, 40）拉 12%，不往蓝色里拉。
- **描边：**
  - 可走、可碰撞、可交互的件用 Elias 的描边色 `#181615`；
  - 背景平面不描边，并整体往暗色雾里拉 12%。

## 重建

```bash
cd assets/environment/kit_v1/source
C:/Users/jstzl/.claude/skills/sprite-gen/.venv/Scripts/python scripts/build_kit.py
```

- `present/`、`memory/`、`previews/` 和这份 readme 都由 `raw/` 和 `picks/*.json` 生成，同样的输入重建出来逐字节相同。
- `scripts/check_rebuild.sh` 会重建到临时目录，再和仓库里的文件逐个比对哈希。
- 重新生成某一块：
  1. 把它写进 `picks/jobs_*.txt`；
  2. 删掉对应的 `raw/<名字>.png`；
  3. 运行 `scripts/gen.sh picks/jobs_*.txt`。这一步走 codex，会用主程的 ChatGPT 额度。
- 看候选：`scripts/inspect_raws.py`。

## 部件清单

### 现实层 `present/`（229 个文件）

| 文件 | 尺寸 | 平面 | 用途 |
|---|---|---|---|
| `env_outerlab_pre_wall_bay_plain_a.png` | 208×240 | 背景，带 `_off` / `_emit` 闪烁状态 | 后墙墙段：素混凝土 |
| `env_outerlab_pre_wall_bay_plain_b.png` | 208×240 | 背景，带 `_off` / `_emit` 闪烁状态 | 后墙墙段：素混凝土（变体） |
| `env_outerlab_pre_wall_bay_window_a.png` | 304×240 | 背景，带 `_off` / `_emit` 闪烁状态 | 后墙墙段：破观察窗，窗后是暗的实验室 |
| `env_outerlab_pre_wall_bay_window_b.png` | 240×240 | 背景，带 `_off` / `_emit` 闪烁状态 | 后墙墙段：破观察窗（变体） |
| `env_outerlab_pre_wall_bay_door_a.png` | 256×240 | 背景，带 `_off` / `_emit` 闪烁状态 | 后墙墙段：卡住的推拉门，门洞约 1.5 EH（装饰，不是出入口） |
| `env_outerlab_pre_wall_bay_door_b.png` | 256×240 | 背景，带 `_off` / `_emit` 闪烁状态 | 后墙墙段：半开的门（变体） |
| `env_outerlab_pre_wall_bay_breach_a.png` | 272×240 | 背景，有透明开口，带 `_off` / `_emit` 闪烁状态 | 后墙墙段：塌出的破洞，洞里透明，透出远景 |
| `env_outerlab_pre_wall_bay_breach_b.png` | 240×240 | 背景，有透明开口，带 `_off` / `_emit` 闪烁状态 | 后墙墙段：破洞（变体） |
| `env_outerlab_pre_wall_joint_a.png` | 38×240 | 背景 | 接缝壁柱：盖在每两块墙段的交界上，居中 |
| `env_outerlab_pre_wall_upper_band_a.png` | 384×200 | 背景，横向重复 | 上层墙带：高窗、风管，横向重复；底边压住墙段顶 8 px |
| `env_outerlab_pre_wall_upper_band_b.png` | 384×200 | 背景，横向重复 | 上层墙带（变体），横向重复 |
| `env_outerlab_pre_wall_upper_breach_a.png` | 400×200 | 背景，有透明开口，带 `_off` / `_emit` 闪烁状态 | 上层墙破口：大洞透出天空和废城（日光斜束从这里进） |
| `env_outerlab_pre_wall_upper_breach_b.png` | 432×200 | 背景，有透明开口，带 `_off` / `_emit` 闪烁状态 | 上层墙破口（变体） |
| `env_outerlab_pre_wall_column_a.png` | 60×240 | 背景 | 结构立柱，与墙段同高，可盖在墙段接缝上（地标柱） |
| `env_outerlab_pre_wall_column_broken_a.png` | 59×131 | 背景 | 断柱，半截露钢筋 |
| `env_outerlab_pre_wall_column_b.png` | 44×240 | 背景 | 结构立柱（细，变体） |
| `env_outerlab_pre_wall_column_broken_b.png` | 43×114 | 背景 | 断柱（变体） |
| `env_outerlab_pre_wall_column_upper_a.png` | 60×200 | 背景 | 上层立柱：盖在上层墙带和破口的接缝上 |
| `env_outerlab_pre_ceiling_slab_a.png` | 240×53 | 可走/可碰撞/可交互，横向重复 | 天花板，横向重复；底边是描边和碰撞面 |
| `env_outerlab_pre_ceiling_slab_b.png` | 304×47 | 可走/可碰撞/可交互，横向重复，带 `_off` / `_emit` 闪烁状态 | 天花板（带一条灯管，变体），横向重复 |
| `env_outerlab_pre_girder_beam_a.png` | 167×96 | 背景 | 工字钢横梁（背景） |
| `env_outerlab_pre_girder_broken_a.png` | 101×103 | 背景 | 断梁，斜挂（背景） |
| `env_outerlab_pre_girder_truss_a.png` | 111×90 | 背景 | 桁架段（背景） |
| `env_outerlab_pre_duct_a.png` | 64×92 | 背景 | 风管段（背景） |
| `env_outerlab_pre_fixture_dead_a.png` | 86×94 | 背景 | 吊在链上的坏灯架（背景） |
| `env_outerlab_pre_girder_broken_b.png` | 92×122 | 背景 | 断梁（变体） |
| `env_outerlab_pre_girder_truss_b.png` | 103×104 | 背景 | 桁架段（变体） |
| `env_outerlab_pre_duct_b.png` | 91×110 | 背景 | 风管段（变体） |
| `env_outerlab_pre_fixture_amber_b.png` | 82×125 | 背景，带 `_off` / `_emit` 闪烁状态 | 吊灯架，一根灯管还亮着琥珀色（背景光源） |
| `env_outerlab_pre_floor_slab_a.png` | 256×73 | 可走/可碰撞/可交互，横向重复 | 可走地面，横向重复；顶行是描边，站立面 y=0 |
| `env_outerlab_pre_floor_slab_b.png` | 256×46 | 可走/可碰撞/可交互，横向重复 | 可走地面（薄板，变体），横向重复 |
| `env_outerlab_pre_floor_end_a.png` | 360×108 | 可走/可碰撞/可交互 | 地面断口（右端塌落，左端接地面条带；左断口镜像使用） |
| `env_outerlab_pre_floor_end_b.png` | 407×84 | 可走/可碰撞/可交互 | 地面断口（变体） |
| `env_outerlab_pre_floor_fill_a.png` | 16×16 | 可走/可碰撞/可交互，横竖重复 | 地面以下的填充色块，横竖都可重复 |
| `env_outerlab_pre_platform_chain_a.png` | 193×162 | 可走/可碰撞/可交互 | 链吊混凝土平台，顶面可站 |
| `env_outerlab_pre_platform_catwalk_a.png` | 182×58 | 可走/可碰撞/可交互 | 钢走道平台，顶面可站 |
| `env_outerlab_pre_platform_ledge_a.png` | 84×112 | 可走/可碰撞/可交互 | 墙上伸出的短台，顶面可站 |
| `env_outerlab_pre_platform_chain_b.png` | 205×160 | 可走/可碰撞/可交互 | 链吊平台（变体） |
| `env_outerlab_pre_platform_catwalk_b.png` | 191×63 | 可走/可碰撞/可交互 | 钢走道平台（变体） |
| `env_outerlab_pre_platform_ledge_b.png` | 88×72 | 可走/可碰撞/可交互 | 短台（变体） |
| `env_outerlab_pre_oneway_grating_a.png` | 259×62 | 可走/可碰撞/可交互 | 单向台：钢格栅，可从下往上跳穿 |
| `env_outerlab_pre_oneway_scaffold_a.png` | 174×80 | 可走/可碰撞/可交互 | 单向台：脚手架木板 |
| `env_outerlab_pre_oneway_grating_b.png` | 211×42 | 可走/可碰撞/可交互 | 单向台：钢格栅（变体） |
| `env_outerlab_pre_oneway_scaffold_b.png` | 173×56 | 可走/可碰撞/可交互 | 单向台：脚手架（变体） |
| `env_outerlab_pre_stairs_concrete_a.png` | 174×144 | 可走/可碰撞/可交互 | 混凝土楼梯，升 1 EH |
| `env_outerlab_pre_stairs_steel_a.png` | 167×145 | 可走/可碰撞/可交互 | 钢检修梯，升 1 EH |
| `env_outerlab_pre_ramp_slab_a.png` | 180×106 | 可走/可碰撞/可交互 | 塌落楼板斜坡，约 25°，顶面可走 |
| `env_outerlab_pre_stairs_concrete_b.png` | 170×126 | 可走/可碰撞/可交互 | 混凝土楼梯（变体） |
| `env_outerlab_pre_stairs_steel_b.png` | 155×127 | 可走/可碰撞/可交互 | 钢检修梯（变体） |
| `env_outerlab_pre_ramp_slab_b.png` | 204×75 | 可走/可碰撞/可交互 | 塌落楼板斜坡（变体） |
| `env_outerlab_pre_prop_pod_open_a.png` | 182×126 | 可走/可碰撞/可交互 | R1 地标：治疗舱，舱盖打开（苏醒后）；青色指示点 |
| `env_outerlab_pre_prop_pod_closed_a.png` | 181×92 | 可走/可碰撞/可交互 | R1 地标：治疗舱，舱盖关闭（苏醒前） |
| `env_outerlab_pre_prop_anchor_bench_a.png` | 138×87 | 可走/可碰撞/可交互 | R3 地标：原型工作台，夹着 Echo Anchor，一点青色待机光 |
| `env_outerlab_pre_prop_anchor_device_a.png` | 35×17 | 可走/可碰撞/可交互 | Echo Anchor 原型机（拾取物） |
| `env_outerlab_pre_prop_anchor_bench_empty_a.png` | 136×87 | 可走/可碰撞/可交互 | 原型工作台，原型机已取走 |
| `env_outerlab_pre_prop_stool_a.png` | 64×44 | 可走/可碰撞/可交互 | 倒地的实验凳 |
| `env_outerlab_pre_prop_anchor_bench_b.png` | 105×78 | 可走/可碰撞/可交互 | 原型工作台（变体） |
| `env_outerlab_pre_prop_anchor_device_b.png` | 37×16 | 可走/可碰撞/可交互 | Echo Anchor 原型机（变体） |
| `env_outerlab_pre_prop_anchor_bench_empty_b.png` | 104×75 | 可走/可碰撞/可交互 | 原型工作台，已取走（变体） |
| `env_outerlab_pre_prop_stool_b.png` | 60×42 | 可走/可碰撞/可交互 | 倒地的实验凳（变体） |
| `env_outerlab_pre_prop_console_a.png` | 67×97 | 可走/可碰撞/可交互 | 坏掉的落地控制台 |
| `env_outerlab_pre_prop_terminal_wall_a.png` | 52×78 | 可走/可碰撞/可交互 | 坏掉的壁挂终端 |
| `env_outerlab_pre_prop_junction_off_a.png` | 39×92 | 可走/可碰撞/可交互 | 本地电路接线盒，未通电 |
| `env_outerlab_pre_prop_junction_on_a.png` | 41×92 | 可走/可碰撞/可交互 | 本地电路接线盒，拉闸后 |
| `env_outerlab_pre_prop_junction_broken_a.png` | 56×92 | 可走/可碰撞/可交互，带 `_off` / `_emit` 闪烁状态 | 接线盒，门被扯开、保险丝缺失 |
| `env_outerlab_pre_prop_console_b.png` | 61×94 | 可走/可碰撞/可交互 | 落地控制台（变体） |
| `env_outerlab_pre_prop_terminal_wall_b.png` | 55×86 | 可走/可碰撞/可交互 | 壁挂终端（变体） |
| `env_outerlab_pre_prop_junction_off_b.png` | 39×93 | 可走/可碰撞/可交互 | 接线盒，未通电（变体） |
| `env_outerlab_pre_prop_junction_on_b.png` | 43×93 | 可走/可碰撞/可交互 | 接线盒，拉闸后（变体） |
| `env_outerlab_pre_prop_junction_broken_b.png` | 48×93 | 可走/可碰撞/可交互，带 `_off` / `_emit` 闪烁状态 | 接线盒，损坏（变体） |
| `env_outerlab_pre_prop_lamp_cage_a.png` | 42×65 | 可走/可碰撞/可交互，带 `_off` / `_emit` 闪烁状态 | 壁挂笼罩应急灯，琥珀色 |
| `env_outerlab_pre_prop_lamp_hanging_a.png` | 49×96 | 可走/可碰撞/可交互，带 `_off` / `_emit` 闪烁状态 | 链吊工业灯，琥珀色 |
| `env_outerlab_pre_prop_lamp_broken_a.png` | 42×124 | 可走/可碰撞/可交互 | 坏掉歪挂的吊灯 |
| `env_outerlab_pre_prop_beacon_a.png` | 41×65 | 可走/可碰撞/可交互，带 `_off` / `_emit` 闪烁状态 | 坏掉的警示灯 |
| `env_outerlab_pre_prop_lamp_tube_a.png` | 87×53 | 可走/可碰撞/可交互，带 `_off` / `_emit` 闪烁状态 | 日光灯架，一根灯管发暗琥珀光 |
| `env_outerlab_pre_prop_lamp_cage_b.png` | 44×74 | 可走/可碰撞/可交互，带 `_off` / `_emit` 闪烁状态 | 壁挂应急灯（变体） |
| `env_outerlab_pre_prop_lamp_hanging_b.png` | 55×89 | 可走/可碰撞/可交互，带 `_off` / `_emit` 闪烁状态 | 链吊灯（变体） |
| `env_outerlab_pre_prop_lamp_broken_b.png` | 43×106 | 可走/可碰撞/可交互 | 坏吊灯（变体） |
| `env_outerlab_pre_prop_beacon_b.png` | 39×57 | 可走/可碰撞/可交互 | 警示灯（变体） |
| `env_outerlab_pre_prop_lamp_tube_b.png` | 100×73 | 可走/可碰撞/可交互，带 `_off` / `_emit` 闪烁状态 | 日光灯架（变体） |
| `env_outerlab_pre_prop_locker_open_a.png` | 60×124 | 可走/可碰撞/可交互 | 门半开的储物柜（R1 病历柜可用），124 px 高约 1.8 m |
| `env_outerlab_pre_prop_lockers_a.png` | 68×124 | 可走/可碰撞/可交互 | 两只关着的储物柜，124 px 高约 1.8 m |
| `env_outerlab_pre_prop_cart_a.png` | 85×55 | 可走/可碰撞/可交互 | 翻倒的医疗推车 |
| `env_outerlab_pre_prop_gurney_a.png` | 104×58 | 可走/可碰撞/可交互 | 病床推车 |
| `env_outerlab_pre_prop_cabinet_a.png` | 48×83 | 可走/可碰撞/可交互 | 抽屉拉开的文件柜 |
| `env_outerlab_pre_prop_locker_open_b.png` | 68×124 | 可走/可碰撞/可交互 | 半开储物柜（变体），124 px 高 |
| `env_outerlab_pre_prop_lockers_b.png` | 81×124 | 可走/可碰撞/可交互 | 两只储物柜（变体），124 px 高 |
| `env_outerlab_pre_prop_cart_b.png` | 95×60 | 可走/可碰撞/可交互 | 翻倒推车（变体） |
| `env_outerlab_pre_prop_gurney_b.png` | 134×71 | 可走/可碰撞/可交互 | 病床推车（变体） |
| `env_outerlab_pre_prop_cabinet_b.png` | 67×102 | 可走/可碰撞/可交互 | 文件柜（变体） |
| `env_outerlab_pre_prop_pipe_vertical_a.png` | 58×167 | 可走/可碰撞/可交互 | 竖管，带阀门 |
| `env_outerlab_pre_prop_pipe_horizontal_a.png` | 109×57 | 可走/可碰撞/可交互 | 架在支座上的横管 |
| `env_outerlab_pre_prop_cables_hanging_a.png` | 35×135 | 可走/可碰撞/可交互 | 垂下来的断电缆束（R1 蹲行危险可用） |
| `env_outerlab_pre_prop_cables_floor_a.png` | 111×33 | 可走/可碰撞/可交互 | 地上的电缆束 |
| `env_outerlab_pre_prop_drum_a.png` | 44×71 | 可走/可碰撞/可交互 | 锈铁桶 |
| `env_outerlab_pre_prop_pipe_vertical_b.png` | 57×167 | 可走/可碰撞/可交互 | 竖管（变体） |
| `env_outerlab_pre_prop_pipe_horizontal_b.png` | 111×57 | 可走/可碰撞/可交互 | 横管（变体） |
| `env_outerlab_pre_prop_cables_hanging_b.png` | 31×155 | 可走/可碰撞/可交互 | 垂挂电缆束（变体） |
| `env_outerlab_pre_prop_cables_floor_b.png` | 112×34 | 可走/可碰撞/可交互 | 地上电缆束（变体） |
| `env_outerlab_pre_prop_drum_b.png` | 42×67 | 可走/可碰撞/可交互 | 铁桶（变体） |
| `env_outerlab_pre_prop_vines_a.png` | 70×150 | 可走/可碰撞/可交互 | 垂下的藤蔓帘 |
| `env_outerlab_pre_prop_moss_mound_a.png` | 123×70 | 可走/可碰撞/可交互 | 长满苔藓的碎石堆 |
| `env_outerlab_pre_prop_weeds_a.png` | 75×86 | 可走/可碰撞/可交互 | 地缝里长出的杂草蕨类 |
| `env_outerlab_pre_prop_tree_dead_a.png` | 73×103 | 可走/可碰撞/可交互 | 从裂板里长出的枯树 |
| `env_outerlab_pre_prop_roots_a.png` | 96×78 | 可走/可碰撞/可交互 | 撑裂混凝土块的树根 |
| `env_outerlab_pre_prop_vines_b.png` | 92×156 | 可走/可碰撞/可交互 | 藤蔓帘（变体） |
| `env_outerlab_pre_prop_moss_mound_b.png` | 139×82 | 可走/可碰撞/可交互 | 苔藓碎石堆（变体） |
| `env_outerlab_pre_prop_weeds_b.png` | 67×102 | 可走/可碰撞/可交互 | 杂草（变体） |
| `env_outerlab_pre_prop_tree_dead_b.png` | 84×122 | 可走/可碰撞/可交互 | 枯树（变体） |
| `env_outerlab_pre_prop_roots_b.png` | 97×95 | 可走/可碰撞/可交互 | 树根（变体） |
| `env_outerlab_pre_prop_rubble_a.png` | 96×42 | 可走/可碰撞/可交互 | 低矮碎石堆 |
| `env_outerlab_pre_prop_panel_fallen_a.png` | 81×83 | 可走/可碰撞/可交互 | 斜靠的掉落顶板，带钢筋 |
| `env_outerlab_pre_prop_chair_a.png` | 66×45 | 可走/可碰撞/可交互 | 倒地的实验椅 |
| `env_outerlab_pre_prop_grille_a.png` | 85×40 | 可走/可碰撞/可交互 | 掉落的通风格栅和砖块 |
| `env_outerlab_pre_prop_crate_a.png` | 100×53 | 可走/可碰撞/可交互 | 破木箱和散落的空补给盒 |
| `env_outerlab_pre_prop_rubble_b.png` | 97×38 | 可走/可碰撞/可交互 | 碎石堆（变体） |
| `env_outerlab_pre_prop_panel_fallen_b.png` | 85×77 | 可走/可碰撞/可交互 | 掉落顶板（变体） |
| `env_outerlab_pre_prop_chair_b.png` | 70×43 | 可走/可碰撞/可交互 | 倒地椅子（变体） |
| `env_outerlab_pre_prop_grille_b.png` | 92×32 | 可走/可碰撞/可交互 | 格栅和砖块（变体） |
| `env_outerlab_pre_prop_crate_b.png` | 94×56 | 可走/可碰撞/可交互 | 破木箱（变体） |
| `env_outerlab_pre_decal_puddle_long_a.png` | 152×19 | 地面贴花 | 长水洼贴花，贴在地面顶边；反光由引擎加 |
| `env_outerlab_pre_decal_puddle_small_a.png` | 52×12 | 地面贴花 | 小水洼贴花 |
| `env_outerlab_pre_decal_stain_a.png` | 75×15 | 地面贴花 | 湿渍贴花 |
| `env_outerlab_pre_fx_drip_a.png` | 33×72 | 地面贴花 | 滴水线和小水花 |
| `env_outerlab_pre_decal_puddle_long_b.png` | 156×21 | 地面贴花 | 长水洼（变体） |
| `env_outerlab_pre_decal_puddle_small_b.png` | 51×13 | 地面贴花 | 小水洼（变体） |
| `env_outerlab_pre_decal_stain_b.png` | 64×18 | 地面贴花 | 湿渍（变体） |
| `env_outerlab_pre_fx_drip_b.png` | 34×27 | 地面贴花 | 滴水（变体） |
| `env_outerlab_pre_prop_blast_door_closed_a.png` | 143×228 | 可走/可碰撞/可交互 | 防爆门，关；门洞补高到约 1.6 EH（关卡出口用） |
| `env_outerlab_pre_prop_blast_door_open_a.png` | 143×228 | 可走/可碰撞/可交互 | 防爆门，开；门洞约 1.6 EH |
| `env_outerlab_pre_prop_door_panel_a.png` | 48×102 | 可走/可碰撞/可交互 | 门控面板，通电（青色） |
| `env_outerlab_pre_collapse_heap_a.png` | 210×226 | 可走/可碰撞/可交互 | 坍塌堆，1.9 EH 高（走廊里的半截堵塞，可以跳上去） |
| `env_outerlab_pre_prop_blast_door_closed_b.png` | 121×190 | 可走/可碰撞/可交互 | 防爆门，关（变体，门洞约 1.35 EH） |
| `env_outerlab_pre_prop_blast_door_open_b.png` | 120×190 | 可走/可碰撞/可交互 | 防爆门，开（变体） |
| `env_outerlab_pre_prop_door_panel_b.png` | 25×102 | 可走/可碰撞/可交互 | 门控面板，通电（变体） |
| `env_outerlab_pre_collapse_heap_b.png` | 186×176 | 可走/可碰撞/可交互 | 坍塌堆（变体） |
| `env_outerlab_pre_collapse_block_a.png` | 274×304 | 可走/可碰撞/可交互 | 坍塌堵路：从地面堵到天花板，304 px 高（走廊净高 2.5 EH），完全过不去（R3、P1） |
| `env_outerlab_pre_collapse_doorway_a.png` | 177×304 | 可走/可碰撞/可交互 | 被坍塌板塞死的门洞，304 px 高 |
| `env_outerlab_pre_collapse_block_b.png` | 243×305 | 可走/可碰撞/可交互 | 坍塌堵路（变体） |
| `env_outerlab_pre_collapse_doorway_b.png` | 164×304 | 可走/可碰撞/可交互 | 塞死的门洞（变体） |
| `env_outerlab_pre_prop_blast_door_closed_c.png` | 109×200 | 可走/可碰撞/可交互 | 防爆门，关（第三款，门洞约 1.4 EH） |
| `env_outerlab_pre_prop_blast_door_open_c.png` | 109×200 | 可走/可碰撞/可交互 | 防爆门，开（第三款） |
| `env_outerlab_pre_prop_locker_toppled_a.png` | 94×49 | 可走/可碰撞/可交互 | 侧倒的储物柜，约 0.4 EH 高（R1 跳跃障碍） |
| `env_outerlab_pre_prop_cabinet_toppled_a.png` | 82×44 | 可走/可碰撞/可交互 | 仰倒的医疗柜 |
| `env_outerlab_pre_far_tower_01.png` | 57×113 | 背景 |  |
| `env_outerlab_pre_far_tower_02.png` | 58×160 | 背景 |  |
| `env_outerlab_pre_far_tower_03.png` | 60×81 | 背景 |  |
| `env_outerlab_pre_far_tower_04.png` | 58×128 | 背景 |  |
| `env_outerlab_pre_far_tower_05.png` | 77×102 | 背景 |  |
| `env_outerlab_pre_far_tower_06.png` | 51×126 | 背景 |  |
| `env_outerlab_pre_far_tower_07.png` | 88×176 | 背景 |  |
| `env_outerlab_pre_far_tower_08.png` | 83×130 | 背景 |  |
| `env_outerlab_pre_far_tower_09.png` | 83×219 | 背景 |  |
| `env_outerlab_pre_far_tower_10.png` | 86×166 | 背景 |  |
| `env_outerlab_pre_far_tower_11.png` | 54×163 | 背景 |  |
| `env_outerlab_pre_far_tower_12.png` | 111×166 | 背景 |  |
| `env_outerlab_pre_far_overpass_a.png` | 301×142 | 背景 | 远景：塌了一跨的高架 |
| `env_outerlab_pre_far_settlement_a.png` | 154×125 | 背景 | 远景：废墟崖上的聚集地，几点暖光（R8） |
| `env_outerlab_pre_far_crane_a.png` | 97×166 | 背景 | 远景：倾斜的塔吊 |
| `env_outerlab_pre_far_rubble_a.png` | 181×59 | 背景 | 远景：低矮废墟线 |
| `env_outerlab_pre_far_overpass_b.png` | 330×143 | 背景 | 远景高架（变体） |
| `env_outerlab_pre_far_settlement_b.png` | 164×133 | 背景 | 远景聚集地（变体） |
| `env_outerlab_pre_far_crane_b.png` | 159×151 | 背景 | 远景塔吊（变体） |
| `env_outerlab_pre_far_rubble_b.png` | 247×99 | 背景 | 远景废墟线（变体） |
| `env_outerlab_pre_mid_block_a.png` | 275×304 | 背景 | 中景：掏空的办公楼 |
| `env_outerlab_pre_mid_works_a.png` | 267×243 | 背景 | 中景：半塌厂房 |
| `env_outerlab_pre_mid_watertower_a.png` | 200×224 | 背景 | 中景：歪倒的水塔 |
| `env_outerlab_pre_mid_block_b.png` | 339×338 | 背景 | 中景办公楼（变体） |
| `env_outerlab_pre_mid_works_b.png` | 279×265 | 背景 | 中景厂房（变体） |
| `env_outerlab_pre_mid_watertower_b.png` | 213×233 | 背景 | 中景水塔（变体） |
| `env_outerlab_pre_wall_bay_overlook_a.png` | 288×240 | 背景，有透明开口，带 `_off` / `_emit` 闪烁状态 | R8 地标：观景窗墙段，窗洞透明，透出废城 |
| `env_outerlab_pre_wall_bay_overlook_b.png` | 304×240 | 背景，有透明开口，带 `_off` / `_emit` 闪烁状态 | R8 观景窗墙段（变体） |
| `env_outerlab_pre_prop_power_panel_a.png` | 129×126 | 可走/可碰撞/可交互 | R5 地标：配电面板，四个断路器各有形状记号（圆、三角、方、菱形），下面贴着手写标签 |
| `env_outerlab_pre_prop_breaker_off_a.png` | 32×80 | 可走/可碰撞/可交互 | 单个断路器，拉起（断开） |
| `env_outerlab_pre_prop_breaker_on_a.png` | 32×80 | 可走/可碰撞/可交互 | 单个断路器，按下（接通） |
| `env_outerlab_pre_prop_lever_up_a.png` | 34×92 | 可走/可碰撞/可交互 | 墙上拉闸，未拉 |
| `env_outerlab_pre_prop_lever_down_a.png` | 34×80 | 可走/可碰撞/可交互 | 墙上拉闸，已拉下 |
| `env_outerlab_pre_prop_power_panel_b.png` | 146×119 | 可走/可碰撞/可交互 | 配电面板（变体） |
| `env_outerlab_pre_prop_breaker_off_b.png` | 29×83 | 可走/可碰撞/可交互 | 断路器，断开（变体） |
| `env_outerlab_pre_prop_breaker_on_b.png` | 30×87 | 可走/可碰撞/可交互 | 断路器，接通（变体） |
| `env_outerlab_pre_prop_lever_up_b.png` | 42×105 | 可走/可碰撞/可交互 | 拉闸，未拉（变体） |
| `env_outerlab_pre_prop_lever_down_b.png` | 43×104 | 可走/可碰撞/可交互 | 拉闸，已拉下（变体） |
| `env_outerlab_pre_floor_hatch_closed_a.png` | 226×73 | 可走/可碰撞/可交互 | R6 地标：检修盖板 H-01，关着；和 floor_slab_a 同高，接在地面条带中间 |
| `env_outerlab_pre_floor_hatch_open_a.png` | 226×73 | 可走/可碰撞/可交互 | R6 检修盖板，打开（陷阱）；竖井下面接填充色 |
| `env_outerlab_pre_floor_hatch_closed_b.png` | 247×73 | 可走/可碰撞/可交互 | 检修盖板，关（变体） |
| `env_outerlab_pre_floor_hatch_open_b.png` | 248×73 | 可走/可碰撞/可交互 | 检修盖板，开（变体） |
| `env_outerlab_pre_gantry_frame_a.png` | 406×341 | 背景 | R4 地标：转运吊架（背景） |
| `env_outerlab_pre_gantry_platform_a.png` | 299×144 | 可走/可碰撞/可交互 | R4 转运平台，顶面可站（结尾整段塌落） |
| `env_outerlab_pre_landmark_column_a.png` | 88×343 | 背景 | R4 地标柱：带一道色环，两层都放在同一坐标（P2） |
| `env_outerlab_pre_gantry_frame_b.png` | 430×306 | 背景 | 转运吊架（变体） |
| `env_outerlab_pre_gantry_platform_b.png` | 204×112 | 可走/可碰撞/可交互 | 转运平台（变体） |
| `env_outerlab_pre_landmark_column_b.png` | 92×306 | 背景 | 地标柱（变体） |
| `env_outerlab_pre_tower_floor_a.png` | 132×181 | 背景 | R7 地标：压力桥塔的一层，上下边是直线，可叠三层 |
| `env_outerlab_pre_bridge_deck_a.png` | 247×71 | 可走/可碰撞/可交互 | R7 液压桥面，顶面可站，带液压臂 |
| `env_outerlab_pre_tower_winch_a.png` | 184×88 | 背景 | 压力桥塔顶的绞盘 |
| `env_outerlab_pre_tower_pin_a.png` | 66×88 | 可走/可碰撞/可交互 | 销钉机构（P4 操作件） |
| `env_outerlab_pre_tower_floor_b.png` | 147×218 | 背景 | 压力桥塔一层（变体） |
| `env_outerlab_pre_tower_winch_b.png` | 200×121 | 背景 | 塔顶绞盘（变体） |
| `env_outerlab_pre_bridge_deck_b.png` | 327×94 | 可走/可碰撞/可交互 | 液压桥面（变体） |
| `env_outerlab_pre_tower_pin_b.png` | 83×92 | 可走/可碰撞/可交互 | 销钉机构（变体） |
| `env_outerlab_pre_prop_argus_cam_side_a.png` | 65×47 | 可走/可碰撞/可交互 | ARGUS 墙装摄像头，侧面，镜头不亮（R8 结尾转向 Elias） |
| `env_outerlab_pre_prop_argus_cam_turned_a.png` | 55×47 | 可走/可碰撞/可交互 | ARGUS 摄像头，转向镜头外 |
| `env_outerlab_pre_prop_vent_a.png` | 55×66 | 可走/可碰撞/可交互 | 墙上通风格栅，完好 |
| `env_outerlab_pre_prop_vent_burst_a.png` | 65×91 | 可走/可碰撞/可交互 | 通风口被撞开（R2 巡犬伏击） |
| `env_outerlab_pre_prop_vent_ceiling_a.png` | 79×56 | 可走/可碰撞/可交互 | 顶上的通风口盖，垂开 |
| `env_outerlab_pre_prop_argus_cam_side_b.png` | 57×42 | 可走/可碰撞/可交互 | ARGUS 摄像头，侧面（变体） |
| `env_outerlab_pre_prop_argus_cam_turned_b.png` | 49×41 | 可走/可碰撞/可交互 | ARGUS 摄像头，转向（变体） |
| `env_outerlab_pre_prop_vent_b.png` | 55×62 | 可走/可碰撞/可交互 | 通风格栅（变体） |
| `env_outerlab_pre_prop_vent_burst_b.png` | 63×84 | 可走/可碰撞/可交互 | 被撞开的通风口（变体） |
| `env_outerlab_pre_prop_vent_ceiling_b.png` | 68×71 | 可走/可碰撞/可交互 | 顶部通风口盖（变体） |
| `env_outerlab_pre_decal_dust_steps_a.png` | 182×11 | 地面贴花 | R8 地面灰尘，上面只有一行脚印 |
| `env_outerlab_pre_decal_hazard_floor_a.png` | 102×10 | 地面贴花 | 地面危险斜纹（琥珀加斜纹 = 危险） |
| `env_outerlab_pre_prop_hazard_plate_a.png` | 33×22 | 可走/可碰撞/可交互 | 墙上的危险斜纹警示牌 |
| `env_outerlab_pre_decal_dust_steps_b.png` | 201×16 | 地面贴花 | 灰尘脚印（变体） |
| `env_outerlab_pre_decal_hazard_floor_b.png` | 122×17 | 地面贴花 | 地面斜纹（变体） |
| `env_outerlab_pre_prop_hazard_plate_b.png` | 35×30 | 可走/可碰撞/可交互 | 警示牌（变体） |
| `env_outerlab_pre_sky_a.png` | 1280×720 | 背景，横向重复 | 天空：灰冷阴天、没有太阳，横向重复；最远一层 |
| `env_outerlab_pre_far_strip_a.png` | 1792×360 | 背景，横向重复 | 远景条带：雾里的废城和聚集地，横向重复（由远景件排出来） |
| `env_outerlab_pre_mid_strip_a.png` | 2304×420 | 背景，横向重复 | 中景条带：近一些的废楼，横向重复 |
| `env_outerlab_pre_light_lamp_pool_a.png` | 302×302 | 光（加法） | 光：应急灯的琥珀光池，加法混合，中心对准灯 |
| `env_outerlab_pre_light_lamp_pool_small_a.png` | 162×162 | 光（加法） | 光：小琥珀光池（吊灯、灯管） |
| `env_outerlab_pre_light_floor_glint_a.png` | 242×45 | 光（加法） | 光：灯下地面和水洼的扁光斑 |
| `env_outerlab_pre_light_shaft_a.png` | 790×440 | 光（加法） | 光：从破口斜进来的冷灰日光，加法混合 |
| `env_outerlab_pre_light_pod_a.png` | 222×222 | 光（加法） | 光：治疗舱的冷白光（开场唯一的主光） |
| `env_outerlab_pre_fg_rubble_a.png` | 139×82 | 前景剪影 | 前景剪影：碎石堆（最暗一档） |
| `env_outerlab_pre_fg_cables_a.png` | 31×155 | 前景剪影 | 前景剪影：垂挂电缆 |
| `env_outerlab_pre_fg_vines_a.png` | 92×156 | 前景剪影 | 前景剪影：藤蔓 |
| `env_outerlab_pre_fg_girder_a.png` | 101×103 | 前景剪影 | 前景剪影：断梁 |
| `env_outerlab_pre_fg_heap_a.png` | 123×70 | 前景剪影 | 前景剪影：碎石土堆，放在画面下角 |

### 记忆层 `memory/`（181 个文件）

| 文件 | 尺寸 | 平面 | 用途 |
|---|---|---|---|
| `env_outerlab_mem_wall_bay_plain_a.png` | 208×240 | 背景 | 记忆层墙段：素墙（对应 pre 同名件） |
| `env_outerlab_mem_wall_bay_plain_b.png` | 208×240 | 背景 | 记忆层墙段：素墙（变体） |
| `env_outerlab_mem_wall_bay_window_a.png` | 304×240 | 背景 | 记忆层墙段：完好的观察窗，窗后是亮着的实验室 |
| `env_outerlab_mem_wall_bay_door_a.png` | 256×240 | 背景 | 记忆层墙段：完好的推拉门，门控面板有青色线 |
| `env_outerlab_mem_wall_bay_breach_a.png` | 272×240 | 背景，有透明开口 | 记忆层墙段：现实层破洞的位置是一扇同样大小的完好窗，窗格透明 |
| `env_outerlab_mem_wall_joint_a.png` | 38×240 | 背景 | 记忆层接缝壁柱 |
| `env_outerlab_mem_wall_upper_band_a.png` | 384×200 | 背景，横向重复 | 记忆层上层墙带：干净的高窗，横向重复 |
| `env_outerlab_mem_wall_upper_band_b.png` | 384×200 | 背景，横向重复 | 记忆层上层墙带（变体） |
| `env_outerlab_mem_wall_upper_breach_a.png` | 400×200 | 背景，有透明开口 | 记忆层：现实层大破口的位置是一整面完好的大窗，窗格透明 |
| `env_outerlab_mem_wall_upper_breach_b.png` | 432×200 | 背景，有透明开口 | 记忆层大窗（变体） |
| `env_outerlab_mem_wall_column_a.png` | 60×240 | 背景 | 记忆层结构立柱（刷漆混凝土，带护角） |
| `env_outerlab_mem_wall_column_upper_a.png` | 60×200 | 背景 | 记忆层上层立柱 |
| `env_outerlab_mem_ceiling_slab_a.png` | 240×53 | 可走/可碰撞/可交互，横向重复 | 记忆层天花板，嵌入式灯板，横向重复 |
| `env_outerlab_mem_girder_broken_a.png` | 118×44 | 背景 | 记忆层：现实层断梁的位置是一根完好的横梁 |
| `env_outerlab_mem_girder_beam_a.png` | 140×44 | 背景 | 记忆层工字钢横梁 |
| `env_outerlab_mem_girder_truss_a.png` | 116×46 | 背景 | 记忆层桁架 |
| `env_outerlab_mem_duct_a.png` | 64×42 | 背景 | 记忆层风管 |
| `env_outerlab_mem_floor_slab_a.png` | 256×73 | 可走/可碰撞/可交互，横向重复 | 记忆层地面：抛光深色地板，横向重复，站立面 y=0，与 pre 同高 |
| `env_outerlab_mem_floor_fill_a.png` | 16×16 | 可走/可碰撞/可交互，横竖重复 | 记忆层地面以下填充色块 |
| `env_outerlab_mem_prop_pod_open_a.png` | 194×131 | 可走/可碰撞/可交互 | R1 地标（记忆层）：干净、能用的治疗舱，青色指示点 |
| `env_outerlab_mem_prop_console_a.png` | 65×97 | 可走/可碰撞/可交互 | 记忆层：工作中的控制台，屏幕有青色线（可操作） |
| `env_outerlab_mem_prop_locker_open_a.png` | 51×124 | 可走/可碰撞/可交互 | 记忆层：关好的干净储物柜 |
| `env_outerlab_mem_prop_anchor_bench_a.png` | 141×91 | 可走/可碰撞/可交互 | R3 地标（记忆层）：整洁的工作台，测试架是空的（原型机在 Elias 身上） |
| `env_outerlab_mem_prop_lamp_cage_a.png` | 45×64 | 可走/可碰撞/可交互 | 记忆层：完好的壁灯，不亮（记忆层没有应急灯光） |
| `env_outerlab_mem_prop_junction_off_a.png` | 40×93 | 可走/可碰撞/可交互 | 记忆层：接线盒，青色指示线（可操作） |
| `env_outerlab_mem_prop_terminal_wall_a.png` | 53×76 | 可走/可碰撞/可交互 | 记忆层：工作中的壁挂终端，青色线 |
| `env_outerlab_mem_prop_lamp_hanging_a.png` | 50×92 | 可走/可碰撞/可交互 | 记忆层：完好的吊灯，不亮 |
| `env_outerlab_mem_far_tower_01.png` | 57×113 | 背景 |  |
| `env_outerlab_mem_far_tower_02.png` | 58×160 | 背景 |  |
| `env_outerlab_mem_far_tower_03.png` | 60×81 | 背景 |  |
| `env_outerlab_mem_far_tower_04.png` | 58×128 | 背景 |  |
| `env_outerlab_mem_far_tower_05.png` | 77×102 | 背景 |  |
| `env_outerlab_mem_far_tower_06.png` | 51×126 | 背景 |  |
| `env_outerlab_mem_far_tower_07.png` | 88×176 | 背景 |  |
| `env_outerlab_mem_far_tower_08.png` | 83×130 | 背景 |  |
| `env_outerlab_mem_far_tower_09.png` | 83×219 | 背景 |  |
| `env_outerlab_mem_far_tower_10.png` | 86×166 | 背景 |  |
| `env_outerlab_mem_far_tower_11.png` | 54×163 | 背景 |  |
| `env_outerlab_mem_far_tower_12.png` | 111×166 | 背景 |  |
| `env_outerlab_mem_far_overpass_a.png` | 301×142 | 背景 | 记忆层远景：完好的高架，上面有自动列车 |
| `env_outerlab_mem_far_settlement_a.png` | 154×125 | 背景 | 记忆层远景：现实层聚集地的位置是一栋整齐的矮楼 |
| `env_outerlab_mem_far_crane_a.png` | 97×166 | 背景 | 记忆层远景：立着的塔吊 |
| `env_outerlab_mem_far_rubble_a.png` | 181×59 | 背景 | 记忆层远景：一排完好的矮楼 |
| `env_outerlab_mem_mid_block_a.png` | 275×304 | 背景 | 记忆层中景：完好的办公楼 |
| `env_outerlab_mem_mid_works_a.png` | 267×243 | 背景 | 记忆层中景：完好的厂房 |
| `env_outerlab_mem_mid_watertower_a.png` | 200×224 | 背景 | 记忆层中景：立着的水塔 |
| `env_outerlab_mem_mid_block_b.png` | 339×338 | 背景 | 记忆层中景办公楼（变体） |
| `env_outerlab_mem_mid_works_b.png` | 279×265 | 背景 | 记忆层中景厂房（变体） |
| `env_outerlab_mem_mid_watertower_b.png` | 213×233 | 背景 | 记忆层中景水塔（变体） |
| `env_outerlab_mem_wall_bay_window_b.png` | 240×240 | 背景 | 记忆层墙段：完好观察窗（变体） |
| `env_outerlab_mem_wall_bay_door_b.png` | 256×240 | 背景 | 记忆层墙段：完好推拉门（变体） |
| `env_outerlab_mem_wall_bay_breach_b.png` | 240×240 | 背景，有透明开口 | 记忆层墙段：现实层破洞位置的完好窗（变体） |
| `env_outerlab_mem_wall_bay_overlook_a.png` | 288×240 | 背景，有透明开口 | R8 地标（记忆层）：完好的观景窗，窗格透明 |
| `env_outerlab_mem_wall_bay_overlook_b.png` | 304×240 | 背景，有透明开口 | R8 观景窗（记忆层，变体） |
| `env_outerlab_mem_wall_column_b.png` | 44×240 | 背景 | 记忆层立柱（细，变体） |
| `env_outerlab_mem_wall_column_broken_a.png` | 60×240 | 背景 | 记忆层：现实层断柱的位置是完好的整根立柱（240 高，比断柱高） |
| `env_outerlab_mem_wall_column_broken_b.png` | 44×240 | 背景 | 记忆层：断柱位置的完好立柱（变体） |
| `env_outerlab_mem_ceiling_slab_b.png` | 304×47 | 可走/可碰撞/可交互，横向重复 | 记忆层天花板（变体），横向重复 |
| `env_outerlab_mem_girder_broken_b.png` | 107×42 | 背景 | 记忆层：断梁位置的完好横梁 |
| `env_outerlab_mem_girder_truss_b.png` | 106×41 | 背景 | 记忆层桁架（变体） |
| `env_outerlab_mem_duct_b.png` | 90×44 | 背景 | 记忆层风管（变体） |
| `env_outerlab_mem_fixture_amber_b.png` | 82×73 | 背景 | 记忆层：吊灯架，灯管亮着均匀的白光 |
| `env_outerlab_mem_fixture_dead_a.png` | 87×65 | 背景 | 记忆层：吊灯架，完好不亮 |
| `env_outerlab_mem_floor_slab_b.png` | 256×46 | 可走/可碰撞/可交互，横向重复 | 记忆层地面（薄板，变体），横向重复 |
| `env_outerlab_mem_floor_end_a.png` | 416×98 | 可走/可碰撞/可交互 | 记忆层：现实层地面断口的位置，地面是完整的（P2） |
| `env_outerlab_mem_floor_end_b.png` | 486×88 | 可走/可碰撞/可交互 | 记忆层：完整地面（变体） |
| `env_outerlab_mem_platform_chain_a.png` | 193×162 | 可走/可碰撞/可交互 | 记忆层：钢索吊的预制混凝土平台 |
| `env_outerlab_mem_platform_catwalk_a.png` | 182×58 | 可走/可碰撞/可交互 | 记忆层钢走道平台 |
| `env_outerlab_mem_platform_ledge_a.png` | 84×112 | 可走/可碰撞/可交互 | 记忆层短台 |
| `env_outerlab_mem_platform_chain_b.png` | 205×160 | 可走/可碰撞/可交互 | 记忆层吊平台（变体） |
| `env_outerlab_mem_platform_catwalk_b.png` | 191×63 | 可走/可碰撞/可交互 | 记忆层钢走道（变体） |
| `env_outerlab_mem_platform_ledge_b.png` | 88×72 | 可走/可碰撞/可交互 | 记忆层短台（变体） |
| `env_outerlab_mem_oneway_grating_a.png` | 259×62 | 可走/可碰撞/可交互 | 记忆层单向台：钢格栅 |
| `env_outerlab_mem_oneway_scaffold_a.png` | 174×80 | 可走/可碰撞/可交互 | 记忆层单向台：铝制检修走道 |
| `env_outerlab_mem_oneway_grating_b.png` | 211×42 | 可走/可碰撞/可交互 | 记忆层单向台：钢格栅（变体） |
| `env_outerlab_mem_oneway_scaffold_b.png` | 173×56 | 可走/可碰撞/可交互 | 记忆层单向台：检修走道（变体） |
| `env_outerlab_mem_stairs_concrete_a.png` | 174×144 | 可走/可碰撞/可交互 | 记忆层混凝土楼梯 |
| `env_outerlab_mem_stairs_steel_a.png` | 167×145 | 可走/可碰撞/可交互 | 记忆层钢检修梯 |
| `env_outerlab_mem_ramp_slab_a.png` | 180×106 | 可走/可碰撞/可交互 | 记忆层：塌板斜坡位置是同坡度的完好坡道 |
| `env_outerlab_mem_stairs_concrete_b.png` | 170×126 | 可走/可碰撞/可交互 | 记忆层楼梯（变体） |
| `env_outerlab_mem_stairs_steel_b.png` | 155×127 | 可走/可碰撞/可交互 | 记忆层钢梯（变体） |
| `env_outerlab_mem_ramp_slab_b.png` | 204×75 | 可走/可碰撞/可交互 | 记忆层坡道（变体） |
| `env_outerlab_mem_prop_pod_closed_a.png` | 185×94 | 可走/可碰撞/可交互 | R1 地标（记忆层）：关着的治疗舱，干净，青色指示点 |
| `env_outerlab_mem_prop_anchor_bench_empty_a.png` | 149×87 | 可走/可碰撞/可交互 | 记忆层：整洁的工作台，测试架空着 |
| `env_outerlab_mem_prop_stool_a.png` | 56×52 | 可走/可碰撞/可交互 | 记忆层：立着的实验凳 |
| `env_outerlab_mem_prop_anchor_bench_b.png` | 125×85 | 可走/可碰撞/可交互 | R3 地标（记忆层，变体）：工作台，测试架空着 |
| `env_outerlab_mem_prop_anchor_bench_empty_b.png` | 117×82 | 可走/可碰撞/可交互 | 记忆层工作台（变体） |
| `env_outerlab_mem_prop_stool_b.png` | 49×50 | 可走/可碰撞/可交互 | 记忆层实验凳（变体） |
| `env_outerlab_mem_prop_junction_on_a.png` | 41×92 | 可走/可碰撞/可交互 | 记忆层接线盒，拉下，青色线 |
| `env_outerlab_mem_prop_junction_broken_a.png` | 57×92 | 可走/可碰撞/可交互 | 记忆层：损坏接线盒位置的完好接线盒 |
| `env_outerlab_mem_prop_console_b.png` | 59×91 | 可走/可碰撞/可交互 | 记忆层控制台（变体） |
| `env_outerlab_mem_prop_terminal_wall_b.png` | 53×82 | 可走/可碰撞/可交互 | 记忆层壁挂终端（变体） |
| `env_outerlab_mem_prop_junction_off_b.png` | 39×90 | 可走/可碰撞/可交互 | 记忆层接线盒（变体） |
| `env_outerlab_mem_prop_junction_on_b.png` | 44×90 | 可走/可碰撞/可交互 | 记忆层接线盒，拉下（变体） |
| `env_outerlab_mem_prop_junction_broken_b.png` | 43×90 | 可走/可碰撞/可交互 | 记忆层完好接线盒（变体） |
| `env_outerlab_mem_prop_lamp_broken_a.png` | 46×100 | 可走/可碰撞/可交互 | 记忆层：坏吊灯位置的完好吊灯，不亮 |
| `env_outerlab_mem_prop_beacon_a.png` | 42×55 | 可走/可碰撞/可交互 | 记忆层警示灯，不亮 |
| `env_outerlab_mem_prop_lamp_tube_a.png` | 93×42 | 可走/可碰撞/可交互 | 记忆层灯管架，均匀白光 |
| `env_outerlab_mem_prop_lamp_cage_b.png` | 42×71 | 可走/可碰撞/可交互 | 记忆层壁灯（变体） |
| `env_outerlab_mem_prop_lamp_hanging_b.png` | 53×82 | 可走/可碰撞/可交互 | 记忆层吊灯（变体） |
| `env_outerlab_mem_prop_lamp_broken_b.png` | 45×96 | 可走/可碰撞/可交互 | 记忆层完好吊灯（变体） |
| `env_outerlab_mem_prop_beacon_b.png` | 35×52 | 可走/可碰撞/可交互 | 记忆层警示灯（变体） |
| `env_outerlab_mem_prop_lamp_tube_b.png` | 94×57 | 可走/可碰撞/可交互 | 记忆层灯管架（变体） |
| `env_outerlab_mem_prop_lockers_a.png` | 66×124 | 可走/可碰撞/可交互 | 记忆层两只储物柜 |
| `env_outerlab_mem_prop_cart_a.png` | 81×54 | 可走/可碰撞/可交互 | 记忆层：翻倒推车位置的立着的推车 |
| `env_outerlab_mem_prop_gurney_a.png` | 110×60 | 可走/可碰撞/可交互 | 记忆层病床推车，干净床单 |
| `env_outerlab_mem_prop_cabinet_a.png` | 40×78 | 可走/可碰撞/可交互 | 记忆层文件柜，抽屉都关着 |
| `env_outerlab_mem_prop_locker_open_b.png` | 41×124 | 可走/可碰撞/可交互 | 记忆层储物柜，关着（变体） |
| `env_outerlab_mem_prop_lockers_b.png` | 69×124 | 可走/可碰撞/可交互 | 记忆层储物柜（变体） |
| `env_outerlab_mem_prop_cart_b.png` | 88×58 | 可走/可碰撞/可交互 | 记忆层推车（变体） |
| `env_outerlab_mem_prop_gurney_b.png` | 129×66 | 可走/可碰撞/可交互 | 记忆层病床（变体） |
| `env_outerlab_mem_prop_cabinet_b.png` | 46×91 | 可走/可碰撞/可交互 | 记忆层文件柜（变体） |
| `env_outerlab_mem_prop_pipe_vertical_a.png` | 59×166 | 可走/可碰撞/可交互 | 记忆层竖管 |
| `env_outerlab_mem_prop_pipe_horizontal_a.png` | 115×59 | 可走/可碰撞/可交互 | 记忆层横管 |
| `env_outerlab_mem_prop_cables_floor_a.png` | 130×16 | 可走/可碰撞/可交互 | 记忆层：地上电缆位置的线槽盖板 |
| `env_outerlab_mem_prop_drum_a.png` | 45×71 | 可走/可碰撞/可交互 | 记忆层铁桶 |
| `env_outerlab_mem_prop_pipe_vertical_b.png` | 59×153 | 可走/可碰撞/可交互 | 记忆层竖管（变体） |
| `env_outerlab_mem_prop_pipe_horizontal_b.png` | 115×57 | 可走/可碰撞/可交互 | 记忆层横管（变体） |
| `env_outerlab_mem_prop_cables_floor_b.png` | 104×19 | 可走/可碰撞/可交互 | 记忆层线槽（变体） |
| `env_outerlab_mem_prop_drum_b.png` | 41×67 | 可走/可碰撞/可交互 | 记忆层铁桶（变体） |
| `env_outerlab_mem_prop_chair_a.png` | 49×68 | 可走/可碰撞/可交互 | 记忆层：立着的实验椅 |
| `env_outerlab_mem_prop_chair_b.png` | 50×74 | 可走/可碰撞/可交互 | 记忆层椅子（变体） |
| `env_outerlab_mem_prop_locker_toppled_a.png` | 97×51 | 可走/可碰撞/可交互 | 记忆层：侧倒柜子位置的矮储物凳 |
| `env_outerlab_mem_prop_cabinet_toppled_a.png` | 87×56 | 可走/可碰撞/可交互 | 记忆层：仰倒医疗柜位置的矮推车 |
| `env_outerlab_mem_prop_blast_door_closed_a.png` | 143×228 | 可走/可碰撞/可交互 | 记忆层防爆门，关 |
| `env_outerlab_mem_prop_blast_door_open_a.png` | 143×228 | 可走/可碰撞/可交互 | 记忆层防爆门，开 |
| `env_outerlab_mem_prop_door_panel_a.png` | 48×102 | 可走/可碰撞/可交互 | 记忆层门控面板，青色线 |
| `env_outerlab_mem_prop_blast_door_closed_b.png` | 121×190 | 可走/可碰撞/可交互 | 记忆层防爆门，关（变体） |
| `env_outerlab_mem_prop_blast_door_open_b.png` | 120×190 | 可走/可碰撞/可交互 | 记忆层防爆门，开（变体） |
| `env_outerlab_mem_prop_door_panel_b.png` | 25×102 | 可走/可碰撞/可交互 | 记忆层门控面板（变体） |
| `env_outerlab_mem_prop_blast_door_closed_c.png` | 109×200 | 可走/可碰撞/可交互 | 记忆层防爆门，关（第三款） |
| `env_outerlab_mem_prop_blast_door_open_c.png` | 109×200 | 可走/可碰撞/可交互 | 记忆层防爆门，开（第三款） |
| `env_outerlab_mem_prop_power_panel_a.png` | 143×125 | 可走/可碰撞/可交互 | R5 地标（记忆层）：完好的配电面板，四个断路器保留同样的形状记号 |
| `env_outerlab_mem_prop_breaker_off_a.png` | 31×68 | 可走/可碰撞/可交互 | 记忆层断路器，断开 |
| `env_outerlab_mem_prop_breaker_on_a.png` | 31×68 | 可走/可碰撞/可交互 | 记忆层断路器，接通 |
| `env_outerlab_mem_prop_lever_up_a.png` | 33×81 | 可走/可碰撞/可交互 | 记忆层拉闸，未拉 |
| `env_outerlab_mem_prop_lever_down_a.png` | 31×78 | 可走/可碰撞/可交互 | 记忆层拉闸，已拉下 |
| `env_outerlab_mem_prop_power_panel_b.png` | 149×117 | 可走/可碰撞/可交互 | 记忆层配电面板（变体） |
| `env_outerlab_mem_prop_breaker_off_b.png` | 28×78 | 可走/可碰撞/可交互 | 记忆层断路器，断开（变体） |
| `env_outerlab_mem_prop_breaker_on_b.png` | 30×82 | 可走/可碰撞/可交互 | 记忆层断路器，接通（变体） |
| `env_outerlab_mem_prop_lever_up_b.png` | 41×99 | 可走/可碰撞/可交互 | 记忆层拉闸，未拉（变体） |
| `env_outerlab_mem_prop_lever_down_b.png` | 41×101 | 可走/可碰撞/可交互 | 记忆层拉闸，已拉下（变体） |
| `env_outerlab_mem_floor_hatch_closed_a.png` | 226×73 | 可走/可碰撞/可交互 | R6 地标（记忆层）：检修盖板，关；灰白安全斜纹 |
| `env_outerlab_mem_floor_hatch_open_a.png` | 226×73 | 可走/可碰撞/可交互 | 记忆层检修盖板，开 |
| `env_outerlab_mem_floor_hatch_closed_b.png` | 247×73 | 可走/可碰撞/可交互 | 记忆层检修盖板，关（变体） |
| `env_outerlab_mem_floor_hatch_open_b.png` | 248×73 | 可走/可碰撞/可交互 | 记忆层检修盖板，开（变体） |
| `env_outerlab_mem_gantry_frame_a.png` | 406×341 | 背景 | R4 地标（记忆层）：完好的转运吊架 |
| `env_outerlab_mem_gantry_platform_a.png` | 299×144 | 可走/可碰撞/可交互 | 记忆层转运平台，完好（现实层结尾塌落，记忆层的地板是好的） |
| `env_outerlab_mem_landmark_column_a.png` | 88×343 | 背景 | R4 地标柱（记忆层），同一道色环 |
| `env_outerlab_mem_gantry_frame_b.png` | 430×306 | 背景 | 记忆层转运吊架（变体；左腿仍略弯，R4 主用 a 款） |
| `env_outerlab_mem_gantry_platform_b.png` | 204×112 | 可走/可碰撞/可交互 | 记忆层转运平台（变体） |
| `env_outerlab_mem_landmark_column_b.png` | 92×306 | 背景 | 记忆层地标柱（变体） |
| `env_outerlab_mem_tower_floor_a.png` | 132×181 | 背景 | R7 地标（记忆层）：压力桥塔的一层，可叠三层 |
| `env_outerlab_mem_bridge_deck_a.png` | 247×71 | 可走/可碰撞/可交互 | 记忆层液压桥面 |
| `env_outerlab_mem_tower_winch_a.png` | 184×88 | 背景 | 记忆层塔顶绞盘 |
| `env_outerlab_mem_tower_pin_a.png` | 66×88 | 可走/可碰撞/可交互 | 记忆层销钉机构，青色状态线（工程师演示 P4） |
| `env_outerlab_mem_tower_floor_b.png` | 147×218 | 背景 | 记忆层压力桥塔一层（变体） |
| `env_outerlab_mem_tower_winch_b.png` | 200×121 | 背景 | 记忆层塔顶绞盘（变体） |
| `env_outerlab_mem_bridge_deck_b.png` | 327×94 | 可走/可碰撞/可交互 | 记忆层液压桥面（变体） |
| `env_outerlab_mem_tower_pin_b.png` | 83×92 | 可走/可碰撞/可交互 | 记忆层销钉机构（变体） |
| `env_outerlab_mem_prop_argus_cam_side_a.png` | 72×49 | 可走/可碰撞/可交互 | 记忆层 ARGUS 摄像头，侧面，镜头不亮 |
| `env_outerlab_mem_prop_argus_cam_turned_a.png` | 53×49 | 可走/可碰撞/可交互 | 记忆层 ARGUS 摄像头，转向 |
| `env_outerlab_mem_prop_vent_a.png` | 56×55 | 可走/可碰撞/可交互 | 记忆层通风格栅 |
| `env_outerlab_mem_prop_vent_burst_a.png` | 57×69 | 可走/可碰撞/可交互 | 记忆层：被撞开通风口的位置是完好的通风口 |
| `env_outerlab_mem_prop_vent_ceiling_a.png` | 89×41 | 可走/可碰撞/可交互 | 记忆层顶部通风口，关着 |
| `env_outerlab_mem_prop_argus_cam_side_b.png` | 59×38 | 可走/可碰撞/可交互 | 记忆层摄像头，侧面（变体） |
| `env_outerlab_mem_prop_argus_cam_turned_b.png` | 50×39 | 可走/可碰撞/可交互 | 记忆层摄像头，转向（变体） |
| `env_outerlab_mem_prop_vent_b.png` | 55×51 | 可走/可碰撞/可交互 | 记忆层通风格栅（变体） |
| `env_outerlab_mem_prop_vent_burst_b.png` | 59×56 | 可走/可碰撞/可交互 | 记忆层完好通风口（变体） |
| `env_outerlab_mem_prop_vent_ceiling_b.png` | 70×39 | 可走/可碰撞/可交互 | 记忆层顶部通风口（变体） |
| `env_outerlab_mem_far_overpass_b.png` | 330×143 | 背景 | 记忆层远景高架（变体） |
| `env_outerlab_mem_far_settlement_b.png` | 164×133 | 背景 | 记忆层：聚集地位置的普通矮楼（变体） |
| `env_outerlab_mem_far_crane_b.png` | 159×151 | 背景 | 记忆层塔吊（变体） |
| `env_outerlab_mem_far_rubble_b.png` | 247×99 | 背景 | 记忆层矮楼排（变体） |
| `env_outerlab_mem_prop_security_gate_closed_a.png` | 117×304 | 可走/可碰撞/可交互 | 只在记忆层：R4 安保闸，关着，304 px 高能堵住走廊（被动边界） |
| `env_outerlab_mem_prop_security_gate_open_a.png` | 117×304 | 可走/可碰撞/可交互 | 只在记忆层：安保闸，打开 |
| `env_outerlab_mem_platform_side_a.png` | 267×86 | 可走/可碰撞/可交互 | 只在记忆层：R7 顶层侧台（二段跳加切层才能上） |
| `env_outerlab_mem_platform_balcony_a.png` | 134×83 | 可走/可碰撞/可交互 | 只在记忆层：墙上的检修小平台 |
| `env_outerlab_mem_sky_a.png` | 1280×720 | 背景，横向重复 | 记忆层天空：平常的白天，清透的冷灰蓝天光，不加雾，横向重复（同一种子，云的位置和现实层对应） |
| `env_outerlab_mem_far_strip_a.png` | 1792×360 | 背景，横向重复 | 记忆层远景条带：完好的城市，和现实层同样的排布 |
| `env_outerlab_mem_mid_strip_a.png` | 2304×420 | 背景，横向重复 | 记忆层中景条带，和现实层同样的排布 |
