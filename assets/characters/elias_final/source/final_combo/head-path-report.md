# Three-hit combo head path correction

- Direction reversals fell from **11** to **5**, ignoring zero differences and the loop boundary.
- Maximum adjacent change: **14.765 → 9.927 art px**.
- 21 frames, 86 ticks. The visible contact poses a4 / b4 / c4 mark hits at cumulative ticks 9 / 31 / 63.
- Recompose each frame from its original body with the existing scale and horizontal offset. Move the upper body, hand and weapon vertically by the same whole number of high-resolution pixels. Boot pixels are identical.
- Adjust target_center_y_art_px manually in head_path.json. Canvas y increases downward, the ground is y=158 and height=158-y. Only leg segments stretch or compress vertically.
- Limit dy to ±5 art px, then quantize to whole high-resolution pixels, rounding inward at the limit.
- Clipped frames: none.
- The hand obscures the a2 head. Its center was measured with the same template at lower confidence, without substituting interpolation from adjacent frames.

| Frame | Start tick | Center y before | Center y after | Target dy | Applied dy | Previous-frame delta before | Previous-frame delta after | Vertical leg scale | Clipped |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---|
| a1 | 0 | 53.637 | 58.475 | +4.763 | +4.838 | — | — | 0.865 | No |
| a2 | 4 | 53.721 | 58.559 | +4.779 | +4.838 | +0.083 | +0.083 | 0.839 | No |
| a3 | 6 | 60.644 | 61.478 | +0.856 | +0.834 | +6.924 | +2.920 | 0.973 | No |
| a4 | 9 | 67.317 | 63.981 | -3.317 | -3.337 | +6.673 | +2.503 | 1.143 | No |
| a5 | 13 | 60.060 | 64.398 | +4.340 | +4.338 | -7.257 | +0.417 | 0.863 | No |
| a6 | 16 | 62.312 | 64.815 | +2.488 | +2.503 | +2.252 | +0.417 | 0.919 | No |
| h1a | 19 | 70.237 | 65.399 | -4.837 | -4.838 | +7.925 | +0.584 | 1.187 | No |
| b2 | 26 | 61.895 | 63.731 | +1.905 | +1.835 | -8.342 | -1.668 | 0.904 | No |
| b3 | 29 | 62.479 | 63.981 | +1.521 | +1.502 | +0.584 | +0.250 | 0.949 | No |
| b4 | 31 | 67.317 | 64.481 | -2.917 | -2.836 | +4.838 | +0.501 | 1.110 | No |
| b5 | 33 | 61.645 | 64.648 | +2.955 | +3.003 | -5.672 | +0.167 | 0.903 | No |
| b6 | 35 | 60.144 | 64.815 | +4.656 | +4.671 | -1.502 | +0.167 | 0.856 | No |
| h2a | 38 | 61.395 | 64.064 | +2.605 | +2.669 | +1.251 | -0.751 | 0.914 | No |
| t2 | 45 | 61.729 | 62.563 | +0.771 | +0.834 | +0.334 | -1.502 | 0.971 | No |
| t3 | 48 | 60.144 | 60.144 | +0.056 | +0.000 | -1.585 | -2.419 | 1.000 | No |
| t4 | 51 | 61.645 | 58.142 | -3.445 | -3.504 | +1.502 | -2.002 | 1.233 | No |
| c2 | 57 | 59.393 | 61.061 | +1.607 | +1.668 | -2.252 | +2.920 | 0.933 | No |
| c3 | 61 | 63.313 | 67.985 | +4.687 | +4.671 | +3.921 | +6.924 | 0.835 | No |
| c4 | 63 | 77.077 | 77.077 | +0.000 | +0.000 | +13.764 | +9.092 | 1.000 | No |
| c5 | 69 | 73.657 | 73.657 | +0.000 | +0.000 | -3.420 | -3.420 | 1.000 | No |
| c6 | 77 | 58.892 | 63.731 | +4.808 | +4.838 | -14.765 | -9.927 | 0.855 | No |

Validation: excluding the replaced c2, original baselines and final RGBA pixels match for 20 frames. Boot RGBA pixels stayed fixed throughout head correction in every frame, upper bodies kept their shape and weapon matrices stayed unchanged. The 18 non-perspective frames passed the 46 px weapon length assertion, while 3 perspective frames retained their projection. For both GIFs, readback confirmed pixels in the other 20 frames, total frame count and 86-tick duration.

See visual_review for the visual findings, entered after inspecting head-path-leg-check.png and composed-sheet.png.

???????????????????????????????????????? t4 ???????????? 1.233????????????c4/c5 ?? dy=0??????????????????????c5 ?????????????????
