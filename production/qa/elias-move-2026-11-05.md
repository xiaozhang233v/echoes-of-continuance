# Final movement integration record (2026-11-05)

Integrated approved fix3/fix8 assets under `CODEX_TASK_move-integration2-2026-11-05.md` using the previous partial pipeline. The branch remained `fix/slice-review-2026-11-03` at HEAD `878bdf9c106611082a82567e1aa2b0bca1edb4b3`. No commit, push, branch switch, network access, art generation, computer-use or browser use. The worktree already had uncommitted changes. This pass's baseline is saved separately in `.scratch/move-integration2-baseline/` so the comparison reflects the previous integration rather than Git HEAD.

**Changed files and implementation**

- `assets/characters/elias_final/source/export_godot.py`: Extended only the existing `export_fixed_moves` / `--clips` path. Reads fix3 attack frames, arcs and dust clouds, plus fix8 jump frames and double-jump clouds directly without repixelating, registering again or overlaying weapons. Each export rebuilds the ignored intermediate source frames. The original manifest uses CRCRLF. Only changed approved field values and the new cloud entry are written, preserving other raw bytes.
- `assets/characters/elias_final/source/retime_final.py`: Updated `MOVE_CLIPS`. `MOVE_UP` reads and rounds `lift_px` from `fix8/pose-origin.json`. Single-frame holds and nonlooping falls no longer transition automatically.
- `assets/characters/elias_final/source/check_move_pixels.py`: Lists approved timing independently. Checks RGBA for 38 strip cells, integer source translations, crop bounds, source hashes, out-of-scope exports and manifest bytes, three-hit hip-x continuity and mirrored coordinates.
- `game/assets/characters/elias/manifest.json` and `sprites/char_elias_*.png`: Changed these 12 character strips: `attack_1`, `attack_2`, `attack_3`, `jump_takeoff`, `jump_rise`, `jump_apex`, `jump_fall`, `jump_fall_long`, `jump_land`, `double_jump`, `double_jump_rise`, `double_jump_apex`.
- `game/assets/characters/elias/vfx/`: Replaced `vfx_elias_attack_1_front.png`, `vfx_elias_attack_2_front.png`, `vfx_elias_attack_3_back.png`, `vfx_elias_attack_3_front.png`, `vfx_elias_jump_takeoff_back.png` and `vfx_elias_jump_land_back.png`. Added `vfx_elias_double_jump_air.png` and its Godot-generated `.png.import`.
- `game/player/elias_visual.gd`: Added exports `apex_enter_vy=-100.0` and `fall_enter_vy=100.0`. Both jumps share inclusive thresholds. Velocity transitions cannot interrupt ticks 0–11 of `double_jump`, but landing and taking damage can. Walking off a platform still enters `jump_fall` directly. The initial double-jump replacement event fires once when tick 2 displays after `step()`. An earlier interruption cancels the pending event.
- `game/slice/slice_world.gd`: Double-jump replacement uses `manifest.effects.double_jump_cloud` to create world node `FeelFx.StripFx`. Cloud position is fixed and original alpha is preserved. Added `strike_spark_strength=[1.6,1.6,2.4]` and `weak_spark_bonus=0.6`. Only successful hits use the new intensity. Misses produce no sparks and armored blocks retain the 0.6 white spark.
- `game/core/feel/feel_fx.gd`: Added optional `skip_first_frame` to `StripFx.setup`, defaulting to true. Existing gunshot calls still skip the first frame. Clouds pass false and play all five frames for 3 ticks each.
- `game/tests/motion_feel_checks.gd`, `three_hit_checks.gd`, `variant_and_feel_checks.gd`: Added assertions for exact velocity boundaries, 12 protected ticks, landing/damage interruptions, standing and running jumps using the same clips, hit/miss/armor sparks, the first cloud frame, its 15 ticks, mirrored directions and fixed spawn point. Updated the previous immediate replacement assertion without lowering behavioral thresholds.
- `game/tests/capture_move.gd`, `make_move_evidence.py`: Reused actual window capture and GIF packaging, extending evidence to running jumps, three-hit chains in both directions, actual enemy hits, independent frame-by-frame first strikes and cloud/spark CSV records.

