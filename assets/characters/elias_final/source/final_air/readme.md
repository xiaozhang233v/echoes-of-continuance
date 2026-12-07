# New airborne drawings (2026-10-14)

Four airborne drawings for item 5 of the [motion feel spec](../../../../../design/quick-specs/elias-motion-feel-tweak-2026-10-14.md). All original v6 drawings remain unchanged.

| Drawing | Used in | Origin |
|---|---|---|
| `jump_1b` | `jump_rise` frame 2 | Scarf variant of `jump_1`: the tail dips slightly during ascent |
| `jump_3b` | `jump_fall` frame 2 | Scarf variant of `jump_3`: the tail floats upward during descent |
| `fall_long_0` | `jump_fall_long` frame 1 | New long-fall pose, arms raised for balance, knees bent to land and scarf streaming upward |
| `fall_long_1` | `jump_fall_long` frame 2 | Scarf variant of `fall_long_0`: an S-shaped tail with its tip flicking backward |

## Method

1. **Generation:** sprite-gen `gen --provider codex` with high-resolution references (`../v2_stowed/frames/jump/frame-1.png` and `frame-3.png`, plus key A for long fall), keyed on magenta. Prompts are in `prompts/`, originals in `raw/` (`*.raw.png` is the original before keying), and generation reports in `reports/`. Four generation calls.
2. **Scaling:** codex drew larger than the originals. First scale by character height, then measure with the key A head template. The ratio is "new head / reference head × jump row scale 0.467" (`scales.json`). `fall_long_1` is a redraw of `fall_long_0` and uses the same scale.
3. **Pixelation:** same method and 29-color palette as v6 (`pal_v6.png`, rebuilt using `build_all.py` to reproduce the five original jump drawings pixel for pixel).
4. **Scarf variants replace only the tail:** replace the whole tail inside the reference tail region. New tail pixels may extend only into previously empty space. Finish with a 1-pixel outline. Everything outside the region matches the reference pixel for pixel (all `changed_outside_zone` values in `report.json` are 0).

Outputs are in `px/`. `../export_godot.py` reads them via `../retime_final.py`.

## Rerun

From `source/`:

```bash
python final_air/air.py jump_1b jump_3b fall_long_0 fall_long_1
```

This repeats pixelation and composition only. Regeneration requires codex and uses ChatGPT image-generation quota for each image.
