# ???????? ? 2026-11-04

???? `CODEX_TASK_move-backtool-2026-11-04.md`???????????????????????????

- `back_tool_pixel.png` ??? `char_elias_idle.png` ? 0 ????????13?18??? 149 ??? RGBA ????????
- ???????? 120 px ???????????????????15 ?????????????????????????
- ?????????????????? 1 ????????? 6?74 px?????? 6?58 px???? `back_track.json` ? `back_tool_validation.json`?
- ??? `move-sheet.png`?`detail-compare.png`??? GIF ???????GIF ??????????`back_tool_gif_check.png` ????? GIF ????????
- `body/frames/`?`normalized/`?????? `game/` ??????? `back_tool.png`?`composed/` ??????????????????`v4/validate_final.py` ???????????
- ?????????? `compose_move.py`?`make_move_previews.py`?`detail_compare.py --final`??? sprite-gen Python?`-B`??

---

# 跑停和跳跃第四版 — 2026-11-04

按 `CODEX_TASK_move-compose-v4-2026-11-04.md` 完成离线合成，只写入 `final_move/`。没有联网、生成或重画原画，没有修改 `game/`，没有提交、推送或切换分支。

第三版 107 个文件已先存入 `round3/`，逐文件 SHA256 校验通过，清单为 `round3/archive-sha256.json`。当前四个帧目录各保留 15 帧；旧 f1–f4 和早期残留 d4 已移出活动输出，历史备份保留。

## 来源与输出

| 帧 | 来源、姿势序号 |
|---|---|
| rs1–rs3 | body/raw/run_start_body_c1.png，1–3 |
| st1–st3 | v3/raw/stop_small_body_c2.png，1–3 |
| j1–j4、j6 | v3/raw/leap_arms_body_c1.png，1–4、6 |
| j5 | v4/raw/fall_fix_body_c1.png，2 |
| d1–d3 | v4/raw/dj_push_body_c2.png，2–4 |

已更新三个普通 GIF、三个 `_slow4.gif`、`move-sheet.png` 及衔接检查图。像素画布 200×175，脚线 y=158；120 px 指统一美术尺度，不把收腿姿势强行拉到 120 px 高。头部匹配最大误差 1.477%，落地帧头部校正不超过 5 美术像素，空中姿势无局部形变。

## 精细度比较

实际运行四种方案：原 `pix_rows.py` 面积采样、轻锐化后面积采样、sprite-gen kcentroid、kcentroid detail_bias。后两者直接使用本地 `sprite_gen/frames/extract.py` 实现，依据 `output/tools/sprite-gen/docs/pixel-unfake.md`。固定同一调色板及 alpha/cyan 遮罩；原面积采样逐字节复现第三版，四种方案最终 alpha 相同。四方案图为 `v4/detail-methods.png`，原始指标为 `v4/detail-metrics.json`。

| 样本 | 实际颜色数 | 第三版有效色数 | 仅更换锐化采样 | 最终第四版有效色数 | 最终暗描边覆盖 |
|---|---:|---:|---:|---:|---:|
| idle0 | 31 | 25.64 | 25.64 | 25.64 | 98.01% |
| run5 | 31 | 25.09 | 25.09 | 25.09 | 100.00% |
| rs2 | 31 | 22.62 | 23.09 | 23.09 | 98.79% |
| st1 | 31 | 22.11 | 22.24 | 22.23 | 99.54% |
| j3 | 31 | 23.05 | 23.07 | 23.10 | 98.67% |

有效色数是颜色频率的 `2^Shannon entropy`，不是主观质量评分。暗描边覆盖是四邻域内侧轮廓中亮度小于 55 的比例，青光和高光也会中断暗色。最终第四版还包含武器变化，只有中间两列是控制变量下的采样对照。

五帧虽然都用了 31 色，精细度仍不同。外描边本来已连续；主要差距在内部层次。idle 的亮度 10/50/90 分位为 22.48/56.74/175.42，原 rs2/st1/j3 的亮度中位数为 71.21/83.45/81.16。新原画的衣服、肩甲整体更亮、更平。六档亮度区间 `[0,45)、[45,85)、[85,125)、[125,165)、[165,205)、[205,256)` 的逐档像素数保存在对照 JSON。

目视检查：idle 的肩甲边缘、皮带、膝部和靴子层次更丰富；run 源像素少，但内部深色分割仍清楚。新帧肩甲本身较像整块亮色，皮带与绑腿细线更容易合并。轻锐化后腰带、绑腿和靴子边界略清楚，但肩甲、布料仍未完全达到 idle 的层次。kcentroid 两种模式会把脸、围巾、肩甲压成硬色块、增加暗碎点，有效色数约降到 19，目视更偏离 idle，因此未选用。

| 样本 | 原图人物尺寸或前景 | 中间校正倍数 | 每输出像素对应原始像素 |
|---|---|---:|---:|
| idle | 496×1305 | — | 11.03 |
| run5 | 前景 216×410，源格 1000×800 | — | 3.90 |
| rs2 | 288×596 | 1.1130 | 5.39 |
| st1 | 380×620 | 1.0162 | 5.90 |
| j3 | 249×358 | 1.6370 | 3.66 |

j3 在六姿势一行里分到的像素最少，放大不能补回细节；但 run 的采样密度也只有 3.90，不能把差距全归因于分辨率。原始身体直接 BOX 缩小与“BICUBIC 校正后再 BOX”也实际比较过：rs2/st1/j3 平均 RGB 绝对差为 2.93/4.01/3.85（0–255），alpha 阈值差异 26/40/23 像素。该实验包含尺寸取整及网格相位，不能全部解释成模糊。本版保留既有头部、脚线及挂点网格，用不改形状的颜色处理改善细节。

