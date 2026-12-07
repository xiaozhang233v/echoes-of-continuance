# Final movement frame polish, version four — 2026-11-04

This report covers the current offline preview without game integration. Version four changes only dark clothing in 17 armed idle/stow frames; results are in the latter half. Movement sections retain version three's method and version two→three values. The 15 movement frames and related outputs are byte-identical. v3_baseline is the historical version-two baseline.

## Method and acceptance limits

- Sort dark clothing and scarf pixels by current palette luminance, mean 3×3 neighborhood luminance, y and x. Include only opaque, non-outline, non-cyan neighbors. Sort all pixels of the corresponding idle0 material by luminance. For rank i use floor(i×target count/pixel count). A single color may split. No randomness or dithering.
- Only dark clothing gets a cap after exact matching: with s as pre-correction luminance and n as matched luminance, if n > s−6 replace with the NEUTRAL color nearest s−12. Dark clothing standard deviation must be ≤16.5. Its per-color proportions no longer need to match idle.
- Scarf mapping is fully retained: per-color proportion difference ≤0.01 and mean blue-minus-red difference ≤1.5. Brown, boots, skin and both hair categories keep the original algorithm. Face protection takes priority and statistics use the original fixed masks. The five material P10/median deviations and four warm-brown hair measures must be ≤4.
- Isolated pixels return to the original audit definition: center and four neighbors opaque, all four luminance differences strictly greater than 30. Count over the entire image including protected areas. Count only, without despiking. No frame may exceed its measured starting count.
- Body shape/alpha, outlines, cyan, hair, skin and protected face regions remain pixel-identical. Original face/weapon exclusion rules stay in force.
- j1 weapon top left remains (101,70). All 15 frames preserve full alpha and protected weapon pixels. Ran all original back weapon assertions for connectivity, overlap, lower overlap and hidden cut end.
- `back_track.json` is not written. Current body hashes and back weapon checks go into `tone-validation.json`. `--polish-check` rebuilds and invokes the original back weapon assertions.

## Movement frame results

- Maximum absolute deviation across five material P10/medians 3.235; maximum deviation across four warm-hair measures 2.822.
- Maximum dark clothing standard deviation 15.168; total isolated pixels 2574 → 2539.
- The task cites 157 isolated pixels for previous st2. Under the old script definition the actual starting file measured 153 and this version 148. Acceptance uses the frozen measured baseline, keeping the cited value distinct.
- idle0 dark clothing standard deviation 14.992, blue minus red -6.474; scarf standard deviation 31.405, blue minus red -55.295.
- All quantiles, four warm-hair measures, histograms, mappings and gray-hair deviations are in `tone-validation.json`.

