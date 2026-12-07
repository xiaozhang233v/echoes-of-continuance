# Run-stop, jump, double-jump and tone integration record (2026-11-04)

Completed the scoped integration under `CODEX_TASK_move-integration-2026-11-04.md`. Stayed on `fix/slice-review-2026-11-03`. No commit, push, branch switch, network access or new art generation. Existing unrelated worktree changes were left alone. The lead has not playtested this version, so feel is still unconfirmed.

**Changed files and behavior**

- `assets/characters/elias_final/source/export_godot.py`: The existing `--clips` path reads 15 images from `final_move/pixel/` and 43 from `tone-attacks/frames/`, copying their original file bytes to ignored `out_final_bh120/frames/`. Movement frames receive the `move_` prefix and are assembled directly into strips without repixelating, realigning or overlaying weapons. Tone frames already contain the whole export canvas and replace their corresponding cells directly.
- `source/retime_final.py`: Records approved timings for 11 movement clips and 7 airborne offsets. The 200×175 canvas has pivot `[100,158]` and fits all visible pixels without increasing its height. The source sole baseline is row 158. j1, j6, rs* and st* stay in place.
- `source/register.py`: Added `--move-only` to retain the prealigned canvas explicitly without recalculating anchors.
- `game/assets/characters/elias/manifest.json` and the 17 specified `sprites/char_elias_*.png`: Updated data and strips for 11 movement clips. Only the strips changed for `attack_1`, `attack_2`, `attack_3`, `deflect`, `idle_armed` and `stow`. These six clips retain their original data bytes.
- `game/player/elias_visual.gd`: Changed `run_stop_from_tick` from 8 to 0, added `moving_land_from_tick := 2` for moving landings and retained `light_land_ticks` at 3. `player.gd`, physics parameters and jump height are unchanged.
- `game/tests/motion_feel_checks.gd`: Updated the old braking and landing-entry assertions. The full braking sequence is checked against total manifest ticks. Stopping distance, jump height, lock duration and other behavior assertions remain strict. The hardcoded values in `hound_interaction_checks.gd` refer to unchanged deflect and hit behaviors. No old movement ticks needed replacement there, so the file is unchanged.
- Added `source/check_move_pixels.py` to check source bytes, per-cell RGBA, airborne offsets, canvas bounds, total reference displacement, 7 trailing stow frames, out-of-scope PNG hashes and raw manifest bytes after removing the 11 permitted values.
- Added `game/tests/capture_move.gd` (including its Godot `.uid`) and `make_move_evidence.py`. They reuse the existing actual-window capture scene, save original frames and CSV, then package and verify GIFs. Evidence and this report were added under `production/qa/`.

**Clip timing**

All frame names use export prefix `move_`. Ticks run at 60 Hz.

| Clip | Frames and ticks | Total ticks | next | loop | cancel_from |
|---|---|---:|---|---|---:|
| run_start | rs1:3, rs2:3, rs3:3 | 9 | run | No | 0 |
| run_stop | st1:3, st2:2, st3:2 | 7 | idle | No | 0 |
| jump_takeoff | j1:3, j2:2 | 5 | jump_rise | No | 0 |
| jump_rise | j3:6 | 6 | None | Yes | 0 |
| jump_apex | j4:9 | 9 | jump_fall | No | 0 |
| jump_fall | j5:6 | 6 | None | Yes | 0 |
| jump_fall_long | j5:6 | 6 | None | Yes | 0 |
| jump_land | j6:5 | 5 | idle | No | 4 |
| double_jump | d1:3, d2:3 | 6 | double_jump_rise | No | 0 |
| double_jump_rise | d3:6 | 6 | None | Yes | 0 |
| double_jump_apex | j4:6 | 6 | jump_fall | No | 0 |

Baked upward offsets (px): j2=0, j3=18, j4=26, j5=9, d1=25, d2=-2, d3=18. Negative d2 means 2 px downward. Source poses and colors are unchanged.