`player.gd`, `ClipPlayer`, physics parameters, damage, hit points, lunge dx, chain and cancel windows are unchanged. Strips and data for `run_start`, `run_stop`, `deflect`, `idle_armed` and `stow` retain their bytes from the start of the pass.

**Clip timing and coordinates**

All ticks run at 60 Hz. The table omits export frame prefix `move_`.

| Clip | Frames and ticks | Playback and transition |
|---|---|---|
| jump_takeoff | j1:2, L1:3 | Enter jump_rise after 5 ticks |
| jump_rise | L2, nominal period 6 | Loop and hold; enter jump_apex at vy >= -100 |
| jump_apex | L3, nominal period 9 | Loop and hold, next=null; enter jump_fall at vy >= 100 |
| jump_fall | L4:6, L5:6 | Nonlooping; hold the final frame until landing. Longer falls retain fall_long logic. |
| jump_fall_long | L5, nominal period 6 | Loop and hold until landing |
| jump_land | j6:5 | Finish in idle; moving landing still starts at tick 2 with a 3-tick lock |
| double_jump | D1:2, D2:3, D3:3, D4:2, D5:2 | Enter double_jump_rise after the full 12 ticks |
| double_jump_rise | D5, nominal period 6 | Loop and hold; enter double_jump_apex at vy >= -100 |
| double_jump_apex | D5, nominal period 6 | Loop and hold, next=null; enter jump_fall at vy >= 100 |

A single-frame loop does not change the visible pose. L5 holds after its nominal 6 ticks without automatically transitioning. Attack timing remains 31 / 24 / 41 ticks. The character canvas becomes 304×151 with pivot `[152,149]`. Arcs use the fix3 frame_size, pivot and frame_ticks. The jump canvas remains 200×175 with pivot `[100,158]`.

Baked upward offsets (px): `0,18,30,20,12` for L1–L5, `27,1,5,17,31` for D1–D5 and 0 for j1 and j6. Source poses and colors are unchanged.

The cloud spawns on double_jump tick 2, D2's first tick. Size 120×60, pivot `[60,8]`, five frames at 3 ticks each. The lowest pixels in D2 are x99/100, y157. After a baked upward shift of 1 px the sole boundary is `[0,-1]` relative to the visual pivot. Runtime uses `visual.global_position + Vector2(0,-art_scale)`. In x, the center of pixel area `[99,101)` is 100. The offline preview averages integer indices to 99.5. This half-pixel convention difference did not warrant changing the approved art. The cloud is parented to world fx and stays in place. Other `air_kick` call sites are unchanged.

25 three-hit alignment checks covered neighboring frames within clips, armed idle into hit 1, and c6 into hits 2/3. Maximum hip x change was 5.052565 px. The known c6→idle_armed offsets of -8.968366 px facing right and +8.968366 px facing left are listed as exceptions to the 6 px limit. Hip coordinates use approved fix3 landmarks tied pixel by pixel to the actual strips. Some manual landmarks have about ±2 px measurement error. Each clip mirrors around its pivot, with attack sole boundaries at pivot-relative y=0.

**Check results**

Local Godot `4.7.2.stable.official.ed1daf0bf`. All ten suites used `--headless --fixed-fps 60 --path game -s res://tests/<name>.gd` and ran to process exit. Final exit codes were all 0 across **3850 checks**.

| Check | Pass count/result |
|---|---:|
| motion_feel_checks | 491 |
| reachability_checks | 2818; 561 attempts |
| three_hit_checks | 145 |
| air_moves_off_checks | 53 |
| combat_checks | 45 |
| defense_checks | 51 |
| hound_interaction_checks | 67 |
| variant_and_feel_checks | 54 |
| vertical_slice_checks | 74 |
| slice_route_playthrough | 52; completed R1→R8, health=4, deaths=0 |
| check_move_pixels.py | Exact RGBA match for 38 cells; source/out-of-scope byte checks passed |
| Partial export replay | Replay of current output matched 134 files. Replay from the initial baseline matched 133 files, with the new .import generated by Godot. |

