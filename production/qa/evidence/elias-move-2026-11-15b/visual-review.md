# Visual inspection of actual-window evidence (2026-11-15)

Ran `capture_move.gd -- --movement-only` in a non-headless Godot 4.7.2 OpenGL window and saved viewport renders at 1280×720 using NVIDIA GeForce RTX 4070 Laptop GPU. Capture exit 0, `CAPTURE_MOVE 1120 rendered frames; failures=[]`. All original PNGs are under `.scratch/elias-move4-capture/frames/` with consecutive physics serials in each scene. Neither a browser nor computer-use operated the window.

## Images opened

- Standing jump, running jump, double jump, slide dodge, startup through braking, each in both directions. Also included left and right deflect `deflect` to distinguish the updated deflect inbetweens from slide. Deflect uses the actual player's `EchoPlayer.recoil_from_block()` entry point and does not document enemy collision.
- The primary agent opened all 29 standard left-facing sheets and 6 fall-offset sheets. The evidence agent opened all 29 standard right-facing sheets and 6 fall-offset sheets, 70 total. Also opened `gif-overview.webp` (actual decoded frames per GIF) and full-window `jump-pivot.png`. The evidence agent also opened original `run-jump-right/036.png`.
- Each direction covers all 48 run poses, rsA/rsB, stA/stB, jr1/jr2, jl2 and dm1b/dm2b. For each of three jump scenes, extra `jump_fall` sheets show the seven baked offsets on ticks 0–6 because the strip cells share drawing name `move_ja1` and standard sheets deduplicate them.

## Observations

The entire character and weapon were visible in both directions, with no disappearance, canvas clipping or detachment of the weapon on the back. Startup, 48-frame run, braking and return to idle are visible. The back weapon remains attached during stA/stB. Single jump shows jr1→L2→jr2→L3, ja1 fall and three-frame landing. Double jump shows the R1–R8 roll, D5, ja1 fall and the sampled cloud. Actual runtime images cover all seven ja1 offsets, with both mirrors intact.

Deflect shows the vertical weapon raise on dm1b and forward guard on dm2b. Actual total retreat is about 11 px on both sides. Full values: `capture-verification.json`. Separate slide evidence is labeled `dodge-*` and retains its original implementation.

## GIF verification and limits

`make_move_evidence.py --movement-only` produced 24 GIFs. Normal speed takes one frame every 2 ticks, alternating 30/40 ms. Fourfold slow motion uses the same samples at 120/160 ms. All GIFs were decoded and checked frame by frame for count, duration and shared-palette source RGB equality without merging identical frames. Details: `capture-verification.json`. GIF palettes use no dithering. Sheets retain source screenshot RGB and character source pixels are unchanged.

Sampling every 2 ticks skips some one-tick poses. For instance, stB in `run-stop` appears on original frame 85. Full 60 Hz sources and sheets retain it. The 30/40 ms average of 35 ms makes normal speed slightly slower than the ideal 33.33 ms for two frames, following the requested GIF timing quantization.

Some long labels are clipped at column edges on narrow sheets. Full scenario, drawing and tick data is in `samples.csv`. Inspection compared static frames from the actual running viewport and GIF decoding. It did not include wall-clock desktop playback or hands-on movement assessment, so feel is unconfirmed.

Logs retain system root-certificate reads, GL shader-cache save diagnostics and RID/ObjectDB/resource-release messages on exit. They did not prevent capture or frame-by-frame verification.
