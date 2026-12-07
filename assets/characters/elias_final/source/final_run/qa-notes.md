# final run — v6 look, 48 drawings (2026-10-08; built as v13)

Lead's direction: the look stays exactly v6; v6's judder is fixed by recursive in-betweens (16 -> 32 -> 48). 48 = one
drawing per 60 Hz tick of the 48-tick run cycle, the most the game can show at this run speed. Lead chose 48 over 32.

- `derived/run48/frame-<n>.png`: frame 3i is v6 drawing i (`v6_run/derived/run16/frame-<i>.png`, byte-identical copy);
  frames 3i+1 and 3i+2 are the in-betweens at 1/3 and 2/3. Built by `inbetween_final.py` (reproduces these files
  bit-identically with RIFE 20221029 / rife-v4.6).
- In-betweens: sprite-gen RIFE (optical flow, no redraw) on the torso-aligned high-res drawings, shifted back.
  v6's judder came from uneven pose spacing: leg overlap 0.24-0.29 at 1->2, 3->4, 4->5, 9->10 against 0.6-0.7 elsewhere.
- RIFE cannot follow 1->2 and 9->10 (the legs trade places: black smears). There the middle frame and the 2/3 frame are
  drawn by codex (`gen_mid_final.py`, sprite-gen tween prompt with the two v6 drawings as references) and scaled to the
  neighbours on the key-A head template (`fixscale_final.py`): mid 1 x1.097, mid 9 x1.042, third 1 x1.130, third 9 x1.021.
  Rejected takes: mid 9 first take (a wide contact stride, not on the 9->10 path) and third 1 first take (crouched);
  redrawn with the leg / upright notes kept in `gen_mid_final.py`. 6 codex generations in all.
- Pixelation: v6's own (BOX area + the v6 29-colour palette, built from the v6 rows only + 1 px outline, no despeckle).
  `ELIAS_SET=final build_all.py --pixel` keeps all 131 v6 drawings and their anchors bit-identical to the v6 build (`out/`, checked 2026-10-08).
- Placement: v6's run16 rule scaled to 48 (torso anchor minus the idle torso-heel offset, ballistic lift over the two
  flights (12,24) and (36,48)). Timeline `actions_final.py`: 48 x 1 tick, dust at 0 and 24. Export `../../godot/`.