`phase` and `y_ref` use reference data from the corresponding old poses. Run startup and braking divide the old frames into three consecutive groups. Each group's `dx` is preserved with a constant `vx` over the new frame duration, retaining total reference displacements of 32.14 and 12.26 art px respectively. Airborne clips retain 0 horizontal reference displacement. The existing `player.gd` still determines actual player movement. New root motion was not applied to alter distance.

**Verification results**

Used local Godot `4.7.2.stable.official.ed1daf0bf` and existing `D:\download\Anaconda\python.exe` without installing dependencies. All ten checks used `--headless --fixed-fps 60 --path game` and were allowed to exit. All exit codes were 0.

| Check | Pass count/result |
|---|---:|
| motion_feel_checks | 449 |
| reachability_checks | 2818, 561 attempts |
| three_hit_checks | 52 |
| air_moves_off_checks | 53 |
| combat_checks | 45 |
| defense_checks | 51 |
| hound_interaction_checks | 67 |
| variant_and_feel_checks | 52 |
| vertical_slice_checks | 74 |
| slice_route_playthrough | 52; reached R8, health=4, deaths=0 |
| check_move_pixels.py | Passed; 15 movement sources, 43 tone sources and the last 7 stow frames |
| Partial replay | Passed; 58 intermediate frames rebuildable, 132 byte-identical exports |
| Independent VFX clock probe | Passed; effects continue to their original duration after the action changes |

The ten suites totaled 3713 checks. `motion_feel_checks` went from 458 to 449 because the shortened clips and seven-tick braking changed the loop's per-tick check count. Behavior thresholds were unchanged. Before runtime changes, the new entry assertions produced 5 expected failures recorded in `logs/move-runtime-red.txt`. These were separate from the final regression results.

Measurements matched before and after: full-speed release stopped in 5 ticks over 12.0453 px, moving light landing locked for 3 ticks, full jump lasted 41 ticks with a 113.915573 px apex, and slide took 20 ticks over 104.692276 px. The effects probe checked braking, takeoff, landing and double jump tick by tick, with body/effect durations of 7/14, 5/14, 5/18 and 6/19 respectively. `ClipPlayer` already had an independent effects clock, so the player was unchanged. The probe checks native strips. The actual texel-1 scene still uses the existing physics effect in place of double-jump VFX. Final Python syntax checks, capture-script GDScript parsing and `git diff --check` all passed.

Only the specified 17 character strips changed. The other 48 PNGs (including all VFX) remain byte-identical. Removing the 11 permitted movement clip values leaves exactly the same raw manifest bytes. The six tone-only clips' data, all events, physics references and global canvas remain untouched, as do `heavy_land`, `turn`, `crouch_*`, `slide` and others.

**How to replay**

Run from the repository root. The comparison baseline is saved under `.scratch/elias-move-baseline/game_assets/`. For a new baseline, run `check_move_pixels.py --snapshot --baseline <new-directory>` before export. The script refuses to overwrite an existing baseline.

```powershell
$env:ELIAS_SET='final'
$env:ELIAS_BH='120'
$env:PYTHONIOENCODING='utf-8'
& 'D:\download\Anaconda\python.exe' assets/characters/elias_final/source/register.py --move-only
& 'D:\download\Anaconda\python.exe' assets/characters/elias_final/source/export_godot.py game/assets/characters/elias --clips run_start run_stop jump_takeoff jump_rise jump_apex jump_fall jump_fall_long jump_land double_jump double_jump_rise double_jump_apex attack_1 attack_2 attack_3 deflect idle_armed stow
& 'D:\download\Anaconda\python.exe' assets/characters/elias_final/source/check_move_pixels.py
```

Replay was verified both by deleting and reimporting 58 intermediate frames and by pointing at an empty intermediate directory. Each export imports from `final_move/` without manual copying. This guarantee applies to the scoped path in the task. Normal full registration and full export without `--clips` remain the historical workflow. They were not extended into a new pipeline and are not the replay commands for this integration. Historical directory `assets/characters/elias_final/godot/` is unchanged. The game uses `game/assets/characters/elias/`.

