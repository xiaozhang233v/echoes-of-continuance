# sprite-gen 路径修正与管线基线验证（2026-11-04）

> **给 Codex：** 不提交、不推送、不切分支。不出图，不联网，不改 `game/` 下任何文件。sprite-gen 已装在 `output/tools/sprite-gen`（v3.15.0）。

## 目标

确认新版 sprite-gen 能重建出现有 Elias 素材。只有能重建，才能在这条管线上加新攻击。

## 1. 去掉写死的旧路径

`assets/characters/elias_final/source/` 下的脚本写死了 `C:/Users/jstzl/.claude/skills/sprite-gen`。改成：优先读环境变量 `SPRITE_GEN_ROOT`，否则默认用仓库内的 `output/tools/sprite-gen`（按脚本位置计算相对路径）。同时兼容 `.venv/Scripts` 和 `.venv/bin`。

只改路径解析，不改其他逻辑。至少涉及 `build_all.py`、`gen_v2.py`、`gen_v6.py`、`inbetween_final.py`、`final_shot/run_shot.sh`、`final_pin/run_pin.sh`，用 `grep -rn jstzl` 找全；生成物里的历史记录（`*.report.json`、`*.log`、`qa-notes.md`）不要改。

## 2. 重建并比较

依赖 `numpy`、`Pillow`、`scipy`、`scikit-image`，系统 Python 已有。在 `assets/characters/elias_final/source/` 运行：

```bash
ELIAS_SET=final ELIAS_BH=120 python build_all.py --pixel
```
```bash
ELIAS_SET=final ELIAS_BH=120 python register.py
```
```bash
ELIAS_SET=final ELIAS_BH=120 python export_godot.py ../../../../.scratch/elias-rebuild
```

把 `.scratch/elias-rebuild` 和 `game/assets/characters/elias` 逐文件比较（`.png`、`manifest.json`），`manifest.json` 里 `exported` 日期不同可以忽略。`*.import` 不比较。

## 3. 汇报

把结果写到 `.scratch/sprite-gen-baseline.txt`：相同、不同、缺失的文件数，以及不同文件的名单。

- 全部相同：写明"基线通过"。
- 有差异：判断来源（新版 `bake_breathe_sequence`、依赖版本、还是别的）。差异只在 `idle` / `idle_armed` 呼吸帧时，比较改动像素数量，并说明是否可以固定这部分现有文件来保持不变。**不要覆盖任何现有素材。**

用中文汇报。