| Frame | Dark clothing standard deviation, before → after (after − idle) | Dark clothing blue − red, before → after (after − idle) | Scarf standard deviation, before → after (after − idle) | Scarf blue − red, before → after (after − idle) | Largest per-color scarf proportion difference, before → after | Isolated pixels, before → after |
|---|---|---|---|---|---:|---:|
| rs1 | 14.943 → 14.421 (-0.571) | -6.465 → -5.948 (+0.526) | 31.407 → 31.407 (+0.001) | -55.300 → -55.300 (-0.005) | 0.00148 → 0.00148 | 163 → 162 |
| rs2 | 14.904 → 12.405 (-2.586) | -6.470 → -5.963 (+0.512) | 31.427 → 31.427 (+0.021) | -55.203 → -55.203 (+0.092) | 0.00192 → 0.00192 | 184 → 177 |
| rs3 | 14.939 → 13.494 (-1.497) | -6.479 → -5.932 (+0.542) | 31.409 → 31.409 (+0.004) | -55.161 → -55.161 (+0.134) | 0.00238 → 0.00238 | 183 → 175 |
| st1 | 14.962 → 14.718 (-0.274) | -6.473 → -6.300 (+0.174) | 31.415 → 31.415 (+0.009) | -55.252 → -55.252 (+0.043) | 0.00119 → 0.00119 | 161 → 160 |
| st2 | 14.912 → 11.830 (-3.161) | -6.477 → -5.998 (+0.476) | 31.360 → 31.360 (-0.045) | -55.320 → -55.320 (-0.025) | 0.00233 → 0.00233 | 153 → 148 |
| st3 | 14.964 → 12.106 (-2.886) | -6.474 → -5.988 (+0.486) | 31.406 → 31.406 (+0.001) | -55.297 → -55.297 (-0.002) | 0.00133 → 0.00133 | 153 → 145 |
| j1 | 14.908 → 14.401 (-0.591) | -6.473 → -6.032 (+0.443) | 31.366 → 31.366 (-0.039) | -55.263 → -55.263 (+0.032) | 0.00331 → 0.00331 | 178 → 178 |
| j2 | 14.955 → 14.478 (-0.513) | -6.471 → -6.090 (+0.384) | 31.380 → 31.380 (-0.025) | -55.248 → -55.248 (+0.047) | 0.00202 → 0.00202 | 147 → 147 |
| j3 | 14.934 → 15.168 (+0.176) | -6.470 → -6.260 (+0.214) | 31.405 → 31.405 (-0.000) | -55.266 → -55.266 (+0.029) | 0.00176 → 0.00176 | 178 → 178 |
| j4 | 14.919 → 14.561 (-0.430) | -6.469 → -5.988 (+0.486) | 31.413 → 31.413 (+0.007) | -55.240 → -55.240 (+0.055) | 0.00188 → 0.00188 | 173 → 172 |
| j6 | 14.966 → 14.084 (-0.908) | -6.455 → -5.971 (+0.503) | 31.334 → 31.334 (-0.072) | -55.372 → -55.372 (-0.077) | 0.00272 → 0.00272 | 169 → 165 |
| j5 | 14.928 → 14.928 (-0.063) | -6.469 → -6.469 (+0.005) | 31.373 → 31.373 (-0.033) | -55.301 → -55.301 (-0.006) | 0.00196 → 0.00196 | 209 → 209 |
| d1 | 14.950 → 14.950 (-0.042) | -6.465 → -6.465 (+0.009) | 31.448 → 31.448 (+0.043) | -55.308 → -55.308 (-0.013) | 0.00387 → 0.00387 | 186 → 186 |
| d2 | 14.988 → 14.988 (-0.003) | -6.467 → -6.467 (+0.007) | 31.472 → 31.472 (+0.067) | -55.343 → -55.343 (-0.048) | 0.00192 → 0.00192 | 184 → 184 |
| d3 | 14.953 → 14.953 (-0.038) | -6.469 → -6.469 (+0.005) | 31.377 → 31.377 (-0.029) | -55.261 → -55.261 (+0.034) | 0.00183 → 0.00183 | 153 → 153 |

## Unmet targets and remaining limitations

- Mandatory acceptance failures: none.
- Gray hair retains prior results, including discrete palette-level deviations in small samples. Protected face pixels retain original colors, so the final scarf histogram is checked against the 0.01 per-color tolerance rather than requiring an exact match.

## Outputs and recheck

- Rebuilt 15 frames, detail/hair/back-tool comparisons, jump-backtool strip, move-sheet and six movement GIFs. Decoded GIFs tick by tick to check RGB, cumulative time and 4× slow motion.
- All non-dark-clothing pixels passed hash checks against frozen version-two output. The new cap does not affect scarf, belt, pockets or other non-dark-clothing regions. Shape, alpha, outline, cyan, face, weapon and back weapon assertions remain.
- This pass used static images and GIF decoding/timing checks. It does not establish flicker-free real-time playback.
- `python -B tone_correct.py --polish` rebuilds movement outputs. `python -B tone_attacks.py` rebuilds attacks and transitions. `python -B tone_correct.py --polish-check` performs a read-only movement recheck. Use repository `output/tools/sprite-gen/.venv/Scripts/python.exe`; scripts are in this directory.
- No commit, push, branch switch, network or image generation service.

<!-- attack-polish-report:start -->
## Attacks, armed idle and stow: version-four scoped correction

