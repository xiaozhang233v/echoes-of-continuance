## Jump legs and j5

- New j5 takes connected pose 1 from `v4/raw/fall_fix_body_c1.png` (previously pose 2). Both knees are tucked, without a straight trailing leg.
- Reused the entire `compose_move.py` pipeline: connected-component crops, proportional head calibration, `area_sharp` pixel sampling and `tone_correct.correct`. Tone, hair, scarf and dark clothing cap algorithms are unchanged.
- New j5 character scale factor 1.12330732, head size error +0.610%, canvas 200×175, pivot (100,158), sole on row 157.
- The back-mounted weapon retains pixels from `back_tool_pixel.png`, top left [90, 72], angle 0, scale 1, behind the body. 85/149 pixels visible, 64 overlapping, 54 overlapping in the lower half. All original attachment assertions passed.
- New data is in this preview's `fix3/back_track.json`. Old `back_track.json` still describes unchanged `pixel/` to keep previous preview metadata consistent.
- Recalculation using the original hip reference formula changes j5 pose_origin upward offset from 9.072857 → 20.547013 px. Old j2 hip coordinates remain the numeric baseline. j2 itself never plays. Over the last 24px before landing the original algorithm tapers the offset to 0.
- Single jump: j1×3 → j3×2 → j3×6 looped twice → j4×9 → j5×6 looped 3 times → j6×5. Double jump interrupts first-stage j4 at air tick 20, then d1×6 → d3×6 → j4×6 → j5×6 looped 3 times → j6×5. Both ends have idle×12.
- All clip ticks and loop flags are in `jump-check.json/clip_timings`. Removed all j2/d2 playback references. Individual hashes for the other 15 old pixel files are unchanged.
- Retained the existing 41-tick/114px analytical single-jump parabola, 56-tick total double-jump flight and constant gravity. GIFs show offline trajectories only. Game physics is unchanged. Both normal-speed and 4× GIFs were decoded and checked pixel by pixel, with exactly 4× cumulative duration.
- Reviewed new j5 and all used poses/transition sheets. The tucked fall matches the requested pose, with a single connected visible section of the back weapon. Existing j3, j4, d1 and d3 retain their inherent knee opening/closing. The body was not redrawn.
