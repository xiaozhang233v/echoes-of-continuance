# 固定武器：透视帧厚度颜色（2026-11-04）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不改 `game/`。只改 `assets/characters/elias_final/source/final_combo/compose_combo.py`，不改 `tool_track.json` 的握点和角度。

`composed-sheet.png` 里 b2–b5 的厚度层接近纯黑，看起来像一条黑棍。把叠层改成金属色：用母版刀头边缘的灰色和锈色取样，最上面一层保持原图亮度，往下每层只压暗约 15%，最底一层再加 1 px 深色描边。青色灯带保留可见。

重新生成 `composed/`、`composed-sheet.png`、`combo_fixed.gif`、`combo_fixed_slow.gif`，并打开确认 b2–b5 的武器读得出是金属板。其他帧的像素不得变化，写一个断言。中文汇报，做完就停。