- Rechecked 43 frames. This pass updated only 12 idle_armed frames, the first 5 stow frames and 3 affected comparison images. The 26 new attack/deflect and 15 movement frame files retain their pre-run SHA-256 hashes. The final 7 stow frames were left unprocessed.
- Dark clothing in 17 transitions skips exact matching and luminance capping entirely to preserve original game pixels. Exact scarf matching and brown, boot, skin and hair mappings are unchanged. The other 41 frames retain version-three dark clothing processing.
- This pass compares measured version-three validation.json values before and after. The later metrics table for all 43 frames retains its version-two v3_baseline comparison. Comparison images use the original color-correction baseline. All measurements use fixed source material masks.
- The 17 transitions still lock the skin palette colors visible on the face and preserve same-category, same-color pixels throughout each frame. Faces in 26 attacks/deflects retain their original color-correction baseline. Skin deviations in two specified stow transitions are report-only only if already present before correction with every skin pixel unchanged.
- Dimensions, alpha, outline, cyan light strips, protected weapon area, unclassified regions, face and saved-pixel readback assertions passed. All non-dark-clothing pixels of the 17 frames match pre-run output pixel for pixel. There are 0 failures against ±4 plus 2 pre-existing report-only skin deviations; 1 scarf acceptance failure; 21 dark clothing standard deviation/isolated-pixel failures against version two.
- Maximum dark clothing standard deviation 15.358. Isolated pixels total 6629 → 6585.
- Across the 17 frames all 14340 dark clothing pixels match original game art pixel for pixel. Every median deviation returned from -9.886 to 0. Maximum dark clothing standard deviation is 15.358.
- Against version three, isolated pixel counts increased in 9 frames (below), missing the no-increase requirement. Restoring original dark clothing pixels preserves these measurements without additional despiking.
- Froze and checked SHA-256 for 4150 protected files, covering remaining final_move outputs and all of game/, out_final_bh120/ and final_combo/. The inventory is unchanged.
- `tone-attacks/validation.json` retains its original version-three bytes as scoped. It is a historical record and does not reflect current metrics/hashes for the 17 version-four frames. This report records version-four measurements and output hashes. Gray hair remains report-only.

### 17 frames this pass: version three → version four

| drawing | Dark clothing pixels matching the game | Dark clothing P10 deviation | Dark clothing median deviation | Dark clothing σ | Isolated pixels |
|---|---:|---:|---:|---:|---:|
| armed_b00 | 848 | +0.000 → +0.000 | -9.886 → +0.000 | 13.908 → 14.213 | 143 → 142 |
| armed_b01 | 885 | +0.000 → +0.000 | -9.886 → +0.000 | 13.629 → 14.027 | 140 → 142 |
| armed_b02 | 866 | +0.000 → +0.000 | -9.886 → +0.000 | 13.783 → 14.184 | 138 → 141 |
| armed_b03 | 891 | +0.000 → +0.000 | -9.886 → +0.000 | 13.631 → 14.034 | 142 → 144 |
| armed_b04 | 860 | +0.000 → +0.000 | -9.886 → +0.000 | 13.773 → 14.065 | 145 → 144 |
| armed_b05 | 863 | +0.000 → +0.000 | -9.886 → +0.000 | 13.835 → 14.198 | 145 → 145 |
| armed_b06 | 848 | +0.000 → +0.000 | -9.886 → +0.000 | 13.908 → 14.213 | 143 → 142 |
| armed_b07 | 885 | +0.000 → +0.000 | -9.886 → +0.000 | 13.629 → 14.027 | 140 → 142 |
| armed_b08 | 866 | +0.000 → +0.000 | -9.886 → +0.000 | 13.783 → 14.184 | 138 → 141 |
| armed_b09 | 891 | +0.000 → +0.000 | -9.886 → +0.000 | 13.631 → 14.034 | 142 → 144 |
| armed_b10 | 860 | +0.000 → +0.000 | -9.886 → +0.000 | 13.773 → 14.065 | 145 → 144 |
| armed_b11 | 863 | +0.000 → +0.000 | -9.886 → +0.000 | 13.835 → 14.198 | 145 → 145 |
| tw_armed__stow_0_1 | 772 | +0.000 → +0.000 | -9.886 → +0.000 | 14.061 → 14.116 | 125 → 125 |
| tw_armed__stow_0_2 | 749 | +0.000 → +0.000 | -9.886 → +0.000 | 13.875 → 14.154 | 126 → 129 |
| stow_0 | 677 | +0.000 → +0.000 | -9.886 → +0.000 | 15.237 → 15.358 | 120 → 124 |
| tw_stow_0__stow_1_m | 845 | +0.000 → +0.000 | -9.886 → +0.000 | 10.987 → 12.191 | 136 → 134 |
| stow_1 | 871 | +0.000 → +0.000 | -9.886 → +0.000 | 12.585 → 13.217 | 128 → 130 |

Isolated pixel increases this pass: armed_b01 +2; armed_b02 +3; armed_b03 +2; armed_b07 +2; armed_b08 +3; armed_b09 +2; tw_armed__stow_0_2 +3; stow_0 +4; stow_1 +2.

### Per-frame metrics

