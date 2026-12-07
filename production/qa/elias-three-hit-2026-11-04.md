# Elias three-hit attack integration record (2026-11-04)

Followed `CODEX_TASK_combo-integration-2026-11-04.md` in the repository root using the existing pipeline. No network, original art generation, commit, push or branch switch. Existing user changes were preserved. The 21 high-resolution `final_combo/composed/` frames retained their poses, contents and timing. Source SHA256 comparisons passed.

## Changes

- `assets/characters/elias_final/source/build_all.py`: Added `--combo-only`, producing `out_final_bh120/frames/combo_*.png`. Fixed density `5.993983926191674` comes from 120 px head calibration in `final_combo/tool_track.json`/`combo_scale.json`. Reused the 29 colors in `pix_rows.down/pixel` and `final_air/pal_v6.png`, retaining cyan light strips and removing magenta contamination before sampling. As in the original pipeline, the fixed outline and locked cyan supplement the 29 base colors, giving 31 actual opaque colors across 21 frames. The body retains its original 1 px external outline. A 1 px internal weapon outline prevents enlarging the approved 46 px master to 48 px. Final master: 46×16 px.
- `register.py`: Added local combo registration. New frames anchor at the rear heel of the standing frame. `build_all.keep_cycles` also skips torso smoothing for combo frames where it is inapplicable.
- `actions.py`, `retime_final.py`: Integrated 21 final frames. Hits last 31/24/41 ticks. `chain_from` is 26/19/none, `cancel_from` is 16/12/30 and `chain_input_from` remains 6. Lunges of 12/10/14 art pixels are distributed only over a2+a3, b3+b4 and c2+c3. Without chaining, hits 1 and 2 each play c6 for 5 ticks before armed idle. Chaining skips this tail.
- `actions.py`: Reused `crescent` and `dust_at` for a diagonal arc from upper right to lower left, a flat chest-high horizontal ellipse and an overhead-to-low vertical arc. Arc tails align with the actual blade tip. Third-hit dust lands at the blade tip's ground x and camera shake is retained. Removed the old third-hit thrust `GLINT`.
- `export_godot.py`: Added selective export `--clips` to overwrite only target clips and strips, preserving other manifest fields and PNGs. Target clips use their own canvases and pivots so the overhead weapon does not enlarge other moves' canvases.
- `game/player/player.gd`, `elias_visual.gd`: Fixed observed ground-attack clock drift. Comparing the original Float32 seconds array with accumulated double-precision time delayed the tick 26 chain until 27. Manifest ground attacks now compare integer tick boundaries and synchronize the opening pose to already-advanced attack time. Air slashes and legacy non-manifest behavior retain the original comparison.
- All 12 frames of `idle_armed` and the first 5 of `stow` reuse the pixelated master, fitted to existing grip points and angles. Exposed parts of the old weapon are cleared and fingers cover the grip. Only exports of those clips are processed. Shared sources remain unchanged. Per-frame sheets were reviewed.
- Added `source/check_combo_pixels.py` and `game/tests/compare_three_hit_assets.py`, `three_hit_checks.gd`, `capture_three_hit.gd`, `make_three_hit_evidence.py` for pixel scale, scope comparison, actual runtime timing and actual-window evidence.

The existing intermediates lacked 24 breathing frames and `anchors.json`. Missing files were restored from existing `.scratch/sprite-gen-baseline-work/` in the repository. Overlapping originals matched pixel for pixel. Other moves were not rebuilt. This local intermediate directory is separate from final exports, each verified by SHA256.

## Hit points

Units are 120 px art pixels relative to the character pivot, +x forward and +y downward. Points use the middle y of the foremost blade-tip column in a4/b4/c4. Damage remains 1/1/2.