The initial failing logs from adding assertions first remain in the evidence logs. The only failure on the first ten-suite run came from `variant_and_feel_checks` still requiring `play(double_jump)` to fire replacement immediately. It was reported before updating the assertion to require no event on ticks 0/1 and exactly one on tick 2. The original assertion that the ring strip does not play remains. Only this suite was rerun, passing 54 checks. The old failure log is intact. Existing movement-feel assertions were not relaxed.

Before/after measurements match line for line: full-speed release 5 ticks and 12.0453 px, moving light landing 3 ticks, full jump 41 ticks with a 113.915573 px apex, slide 20 ticks and 104.692276 px. Physics heights and speeds were not adjusted for the art.

Of 132 existing export files, the 18 approved PNGs and manifest changed while 113 were byte-identical. Added the cloud PNG and its `.import`. All 47 out-of-scope PNGs, all fix3/fix8 sources and their directory listings retain their hashes. Masking only approved field values and the new cloud entry leaves byte-identical manifest contents. Attack frame/event/chain/cancel data was also compared semantically. Scope and replay evidence: `scope-preservation.json`, `pipeline-replay.json`, `move-pixel-checks.json`.

Replay commands (repository root; do not overwrite the existing baseline):

```powershell
$env:ELIAS_SET='final'
$env:ELIAS_BH='120'
$env:PYTHONDONTWRITEBYTECODE='1'
& 'D:\download\Anaconda\python.exe' -B assets/characters/elias_final/source/export_godot.py game/assets/characters/elias --clips attack_1 attack_2 attack_3 jump_takeoff jump_rise jump_apex jump_fall jump_fall_long jump_land double_jump double_jump_rise double_jump_apex
& 'D:\download\Anaconda\python.exe' -B assets/characters/elias_final/source/check_move_pixels.py --baseline .scratch/move-integration2-baseline
```

**Evidence locations and review record**

Evidence directory: `production/qa/evidence/elias-move-2026-11-05/`. Original window frames remain in `.scratch/elias-move2-capture/frames/`. Capture uses Godot `--windowed --resolution 1280x720 --fixed-fps 60 --path game --script res://tests/capture_move.gd` and packaging uses `D:\download\Anaconda\python.exe -B game/tests/make_move_evidence.py`.

The final evidence package was **38,845,779 bytes (about 38.85 MB)**, under 40,000,000 bytes. The 1134 original 1280×720 PNGs are outside the delivery directory. The collector reported `CAPTURE_MOVE 1134 rendered frames; failures=[]` and exited normally. It used the actual NVIDIA OpenGL Compatibility window renderer, read the viewport after `frame_post_draw` and rejected headless mode. Game footage was not synthesized from sprite strips.

- `jump-{right,left}-{1x,4x-slow}.gif`: standing jumps in both directions, 90 frames each.
- `run-jump-{right,left}-{1x,4x-slow}.gif`: running jumps in both directions, 100 frames each.
- `double-jump-{right,left}-{1x,4x-slow}.gif`: double jumps and stationary clouds in both directions, 120 frames each.
- `combo-{right,left}-{1x,4x-slow}.gif`: three-hit chains with arcs in each direction, 110 frames each. spark_nodes=0 throughout confirms that neither missed chain generated hit sparks.
- `duel-right-{1x,4x-slow}.gif`: actual enemy hit, 150 frames. At frames 15, 39 and 73, health changed 4→3, 3→2 and 2→0 respectively, with one spark node appearing at each hit. Full-window originals `duel-hit-1.png` through `duel-hit-3.png` were saved separately.
- `first-strike-every-tick-{right,left}-01.webp` through `06.webp`: two additional independent first-hit sequences, 72 frames each, covering displayed ticks 1–30, the c6 tail and return to idle_armed. Player logic advances before visual synchronization, so the first captured image is tick 1. No fabricated tick 0 was used. The a1 pose and all 8 drawn frames are covered.
- `inspect-*.webp`: 35 pose sheets, or 47 lossless RGB sheets including 12 first-hit pages. `jump-pivot.png` is a full jump window screenshot. `gif-overview.webp` includes one actually decoded thumbnail from each GIF.
- `samples.csv`: 1134 rows of actual physics serials, clip/tick/pose, position, velocity, facing, pivot, enemy health, cloud/spark nodes and world positions. Both double jumps show all ticks 0–11. The first cloud appears on capture frame 30, double_jump tick 2, cloud frame 0. It plays ticks 0–14 for 15 consecutive frames at unchanged world position `(640,460.0421)`.
- `capture-verification.json`: All 18 GIFs were opened and fully decoded. Palette RGB was compared across 1980 source time intervals and cumulative durations checked at 60 Hz and 4× slow motion. `visual-inspection.json` and `capture-visual-inspection.json` record the files reviewed, division of work and methods. Other JSON and `logs/` retain tests, byte scope, replay, capture commands and raw logs.