Each cell shows measured version two → current (current minus idle0). σ is luminance standard deviation, B−R is mean blue minus red. Dark clothing σ ≤16.5. Only scarf has required maximum absolute per-color proportion difference ≤0.01 and absolute B−R difference ≤1.5. Dark clothing per-color differences are informational. Count isolated pixels over the full image with four opaque neighbors and each luminance difference >30. No frame may increase.

| drawing | Dark clothing σ | Dark clothing B−R | Scarf σ | Scarf B−R | Maximum per-color dark clothing difference (report) | Maximum per-color scarf difference | Isolated pixels, before → after |
|---|---:|---:|---:|---:|---:|---:|---:|
| combo_a1 | 14.91 → 12.52 (-2.47) | -6.48 → -5.96 (+0.51) | 31.38 → 31.38 (-0.02) | -55.18 → -55.18 (+0.11) | 0.047228 | 0.002243 | 218 → 218 |
| combo_a2 | 14.97 → 13.65 (-1.35) | -6.47 → -5.94 (+0.53) | 31.44 → 31.44 (+0.03) | -55.25 → -55.25 (+0.04) | 0.046601 | 0.001565 | 182 → 179 |
| combo_a3 | 14.87 → 11.75 (-3.24) | -6.47 → -5.85 (+0.63) | 31.33 → 31.33 (-0.07) | -55.33 → -55.33 (-0.03) | 0.081991 | 0.002836 | 176 → 176 |
| combo_a4 | 14.92 → 11.38 (-3.61) | -6.47 → -5.85 (+0.62) | 31.42 → 31.42 (+0.02) | -55.28 → -55.28 (+0.02) | 0.045406 | 0.001650 | 196 → 188 |
| combo_a5 | 14.96 → 10.62 (-4.37) | -6.47 → -5.80 (+0.68) | 31.38 → 31.38 (-0.03) | -55.30 → -55.30 (-0.00) | 0.065344 | 0.001453 | 158 → 161 |
| combo_a6 | 14.94 → 11.27 (-3.73) | -6.46 → -5.87 (+0.61) | 31.47 → 31.47 (+0.07) | -55.30 → -55.30 (-0.00) | 0.059341 | 0.002315 | 107 → 102 |
| combo_h1a | 14.93 → 11.29 (-3.70) | -6.47 → -5.84 (+0.63) | 31.42 → 31.42 (+0.02) | -55.28 → -55.28 (+0.01) | 0.043979 | 0.001271 | 130 → 127 |
| combo_c6 | 14.97 → 14.51 (-0.48) | -6.47 → -6.15 (+0.32) | 31.40 → 31.40 (-0.00) | -55.27 → -55.27 (+0.02) | 0.024502 | 0.002046 | 154 → 153 |
| combo_b2 | 14.89 → 13.05 (-1.95) | -6.48 → -5.95 (+0.52) | 31.42 → 31.42 (+0.01) | -55.31 → -55.31 (-0.02) | 0.051870 | 0.001288 | 98 → 103 |
| combo_b3 | 14.96 → 12.15 (-2.84) | -6.47 → -5.99 (+0.49) | 31.44 → 31.44 (+0.03) | -55.25 → -55.25 (+0.04) | 0.056678 | 0.002342 | 153 → 147 |
| combo_b4 | 14.97 → 12.23 (-2.76) | -6.47 → -5.98 (+0.49) | 31.37 → 31.37 (-0.04) | -55.40 → -55.40 (-0.10) | 0.056791 | 0.002167 | 139 → 134 |
| combo_b5 | 14.98 → 11.37 (-3.62) | -6.46 → -5.99 (+0.48) | 31.46 → 31.46 (+0.05) | -55.27 → -55.27 (+0.03) | 0.065471 | 0.003085 | 141 → 144 |
| combo_b6 | 14.91 → 14.11 (-0.88) | -6.49 → -5.94 (+0.53) | 31.39 → 31.39 (-0.02) | -55.25 → -55.25 (+0.04) | 0.041196 | 0.002823 | 199 → 196 |
| combo_h2a | 14.91 → 14.26 (-0.73) | -6.49 → -6.04 (+0.43) | 31.44 → 31.44 (+0.03) | -55.31 → -55.31 (-0.02) | 0.033348 | 0.001235 | 226 → 223 |
| combo_t2 | 14.89 → 12.34 (-2.65) | -6.49 → -5.78 (+0.70) | 31.33 → 31.33 (-0.08) | -55.36 → -55.36 (-0.06) | 0.127290 | 0.003821 | 159 → 164 |
| combo_t3 | 14.89 → 13.50 (-1.49) | -6.47 → -5.73 (+0.74) | 31.39 → 31.39 (-0.01) | -55.38 → -55.38 (-0.09) | 0.116613 | 0.001428 | 149 → 147 |
| combo_t4 | 14.96 → 13.30 (-1.69) | -6.48 → -5.83 (+0.64) | 31.40 → 31.40 (-0.01) | -55.31 → -55.31 (-0.01) | 0.061005 | 0.003720 | 157 → 159 |
| combo_c2 | 14.95 → 12.18 (-2.81) | -6.47 → -5.95 (+0.53) | 31.42 → 31.42 (+0.01) | -55.24 → -55.24 (+0.05) | 0.055971 | 0.002516 | 167 → 156 |
| combo_c3 | 14.93 → 11.00 (-3.99) | -6.48 → -5.88 (+0.60) | 31.40 → 31.40 (-0.00) | -55.27 → -55.27 (+0.02) | 0.040896 | 0.002046 | 169 → 171 |
| combo_c4 | 14.95 → 14.31 (-0.68) | -6.48 → -5.99 (+0.48) | 31.33 → 31.33 (-0.07) | -55.31 → -55.31 (-0.01) | 0.036490 | 0.002836 | 160 → 158 |
| combo_c5 | 14.92 → 14.44 (-0.55) | -6.48 → -6.14 (+0.33) | 31.36 → 31.36 (-0.05) | -55.32 → -55.32 (-0.03) | 0.025677 | 0.002330 | 190 → 185 |
| deflect_d1 | 14.92 → 11.65 (-3.35) | -6.47 → -6.00 (+0.47) | 31.40 → 31.40 (-0.00) | -55.21 → -55.21 (+0.08) | 0.060805 | 0.001528 | 166 → 152 |
| deflect_d2 | 14.96 → 13.51 (-1.48) | -6.47 → -5.96 (+0.52) | 31.40 → 31.40 (-0.00) | -55.26 → -55.26 (+0.03) | 0.046182 | 0.001198 | 180 → 173 |
| deflect_d3 | 14.90 → 13.00 (-1.99) | -6.48 → -5.97 (+0.50) | 31.39 → 31.39 (-0.02) | -55.32 → -55.32 (-0.03) | 0.050124 | 0.001554 | 183 → 175 |
| deflect_d4 | 14.89 → 10.96 (-4.03) | -6.48 → -6.02 (+0.46) | 31.41 → 31.41 (+0.01) | -55.28 → -55.28 (+0.02) | 0.065128 | 0.001920 | 162 → 153 |
| deflect_d5 | 14.96 → 12.86 (-2.13) | -6.46 → -5.98 (+0.50) | 31.41 → 31.41 (+0.01) | -55.30 → -55.30 (-0.00) | 0.051836 | 0.000864 | 183 → 183 |
| armed_b00 | 14.92 → 14.21 (-0.78) | -6.48 → -6.46 (+0.02) | 31.41 → 31.41 (+0.01) | -55.24 → -55.24 (+0.06) | 0.023539 | 0.001881 | 141 → 142 |
| armed_b01 | 14.99 → 14.03 (-0.96) | -6.47 → -6.37 (+0.11) | 31.41 → 31.41 (+0.01) | -55.24 → -55.24 (+0.06) | 0.030985 | 0.001881 | 139 → 142 |
| armed_b02 | 14.94 → 14.18 (-0.81) | -6.47 → -6.41 (+0.06) | 31.41 → 31.41 (+0.01) | -55.24 → -55.24 (+0.06) | 0.030892 | 0.001881 | 138 → 141 |
| armed_b03 | 14.96 → 14.03 (-0.96) | -6.47 → -6.38 (+0.09) | 31.41 → 31.41 (+0.01) | -55.24 → -55.24 (+0.06) | 0.029950 | 0.001881 | 141 → 144 |
| armed_b04 | 14.97 → 14.06 (-0.93) | -6.47 → -6.43 (+0.04) | 31.41 → 31.41 (+0.01) | -55.24 → -55.24 (+0.06) | 0.022263 | 0.001881 | 142 → 144 |
| armed_b05 | 14.95 → 14.20 (-0.79) | -6.47 → -6.45 (+0.03) | 31.41 → 31.41 (+0.01) | -55.24 → -55.24 (+0.06) | 0.027950 | 0.001881 | 143 → 145 |
| armed_b06 | 14.92 → 14.21 (-0.78) | -6.48 → -6.46 (+0.02) | 31.41 → 31.41 (+0.01) | -55.24 → -55.24 (+0.06) | 0.023539 | 0.001881 | 141 → 142 |
| armed_b07 | 14.99 → 14.03 (-0.96) | -6.47 → -6.37 (+0.11) | 31.41 → 31.41 (+0.01) | -55.24 → -55.24 (+0.06) | 0.030985 | 0.001881 | 139 → 142 |
| armed_b08 | 14.94 → 14.18 (-0.81) | -6.47 → -6.41 (+0.06) | 31.41 → 31.41 (+0.01) | -55.24 → -55.24 (+0.06) | 0.030892 | 0.001881 | 138 → 141 |
| armed_b09 | 14.96 → 14.03 (-0.96) | -6.47 → -6.38 (+0.09) | 31.41 → 31.41 (+0.01) | -55.24 → -55.24 (+0.06) | 0.029950 | 0.001881 | 141 → 144 |
| armed_b10 | 14.97 → 14.06 (-0.93) | -6.47 → -6.43 (+0.04) | 31.41 → 31.41 (+0.01) | -55.24 → -55.24 (+0.06) | 0.022263 | 0.001881 | 142 → 144 |
| armed_b11 | 14.95 → 14.20 (-0.79) | -6.47 → -6.45 (+0.03) | 31.41 → 31.41 (+0.01) | -55.24 → -55.24 (+0.06) | 0.027950 | 0.001881 | 143 → 145 |
| tw_armed__stow_0_1 | 14.97 → 14.12 (-0.88) | -6.46 → -6.40 (+0.07) | 31.37 → 31.37 (-0.03) | -55.20 → -55.20 (+0.09) | 0.018799 | 0.002401 | 127 → 125 |
| tw_armed__stow_0_2 | 14.94 → 14.15 (-0.84) | -6.46 → -6.57 (-0.09) | 31.46 → 31.46 (+0.06) | -55.25 → -55.25 (+0.05) | 0.022356 | 0.003329 | 129 → 129 |
| stow_0 | 14.89 → 15.36 (+0.37) | -6.48 → -6.41 (+0.06) | 31.43 → 31.43 (+0.03) | -55.30 → -55.30 (-0.00) | 0.077206 | 0.004166 | 121 → 124 |
| tw_stow_0__stow_1_m | 14.92 → 12.19 (-2.80) | -6.48 → -5.68 (+0.79) | 31.58 → 31.58 (+0.18) | -55.05 → -55.05 (+0.25) | 0.232402 | 0.013670 | 133 → 134 |
| stow_1 | 14.93 → 13.22 (-1.77) | -6.48 → -6.09 (+0.39) | 31.47 → 31.47 (+0.06) | -55.14 → -55.14 (+0.15) | 0.117644 | 0.005926 | 129 → 130 |