| Hit | Old hit point | New hit point | Horizontal reach ratio | Hit window |
|---|---|---|---|---|
| 1 | (78.7, -87.0) | (101.1, -38.0) | 128.46% | 4 ticks starting at tick 9 |
| 2 | (93.4, -72.0) | (101.1, -72.5) | 108.24% | 4 ticks starting at tick 5, across b4/b5 |
| 3 | (107.0, -63.0) | (98.1, -24.5) | 91.68% | 6 ticks starting at tick 18 |

Both first hits meet the minimum 85% of original horizontal reach. Tool raster projection on 18 non-perspective frames measured widths from 15.0 to 16.464 px, rounding to 15–16 px within the 16±1 master width. Approved perspective frames b3/b4/b5 are listed separately. Master length is 46 px and axial length error after rotational sampling is within 1 px.

## Check results

Used existing Godot `4.7.2.stable.official.ed1daf0bf` and `D:\download\Anaconda\python.exe` without installing dependencies.

| Check | Final result |
|---|---|
| `check_combo_pixels.py` | Passed, 21-frame sampling/color/rear-heel anchor and weapon scale checks |
| `compare_three_hit_assets.py` | Passed, out-of-scope assets and high-resolution sources unchanged |
| `three_hit_checks` | 52/52, passed |
| `combat_checks` | 45/45, passed |
| `defense_checks` | 51/51, passed |
| `hound_interaction_checks` | 43/43, passed |
| `variant_and_feel_checks` | 52/52, passed |
| `plunge_pulse_checks` | 56/56, passed |
| `motion_feel_checks` | 458/458, passed |
| `slice_route_playthrough` | 52/52, passed; reached R8, health=4, deaths=0, exit 0 |

All six required suites passed again after the runtime fix. New three-hit checks preserve the original constraints. Both directions strictly verify chain startup ticks 0/26/45, total duration 86, active hit detection for 4/4/6 ticks and return to `idle_armed` after 5 ticks of c6 without chaining. The longer third-hit windup retained its design timing.

Eight suites passed 809 assertions. Final Godot capture-script parsing, Python compilation and `git diff --check` each exited 0.

First full route: 51/52. After losing 2 HP, the R6 armored hound turned. The old route bot kept hitting its shield from the front and could not overload it with 1 HP left. Trace logs confirmed the blade-tip hit point intersected the body. The slower combo exposed a problem with the flanking strategy. The enemy has no separate vent-height hit check. Only combat inputs in `slice_route_playthrough.gd` changed: after a shield block use the existing switch→walk behind→switch back sequence again, up to 3 retries within the original 2700-tick budget for 900 iterations. Existing overload and passage assertions remain. No enemy, damage or combo speed changes. The next full run reached R8 and passed 52/52.

Logs: `.scratch/combo-integration/`. Godot still reports sandbox certificate-store reads, editor-settings save restrictions, shader-cache write failures and RID/ObjectDB/resource diagnostics on exit. Exit 0 does not mean warning-free. The sandbox was not bypassed and full regression was not run.

Partial rebuild commands (PowerShell, repository root; before initial changes run the comparison script with `--snapshot`, which refuses to overwrite an existing baseline):

```powershell
$env:ELIAS_SET='final'
$env:ELIAS_BH='120'
$env:PYTHONIOENCODING='utf-8'
& 'D:\download\Anaconda\python.exe' assets/characters/elias_final/source/build_all.py --combo-only
& 'D:\download\Anaconda\python.exe' assets/characters/elias_final/source/register.py --combo-only
& 'D:\download\Anaconda\python.exe' assets/characters/elias_final/source/export_godot.py game/assets/characters/elias --clips attack_1 attack_2 attack_3 idle_armed stow
& 'D:\download\Anaconda\python.exe' assets/characters/elias_final/source/check_combo_pixels.py
& 'D:\download\Anaconda\python.exe' game/tests/compare_three_hit_assets.py
```

Godot checks use `--headless --fixed-fps 60 --path game --log-file <workspace-log> --script res://tests/<check-name>.gd`. Window evidence uses `--windowed --fixed-fps 60 --path game --script res://tests/capture_three_hit.gd` followed by `game/tests/make_three_hit_evidence.py` for packaging.

