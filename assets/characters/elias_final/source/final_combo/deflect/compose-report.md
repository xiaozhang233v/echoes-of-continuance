# High-resolution deflect composite preview

- Source: `raw/deflect_body_c2.png`, connected components d1–d5 from left to right. Reuse the same `../tool_master.png`.
- 5 frames, 16 ticks: 2 / 3 / 3 / 4 / 4. No attack or idle frames inserted. The overview starts with idle_armed.
- Weapon length 46 art px, width and height scales both 1.0, all on the front layer. Original fist pixels cover the grip. Clockwise angles: 0 / -120 / -150 / 32 / 24.
- The rear foot stays fixed across all five frames. Head correction changes only upper-body height and vertical leg length. Boot pixels stay fixed.
- Root motion moves back 11 art px in total. Manual hip landmarks on the source poses show about 12.00 px of retreat (about 1–2 px annotation error). The root path and foot-lock compensation are recorded separately to avoid applying displacement twice to the preview.
- The front foot moves back 5.01 art px from d2 to d3.
- Verified uniform master transforms across 5 frames, original fist pixels on top, fixed boots, PNG readback, five decoded GIF frames with correct durations and pixels, and unchanged hashes for the 21 combo frames and related outputs.
- The overview and grip close-ups showed consistent weapon size and grip, with no obvious backward-bending joints.

## Unmet criteria

The d5 head center started at y=56.974, versus idle y=47.438, requiring a rise of 9.536 art px. The |dy|≤5 limit allowed a rise of only 4.838 px (29 high-resolution pixels), leaving it 4.698 px below idle. The correction kept the limit and the original head-to-body proportions.

| Frame | Head center y (art px) | Correction dy |
|---|---:|---:|
| d1 | 60.978 | -2.669 |
| d2 | 56.056 | -1.668 |
| d3 | 58.976 | -0.667 |
| d4 | 64.064 | -3.504 |
| d5 | 52.136 | -4.838 |

The head path reverses only twice for recoil, absorption and recovery, with no extra oscillation.
GIF resolution is 10 ms. Normal durations: [30, 50, 50, 70, 70] ms. At 8× slow motion: [240, 400, 400, 560, 560] ms. Exact ticks are stored in the data.

Reproduce offline from the repository root:

`& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_combo/compose_deflect.py`