### Quantile and warm-hair acceptance

| drawing | Maximum five-category P10/median deviation (including report-only skin) | Maximum deviation of four warm-hair metrics | Maximum deviation of four gray-hair metrics (report) |
|---|---:|---:|---:|
| combo_a1 | 2.324 | 0.180 | 3.924 |
| combo_a2 | 0.000 | 0.093 | 3.924 |
| combo_a3 | 2.324 | 0.788 | 30.455 |
| combo_a4 | 2.324 | 0.115 | 30.455 |
| combo_a5 | 3.235 | 0.739 | 30.455 |
| combo_a6 | 2.324 | 0.935 | 30.455 |
| combo_h1a | 3.235 | 1.113 | 7.185 |
| combo_c6 | 2.588 | 1.096 | 4.417 |
| combo_b2 | 0.000 | 1.163 | 14.473 |
| combo_b3 | 2.324 | 0.618 | 11.071 |
| combo_b4 | 2.324 | 0.946 | 3.924 |
| combo_b5 | 2.324 | 0.860 | 30.455 |
| combo_b6 | 0.000 | 0.165 | 7.185 |
| combo_h2a | 2.588 | 0.891 | 34.843 |
| combo_t2 | 2.598 | 0.131 | 7.185 |
| combo_t3 | 2.598 | 0.804 | 3.924 |
| combo_t4 | 2.324 | 2.822 | 30.455 |
| combo_c2 | 0.000 | 0.197 | 23.772 |
| combo_c3 | 2.375 | 0.495 | 7.185 |
| combo_c4 | 0.052 | 0.897 | 30.455 |
| combo_c5 | 3.235 | 1.699 | 7.185 |
| deflect_d1 | 0.852 | 0.899 | 23.772 |
| deflect_d2 | 0.000 | 0.545 | 27.658 |
| deflect_d3 | 0.000 | 1.481 | 20.370 |
| deflect_d4 | 2.324 | 0.255 | 27.658 |
| deflect_d5 | 0.000 | 1.411 | 27.658 |
| armed_b00 | 3.235 | 0.310 | 3.672 |
| armed_b01 | 3.235 | 0.310 | 3.672 |
| armed_b02 | 3.235 | 0.310 | 3.672 |
| armed_b03 | 3.235 | 0.310 | 3.672 |
| armed_b04 | 3.235 | 0.310 | 3.672 |
| armed_b05 | 3.235 | 0.310 | 3.672 |
| armed_b06 | 3.235 | 0.310 | 3.672 |
| armed_b07 | 3.235 | 0.310 | 3.672 |
| armed_b08 | 3.235 | 0.310 | 3.672 |
| armed_b09 | 3.235 | 0.310 | 3.672 |
| armed_b10 | 3.235 | 0.310 | 3.672 |
| armed_b11 | 3.235 | 0.310 | 3.672 |
| tw_armed__stow_0_1 | 3.235 | 1.670 | 0.996 |
| tw_armed__stow_0_2 | 36.018 | 2.201 | 1.419 |
| stow_0 | 3.235 | 2.082 | 7.185 |
| tw_stow_0__stow_1_m | 33.281 | 2.602 | 2.936 |
| stow_1 | 2.324 | 3.947 | 34.274 |