GIFs share an undithered 256-color palette per scene. Both speeds use the same actual rendered frames with different duration values. Cumulative rounding at the GIF's 10 ms resolution preserves every 60 Hz sample. GIFs inherently quantize colors. Original PNGs and lossless WebP sheets retain RGB. Decoded WebP bytes were compared exactly against the originals. GIFs and sheets use fixed crops without scaling. Only the dedicated overview thumbnails are reduced.

Final crops (left, top, right, bottom): right standing jump `(440,310,660,640)`, left standing jump `(500,310,720,640)`, right running jump `(420,310,700,630)`, left running jump `(200,310,760,630)`. Both double jumps reuse the respective standing-jump x ranges with y `260..640`. Three-hit chain `(400,420,800,620)`, independent first-hit sheets `(440,420,760,620)`, hit scene `(340,280,900,650)`. The left running jump uses a wider fixed crop because the camera reaches the left room boundary. Neither character nor effects are clipped.

The first evidence package was 82.4 MB and failed the size assertion. Trimming irrelevant background, using lossless WebP sheets and avoiding repeated copies of the same palette in each GIF frame brought it under the limit. No frames, movement or colors were changed for size. GIFs retain 256 colors. Final files replaced temporary over-limit versions of the same names.

Page-by-page review: the primary agent opened 10 three-hit pages covering both directions, 5 hit pages, 12 first-hit pages, 4 full-window PNGs and the GIF overview. The capture agent opened all 20 standing/running/double-jump pages and the overview. Boundaries were rechecked after final cropping. The character, back-mounted weapon, arcs and clouds were intact. No new registration flash appeared on hit 1. The known c6→idle pose difference remains. Review used `view_image` static sheets and the decoded overview. No browser or desktop player played the GIFs. Per-interval decoding and runtime assertions checked full timing.

Reused capture staging isolates enemies in standard action scenes and enables double jump for the test character. The duel restores real enemy AI and hit-stop, retaining the collector's setting that disables first-weakpoint teaching slow motion for a clear 60 Hz reference. Default game physics were unchanged. Evidence shows actual game-window renders without a separate Windows frame screenshot.

Run result: OBSERVED — retained sheets and screenshots show movement in both directions, arcs, stationary foot clouds and sparks on three hits in the actual window. Example: `evidence/elias-move-2026-11-05/duel-hit-1.png`.

**Remaining limitations**

- The roughly 9 px offset from c6 to armed idle is a known exception explicitly retained by the task. No corrective frame edits were made.
- Godot in the sandbox still reports system root-certificate reads and user-directory log/editor-settings/GL-cache write issues. Some existing tests log RID, ObjectDB or unreleased resources on exit. Raw logs are retained. Passing checks do not imply these diagnostics disappeared. There was no network access or sandbox bypass.
- Only the ten requested suites ran. Claude was assigned full regression outside the sandbox.
- Automated checks, screenshots and GIFs establish pixels, timing and visible results. They cannot replace the lead's playtest. **Feel has not been confirmed.**