Window capture uses Godot `--windowed --resolution 1280x720 --fixed-fps 60 --path game --script res://tests/capture_move.gd` followed by `D:\download\Anaconda\python.exe -B game/tests/make_move_evidence.py`. The collector accepts `-- --hold-window` to pause at an actual jump pose after completion. Create `.scratch/elias-move-capture/close-window.ready` to exit. `-- --inspect-window` only inspects the window without overwriting original samples. All Godot processes started in this run exited.

**Evidence locations and limits**

Evidence directory `production/qa/evidence/elias-move-2026-11-04/` totals **20,416,929 bytes (20.42 MB)**, below 40 MB. The 648 original 1280×720 PNGs are stored under `.scratch/elias-move-capture/frames/` outside the delivered evidence.

- `run-right/left-1x.gif`, `run-right/left-4x-slow.gif`: left/right startup, run and stop, 78 frames per direction.
- `jump-right/left-1x.gif`, `jump-right/left-4x-slow.gif`: complete jumps left and right, 90 frames per direction.
- `double-jump-right/left-1x.gif`, `double-jump-right/left-4x-slow.gif`: double jumps left and right, 120 frames per direction.
- `attack-return-right-1x.gif`, `attack-return-right-4x-slow.gif`: attack returning to armed idle, 72 frames for the tone transition.
- `jump-pivot.png`: unedited full takeoff screenshot. `samples.csv` records the physics serial, clip, tick, pose, position, velocity, facing and pivot for every image.
- `capture-verification.json`, `inspect-*.png`: GIF decoding/duration/source-frame comparisons and pose sheets.
- `move-pixel-checks.json`, `pipeline-replay.json`: per-frame pixels, hash scope and replay results.
- `test-results.json`, `logs/`: results for ten suites, raw logs, VFX and import records. Full work logs remain under `.scratch/move-regression/`.

The collector requires an actual Godot OpenGL window and rejects headless mode. It reads the viewport after `RenderingServer.frame_post_draw` instead of constructing animations from strips. Physics frame serials were consecutive in every scene and all 15 new poses were captured. The test scene isolates enemies and enables the existing double-jump ability without adjusting physics. GIFs crop the window frames without scaling or repainting. Normal speed and 4× slow motion use cumulative rounding to the GIF's 10 ms resolution. The system desktop tool did not list the sandbox Godot window, so no independent Windows frame screenshot was obtained. The retained images show the actual game window render.

All 14 GIFs were individually opened, fully decoded and compared against source images by time interval. Ten raw RGB pose sheets and the full takeoff screenshot were reviewed. Grounded poses kept their soles on the ground and airborne poses showed no extra offset from strip cropping or an incorrect pivot. Per-pixel checks separately confirmed exact translations. The attack capture starts at tick 1 and covers the entire return to `idle_armed`. `three_hit_checks` separately verifies the full attack timing.

The initial per-frame palette GIF package reached 128.2 MB and failed the size assertion. The final package uses one shared 256-color palette per scene and a fixed crop of unrelated background while preserving every 60 Hz sample. Run-stop uses `(320,420)-(800,660)`, jumps/double jumps `(480,240)-(800,640)` and attacks `(400,420)-(820,640)`. The left-facing braking dust approached the former left crop edge, so the run-stop crop was widened. GIFs are color-quantized. Source PNGs, strips and raw RGB sheets are unaffected.

Retained limits: the last 7 frames of `stow` are still original. Claude is assigned to run full regression outside the sandbox. Godot logs still include sandbox certificate-store read errors, editor-settings/shader-cache write diagnostics and some exit warnings about RID, ObjectDB and unreleased resources. Exit code 0 does not imply their absence. These captures and automated checks do not replace the lead's playtest for feel.