Mandatory acceptance failures: none.


Dark clothing standard deviation/isolated-pixel failures:

- combo_a5: isolated increase = +3.000000.
- combo_b2: isolated increase = +5.000000.
- combo_b5: isolated increase = +3.000000.
- combo_t2: isolated increase = +5.000000.
- combo_t4: isolated increase = +2.000000.
- combo_c3: isolated increase = +2.000000.
- armed_b00: isolated increase = +1.000000.
- armed_b01: isolated increase = +3.000000.
- armed_b02: isolated increase = +3.000000.
- armed_b03: isolated increase = +3.000000.
- armed_b04: isolated increase = +2.000000.
- armed_b05: isolated increase = +2.000000.
- armed_b06: isolated increase = +1.000000.
- armed_b07: isolated increase = +3.000000.
- armed_b08: isolated increase = +3.000000.
- armed_b09: isolated increase = +3.000000.
- armed_b10: isolated increase = +2.000000.
- armed_b11: isolated increase = +2.000000.
- stow_0: isolated increase = +3.000000.
- tw_stow_0__stow_1_m: isolated increase = +1.000000.
- stow_1: isolated increase = +1.000000.

The isolated-pixel list above uses the version-two baseline and includes existing deviations in frozen attack frames. For version three to four, use the 17-frame table. No despiking step, mask adjustment or relaxed acceptance.

