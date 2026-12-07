# Visual review record (2026-11-22)

- Reviewed using local `view_image` without computer control or a browser.
- The primary agent reviewed `inspect-head-scarf-run-stop-right-01.webp` through `12.webp`: 72 cells covering 48 run poses, 9 startup ticks, 8 braking ticks, transitions and idle.
- An independent agent reviewed the corresponding 12 left-facing sheets: 71 cells with the same coverage. Both reviewed decoded samples of the four GIFs in `gif-overview.webp`.
- The independent agent reviewed `.scratch/run-head-preview-review/seam-00.png` through `seam-11.png`, original row crops of regenerated `fix22/seam_check.png`, covering 48 frames. The primary agent also reviewed decoded start/middle/end samples from the three offline preview GIFs.
- All four repaired source PNG points are `[24,22,21,255]`. In the corresponding window poses no isolated background leaks were visible at the chin junction. No clipping or separation of head, hair or scarf was seen.
- The outer chin still has open notches accepted by the lead, including offline frames 28, 31, 43, 46 and 47. Some gaps remain. Independent four-/eight-connected tests confirm there are no newly enclosed transparent points.
- Local check sheets focus on the head and scarf and omit parts of legs and feet in some crops. Overall GIF framing retains the character. Actual window lighting is dark. Source RGBA and high-contrast offline inspections on magenta supplement it.
- All four runtime GIFs were fully decoded. Normal speed has 90 frames alternating 30/40 ms. Slow motion uses the same sequence at 120/160 ms. Frame pixels were checked against sources converted to the same shared palette. GIF quantization does not reproduce original RGBA losslessly. Check sheets use lossless WebP to preserve window RGB.
- No dynamic desktop playback or user evaluation of control feel.