全部 15 帧统一采用 **area_sharp**：

- RGB UnsharpMask：半径 1.2 源像素，强度 65%，threshold=3。
- 局部对比：GaussianBlur 半径 8 源像素，`RGB + 0.12 × (RGB − local_mean)`。
- 原 BOX 面积采样、`final_air/pal_v6.png`、无抖动，固定描边 `(24,22,21)` 和青光 `(120,236,255)`。
- alpha/cyan 从未增强输入独立采样，覆盖阈值仍为 alpha>0.5 或 cyan>0.2。身体一像素外描边，武器沿用内侧描边。逐帧断言锐化前后 alpha 完全相同。

`detail-compare.png` 将 idle、run、rs2、st1、j3 并排，严格最近邻放大 6 倍。最终指标及 SHA256 见 `v4/detail-final.json`。改善有限，没有声称恢复了原画中不存在的细节。

## 武器

全部使用原 `back_tool.png`，SHA256 与第三版一致，不补画、不按姿势缩放。共同密度转换从 11.0251 转至 5.9940，每帧美术尺度为 1。武器在身体后层，只做刚性平移和旋转，最终角度 −26.00° 至 +35.00°，均满足 ±35°。

取消隐藏回退及活动轨迹的 hidden 字段。挂点搜索参考躯干倾角；j3/d3 因围巾和手臂遮挡，需要较大的相对角度调整。未把这些帧的挂接观感描述为完全解决。

idle 基准是原 S1 图上提取的可见武器遮罩，在原始画布按相同面积规则换算为 164 像素，不计额外描边；60% 门槛取上整为 99。15 帧最终露出面积 100–111 像素，即 **60.98%–67.68%**；最少是 d1。源图、像素覆盖、最终渲染露出轮廓均断言恰好一个八连通块、接触身体且达到面积门槛。

`v4/weapon-visibility-check.png` 将露出部分标红，`back_track.json` 保存来源、挂点、角度和面积。接触检查包含围巾等身体部分，j3 的直接背部挂接感仍弱。

## 预览及检查

跑停与第三版相同：起跑各 3 tick，完整 run 循环一次，st1/st2/st3 为 3/2/2 tick，减速滑动 12 px。单跳为 `j1 3、j2 2、j3 16、j4 9、j5 12、j6 5`。

二段跳为 `j1 3、j2 2、j3 16、j4 2、d1 3、d2 3、d3 10、j4 6、j5 14、j6 5`，前后各 idle 12 tick。任务未指定二段跳前 j4 长度，本版取 2 tick，在第一次飞行第 20 tick 接第二次冲量，早于 20.5 tick 顶点。

| 预览 | tick | 普通时长 | 四倍慢放 | GIF 存储帧数 |
|---|---:|---:|---:|---:|
| run_stop | 88 | 1470 ms | 5880 ms | 59 |
| jump | 71 | 1180 ms | 4720 ms | 41 |
| double_jump | 88 | 1470 ms | 5880 ms | 57 |

GIF 合并连续相同画面，存储帧数不等于 tick 数；已按累计时长解码回读并逐帧核对像素，慢放严格为四倍。单跳保留 41 tick、114 px 抛物线。二段跳高度连续、同重力，第二顶点约 154.08 px；受指定停留时长及落地时刻约束，顶点落在 d3 内，最后约 4 tick 已开始下降，没有修改指定时长。

已打开检查 6 倍对照图、动作总览、衔接图、武器标红图，以及六个 GIF 的实际解码关键帧图 `v4/gif-frame-check.png`。连续播放目视检查未完成：浏览器访问宿主不可用，资源管理器打开 GIF 被自动审批拒绝，返回 `Computer Use was not approved to use explorer`。视觉判断依据输出图片和解码帧，没有声称已在播放器中连续观看。

## 最不自然的三帧

1. **d2**：从 d1 紧收腿突然伸成长斜线，后腿蹬出跨度大，3 tick 的轮廓过渡仍硬。
2. **j6**：从 j5 转到低蹲落地，肩头和重心下降明显；骨盆平移及接地修正避免漂浮，但不能消除原画姿势差。
3. **j3**：刀头露出且无碎片，但主要从飘带后方出现，与背部的视觉连接较弱。更贴近躯干角度的备选挂点会让刀头伸到头顶上方，目视更差，未采用。

## 复现与验证

```powershell
& 'output/tools/sprite-gen/.venv/Scripts/python.exe' -B 'assets/characters/elias_final/source/final_move/compose_move.py'
& 'output/tools/sprite-gen/.venv/Scripts/python.exe' -B 'assets/characters/elias_final/source/final_move/make_move_previews.py'
& 'output/tools/sprite-gen/.venv/Scripts/python.exe' -B 'assets/characters/elias_final/source/final_move/detail_compare.py' --final
& 'output/tools/sprite-gen/.venv/Scripts/python.exe' -B 'assets/characters/elias_final/source/final_move/v4/validate_final.py'
```

完整采样实验运行不带 `--final` 的 `detail_compare.py`。验证重新从身体、原武器及轨迹复现 15 帧，与保存的合成和像素图逐字节比较；校验 107 个归档文件、原武器、源文件哈希、六个 GIF、活动帧集合及 `game/` 的 2830 个文件。结果见 `v4/validation.json`。当前分支和 HEAD 与开始时一致。