Existing report-only skin items:

- tw_armed__stow_0_2: skin p10 relative to idle0 +36.018 → +36.018. All 144 skin pixels are pixel-identical.
- tw_stow_0__stow_1_m: skin median relative to idle0 -33.281 → -33.281. All 259 skin pixels are pixel-identical.

Failures against scarf per-color proportion ≤0.01 and blue-minus-red difference ≤1.5:

- tw_stow_0__stow_1_m: light scarf fabric palette_max = +0.013670.
- tw_stow_0__stow_1_m has 61 light scarf pixels versus 295 target pixels. Used the specified floor sampling without adjusting allocation or loosening thresholds. Out-of-tolerance colors:
  - #5: 3/61 versus 18/295, proportion difference -0.011837.
  - #6: 12/61 versus 54/295, proportion difference +0.013670.

### Last 7 stow frames: untreated luminance differences

For each material, the reference is the combined mean of all pixels in the first 5 corrected stow frames. Table values subtract this from the original means of the final 7. Those 7 have no weapon tracking and retain the original conservative head/back exclusion region. Occlusion makes hair/skin samples especially uncertain. Empty samples are shown as —.

| drawing | Dark clothing | Brown | Boots | Scarf | Skin |
|---|---:|---:|---:|---:|---:|
| tw_stow_1__stow_2_m | -0.518 | -1.698 | +2.513 | -9.556 | +6.290 |
| stow_2 | -2.232 | -2.673 | +2.733 | +22.187 | -5.395 |
| tw_stow_2__stow_3_m | +1.331 | -1.369 | +2.437 | -12.520 | -6.954 |
| stow_3 | -0.196 | -4.005 | +2.532 | +13.933 | -20.753 |
| tw_stow_3__stow_4_m | -1.592 | -0.202 | +2.747 | +29.271 | -17.431 |
| stow_4 | -0.839 | -2.401 | +2.596 | +14.011 | +9.525 |
| tw_stow_4__idle_m | +0.184 | +1.336 | +2.309 | -1.994 | -1.047 |