## Evidence and known unfinished items

Evidence directory: `production/qa/evidence/elias-three-hit-2026-11-04/`.

- `asset-comparison.json`: Only the 9 target strips changed. The other 56 PNGs are byte-identical. Manifest contents outside five specified clips are unchanged, and the 21 composed PNG SHA256 hashes are intact.
- `combo-pixel-checks.json`, `combo-pixel-contact.png`: checks of 21 pixelated frames, master length, non-perspective widths, colors and anchors. The sheet was opened for review.
- `attack_1-contact.png`, `attack_2-contact.png`, `attack_3-contact.png`, `idle_armed-contact.png`, `stow-contact.png`: final exported frame sheets. All were opened for review.
- `combo-right-1x.gif`, `combo-right-4x-slow.gif`, `combo-left-1x.gif`, `combo-left-4x-slow.gif`: three-hit chains in both directions at normal speed and 4× slow motion. Each direction has 110 actual window frames: 1830 ms normal, 7330 ms slow. Cumulative rounding handles GIF's 10 ms resolution without forcing 20 ms per frame. The first sample is hit 1 tick 2, missing ticks 0/1. Remaining attack ticks are consecutive. Strict runtime checks separately verify source timing and the full actual chain.
- `duel-1x.gif`: 140 window frames, 2330 ms with actual hound AI and hitstop. Capture starts the hound at the beginning of a whiff and disables one-time tutorial slow motion. CSV records health 4→3→2→0 across the three hits. `duel-hit-1/2/3.png` selects actual damage frames 8/32/66. Blade-tip positions, arcs and three hit sparks were reviewed.
- `combo-right-hit-*.png`, `combo-left-hit-*.png`: six full-window screenshots of the active hit-detection frame for each strike in both directions. Five `return-1-*.png` and four `return-2-*.png` screenshots show recovery→c6→armed idle. `inspect-*.png` contains corresponding key frames from the window. All five groups were opened.
- `frames/` retains 482 original 1280×720 window PNGs. `samples.csv` records clip, tick, pose, attack state, position and enemy health for each. GIFs use fixed crop `(320,340)-(960,640)` without scaling or repainting. The crop includes the whole character, weapon, arc and ground. Hit and recovery screenshots remain full 1280×720.
- `gif-verification.json` and `gif-source-comparison.json`: All 5 GIFs were opened and fully decoded. Each frame was compared at cumulative timestamps with its source PNG crop. Maximum mean channel quantization difference was below 0.94/255. The left-facing GIF combines 5 pairs of adjacent identical images into 105 decoded frames, still covering all 110 source images and their full duration. Right-facing has 110 and the duel has 140 frames. Key-frame sheets and actual hit screenshots were reviewed by group.

Initial `return-1` capture had an approximately 31-second gap between two images, omitting recovery and explicitly failing the capture assertion. That erroneous CSV was retained separately in `.scratch/combo-integration/capture-initial-samples.csv` outside passing evidence. After adding `--only`, at most one physics step per render frame and a physics-serial continuity check, only this segment was recaptured: 48 consecutive frames, complete c6 ticks 26–30 followed by `idle_armed`, recapture exit 0 and empty final failures. `render-serials-return-1.csv` retains the corresponding physics serials.

In the final 7 frames of `stow`, the old weapon overlaps the head, arm and scarf. Simply covering it would break the body silhouette, so the task retained these original frames without forcing an overlay: `tw_stow_1__stow_2_m`, `stow_2`, `tw_stow_2__stow_3_m`, `stow_3`, `tw_stow_3__stow_4_m`, `stow_4`, `tw_stow_4__idle_m`. The old weapon remains visible in the second half of stow and the appearance is not yet fully unified.

`air_slash`, all `plunge_*` and `deflect` are unchanged and still use the old weapon. Other clips including braking and jumps are unchanged. The lead has not playtested these changes and feel is unconfirmed. Claude was assigned full regression outside the sandbox.