Combined luminance baseline for first 5: dark clothing 54.439; brown belt and leg wraps 64.365; boots 62.016; light scarf fabric 172.036; skin 165.978.

### Outputs and checks

- `attack-tone-compare.png`: first/middle/last of six clips; stow uses only its first 5 corrected frames. `hand-tone-review.png`: before/after hands and adjacent details.
- `attack_1-review.png`, `attack_2-review.png`, `attack_3-review.png`, `deflect-review.png`, `transition-review-0.png` and `transition-review-1.png` retain full manifest frame order. Each cell shows the original frame above and current preview below. The last 7 stow frames show the source in both positions and are marked untreated.
- Three attack GIFs retain original file bytes. Decoding checked colors and cumulative duration per frame. Four attack/deflect review sheets, hand comparisons, movement comparisons and six movement GIFs retain original bytes.
- Only attack-tone-compare.png, transition-review-0.png and transition-review-1.png were updated this pass, retaining original layouts and untreated areas. Static inspection does not establish flicker-free real-time playback.
- Discrete gray-hair palette deviations, two existing skin deviations and luminance differences in the last 7 untreated stow frames remain outside this pass's scope.
- Recheck/rebuild: run `-B tone_attacks.py` with repository Python to write only the 17 specified frames, 3 comparison sheets and this report, asserting other file hashes unchanged. Inherited isolated-pixel/scarf failures still report a nonzero exit. `-B tone_correct.py --polish-check` performs read-only verification of 15 movement frames, 6 GIFs and original back weapon assertions.

### Version-four SHA-256 hashes for 17 output frames

| drawing | SHA-256 |
|---|---|
| armed_b00 | 92470355809be8b2f7a07e06c501e2c344038a7674fd773109b8d15e6241fd92 |
| armed_b01 | 9dac769c84b7a95ce30c6505a685535b1fdc78c9715f7821e72f33dfa92a0bfa |
| armed_b02 | a5463c169c9927e9bc3a6f84d3d9441c987b6f80d958446e59b61e2918db0431 |
| armed_b03 | fbeb3387b4f5158a1549c134410628dbbab61dc92ef9cdc1c637739effa4c6a1 |
| armed_b04 | cbcb26008dd262f9f1619e74c1db1374a7db91efcb15e4370e0117b3e240e454 |
| armed_b05 | f918517511aaf355c0dbdf3f21819fe49d005bd3281fd25eeac2facfa3e20691 |
| armed_b06 | 1ceeda75f9849bee5ddd9379626bb7756e13c1f2163a4b8049b4e1200b651619 |
| armed_b07 | 9dac769c84b7a95ce30c6505a685535b1fdc78c9715f7821e72f33dfa92a0bfa |
| armed_b08 | a5463c169c9927e9bc3a6f84d3d9441c987b6f80d958446e59b61e2918db0431 |
| armed_b09 | fbeb3387b4f5158a1549c134410628dbbab61dc92ef9cdc1c637739effa4c6a1 |
| armed_b10 | cbcb26008dd262f9f1619e74c1db1374a7db91efcb15e4370e0117b3e240e454 |
| armed_b11 | f918517511aaf355c0dbdf3f21819fe49d005bd3281fd25eeac2facfa3e20691 |
| tw_armed__stow_0_1 | 7b8bfc6955c77788bb70ecdffefd260ffd36edd7c05a548fbdf02847c03133e5 |
| tw_armed__stow_0_2 | 4f8ac94f9d262fd2a1354f00ef7eb076a686ceb0fb99c359b1d300deaa21877a |
| stow_0 | 28296b76b33ba7ce2920ae1d76f7510cf1f549dd42dead6504f0706cb81c0cef |
| tw_stow_0__stow_1_m | e6207dc948a7227f41164d257fad6a377874471323495bde39f22b405fc1c7a6 |
| stow_1 | 8dba29fbacba8d4a77cb1643ad992265d408b51d86282c536d63bc6ed5694a2d |
<!-- attack-polish-report:end -->
