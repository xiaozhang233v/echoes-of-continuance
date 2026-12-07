# Deflect integration record (2026-11-04)

Completed the scoped integration under `CODEX_TASK_deflect-integration-2026-11-04.md`. The baseline was the working tree with its existing uncommitted changes. No commit, push or branch switch took place. The branch remained `fix/slice-review-2026-11-03`. Work was offline and no new frames were generated. The task assigned full regression testing to Claude.

2026-11-04 startup correction (original integration notes and footage follow): Under `CODEX_TASK_deflect-fix-2026-11-04.md`, changed only deflect root motion and partially exported it via `export_godot.py --clips deflect`. d1/d2/d3 vx values are -180/-120/-72 (backward canvas speeds of 90/60/36 px/s), with retreat on the first tick. The runtime advances the reaction timer first, integrating d1 for two ticks. The corresponding dx values are -3/-5/-3 for a total retreat of 11 art px. d4/d5 stay still. Updated the old stationary d1 contract and added deceleration and first-tick displacement checks in both directions without relaxing failing assertions. `variant_and_feel_checks` passed 52/52, `hound_interaction_checks` 67/67 and `combat_checks` 45/45. Logs retain certificate-store and residual-resource warnings on exit. Against this working-tree snapshot only six manifest vx/dx fields changed. The other 639 actual assets (including all 602 PNGs), 602 import sidecars and 26 composed sources are byte-identical. Logs and checks are in `.scratch/deflect-fix-2026-11-04/`. No network, image generation, commit, push, branch switch or claim of playtest approval.

## Changes

- `source/build_all.py`: Added `--deflect-only`, reusing the three-hit combo's `combo_pixel`, `combo_clean` and tool master mask. The 5 composed frames use a fixed density of `5.993983926191674` high-resolution pixels per art pixel and the same 29-color palette as `final_air/pal_v6.png`, cyan light strips and a 1 px outline. Removed magenta edge remnants. Source density matches `final_combo/deflect/compose-report.json`.
- `source/register.py`: Added `--deflect-only` and registered only the rear-heel anchors for `deflect_d1` through `deflect_d5`. Other anchors are unchanged. Disabled extra horizontal smoothing for these 5 images to preserve the foot anchors.
- `source/actions.py`, `export_godot.py`, `retime_final.py`: The 120 px final set uses the five new frames. The existing `--clips deflect` exports only this clip. The final outputs are `deflect` and `sprites/char_elias_deflect.png` under `game/assets/characters/elias/manifest.json`.
- `game/player/player.gd`: Cleared near-zero floating-point residue from the reaction countdown to unlock on tick 16 and end on tick 26. A frontal deflect immediately synchronizes tick 0 so hitstop shows d1 and subsequent root motion matches frame changes. When the existing conditions allow a dodge, it clears deflect and displays slide. No invincibility was added. Damage, impact sparks, hitstop and screen shake are unchanged.
- `game/tests/hound_interaction_checks.gd`: Added contract, actual left/right displacement, cancel-boundary and damage checks. Fixed assertions enforce the specified 26/16 and the five-frame timing. Behavior advances from manifest data. Existing assertions remain.
- Added `source/check_deflect_pixels.py`, `game/tests/compare_deflect_assets.py`, `capture_deflect.gd` and `make_deflect_evidence.py` to check pixels/registration/head drop, asset scope, actual window capture and evidence packaging respectively.

Here `source/` always means `assets/characters/elias_final/source/`. Intermediate pixel frames go into `source/out_final_bh120/frames/deflect_d*.png` in the existing pipeline. No new production pipeline was created.

| Image | Tick range (zero-based) | Duration | Root displacement (art px) |
|---|---|---:|---:|
| d1 | 0–2 | 3 | 0 |
| d2 | 3–7 | 5 | -5.5 |
| d3 | 8–12 | 5 | -5.5 |
| d4 | 13–18 | 6 | 0 |
| d5 | 19–25 | 7 | 0 |

Total 26 ticks, `next = idle_armed`, `cancel_from = 16`. Exported d2/d3 velocity is -132 (manifest units), equivalent to -66 canvas px/s in game. The mirrored directions each retreat about 11 art px. Actual window records show about 10.9997 px total displacement in each direction, with constant positions during d1, d4 and d5.

## Head transition and pixel checks

The original high-resolution composite report measured a **4.698109 art px** drop from d5 to idle. Remeasured on the final exported strip: after aligning each clip by its pivot and reusing the original identity head template on pixel images scaled 8× with nearest-neighbor sampling, head centers were `y=-107.4375` for d5 and `y=-110.5625` for the first idle_armed frame. The final difference was about **3.125 art px, with d5 lower**. This template-matching geometry estimate does not imply subpixel drawing precision. Match scores were 0.701265 and 0.771984 respectively.

Inspected actual-window five-pose sheets for both directions and adjacent d5 tick 25 → idle tick 0 frames. No obvious vertical jump was visible, so no head_path offset was added and no source or frame redrawn. `deflect-pixel-checks.json` retains the residual difference. A seamless transition and approved feel have not been established.

Pixel checks passed for sampling of all 5 sources, palette/outline, cyan pixels, rear-foot anchors and final strip placement. All frames had 0 residual magenta edge pixels. `deflect-pixel-contact.png` was opened for inspection.

## Test results

Used bundled Godot `4.7.2.stable.official.ed1daf0bf` and Python `D:\download\Anaconda\python.exe`. No dependencies were installed.

| Required checks | Final result |
|---|---|
| `hound_interaction_checks` | 64/64, passed |
| `combat_checks` | 45/45, passed |
| `defense_checks` | 51/51, passed |
| `vertical_slice_checks` | 74/74, passed |
| `three_hit_checks` | 52/52, passed |
| `air_moves_off_checks` | 53/53, passed |
| `slice_route_playthrough` | 52/52, passed; waited through R8, health=4, deaths=0, exit 0 |

**391 assertions passed** in total. New checks verify that both directions reject a dodge before cancel_from and permit it at the boundary, displaying slide. Damage actually reduces health on deflect ticks 0, 16 and 25. Deflect grants no damage protection. Actual retreat in both directions remains strictly about 11 px. No behavioral assertions were relaxed.

The timer fix operates on the shared reaction countdown and therefore also clears possible floating-point residue in pin_break, shot_hit, shot_hit_air and other reactions. Their configured durations are unchanged. Damage checks invoke the actual `take_damage()`. No new enemy collision scene was added.

The first run failed 8/64 new boundary checks, exposing countdown residue, dodge failing to clear deflect and reaction first-frame synchronization issues. Fixing the countdown and cancellation left 2 return-to-idle failures. Synchronizing tick 0 at impact then passed 64/64. The other six suites ran and passed against the final runtime.

Godot reimport, syntax compilation of 8 related Python files and `git diff --check` completed. Logs are in `.scratch/deflect-integration/`. They retain sandbox user-path, certificate-store, editor-settings and shader-cache write restrictions and RID/ObjectDB/resource diagnostics on exit. Passing does not imply warning-free execution. Full regression was not run.

## Scope verification

`compare_deflect_assets.py` uses the working-tree snapshot at handoff as its baseline, independently of Git HEAD. It scans all actual assets under `game/assets`, excluding Godot-generated `.import` sidecars. Manifest comparisons check the JSON contents of every other clip and all top-level fields.

Only `characters/elias/manifest.json` and `characters/elias/sprites/char_elias_deflect.png` changed in the final result. **The other 638 asset files are byte-identical, including 601 PNGs**. The manifest contents outside deflect are unchanged. The 21 three-hit and 5 deflect composed sources retain **all 26 SHA256 hashes**. Comparison results are in `asset-comparison.json`.

## Evidence

Directory: `production/qa/evidence/elias-deflect-2026-11-04/`.

The final 16 files total about **34.05 MB (32.47 MiB)**, below 40 MB. The initial GIF package was about 48.25 MB and explicitly failed the size check. Using 256-color undithered quantization, GIF difference optimization and disposal retaining the previous frame met the limit without dropping frames, shrinking images or changing timing.

- `deflect-right-1x.gif`, `deflect-right-4x-slow.gif`, `deflect-left-1x.gif`, `deflect-left-4x-slow.gif`: 83 actual window images per direction, encoded at normal speed and 4× slow motion.
- `inspect-deflect-right.png`, `inspect-deflect-left.png`: frame sheets from the window showing d1 through d5 and the return to idle. `transition-deflect-*.png` shows adjacent d5/idle images. All were opened and inspected.
- `deflect-pixel-contact.png`, `deflect-pixel-checks.json`: final pixel-frame sheet, color/anchor/strip checks and head measurements.
- `capture-verification.json`: sample and GIF timing, root displacement, feedback and source PNG comparisons. `asset-comparison.json`: asset invariance results.
- `impact-deflect-right.png`, `impact-deflect-left.png`: full 1280×720 window screenshots of actual impacts in both directions. `inspect-gif-deflect-*.png`: five frames and idle extracted from the final decoded GIF. All were opened and inspected.

The actual window rendered at 1280×720 and 60 Hz. A real player attack triggered Bulwark's frontal block and deflect. The capture scene sets Bulwark detect_range to 0 to keep it defending and prevent a subsequent shield bash from interrupting recovery. Enemy physics, collision, block animation, existing sparks, hitstop and shake ran normally. Neither side lost health. This did not exercise a full enemy AI fight.

All **166 original PNGs and samples.csv** are in `.scratch/elias-deflect-2026-11-04/` outside the evidence directory. Both directions cover deflect ticks 0 through 25 with consecutive physics serials in render samples. Each window sequence is about 1.383 seconds. GIF timing rounds cumulative elapsed time to 10 ms: 1380 ms total at normal speed and 5530 ms at 4× slow motion, without artificially rounding each frame up to 20 ms. GIFs use fixed crop `(320,340)-(960,640)` with no resizing or repainting.

All four final GIFs were fully opened and decoded. The 83 cumulative time intervals were checked individually against the source PNGs after palette conversion. Decoded pixels matched exactly. Quantization error against the original RGB images is listed separately in `capture-verification.json`. Key frames of the final decoded GIF were reviewed. The static sheets do not establish lead approval of feel.

Run result: OBSERVED — reviewed the five poses of the actual-window frontal Bulwark deflect in both directions, impact feedback and return to armed idle. Retained images are `inspect-deflect-right.png` and `inspect-deflect-left.png` in this directory. The lead has not playtested the feel.

## Reproduction

Run from the repository root. The snapshot already exists. Do not rerun `--snapshot` and overwrite the baseline.

```powershell
$env:ELIAS_SET='final'
$env:ELIAS_BH='120'
$env:PYTHONIOENCODING='utf-8'
& 'D:\download\Anaconda\python.exe' -B assets/characters/elias_final/source/build_all.py --deflect-only
& 'D:\download\Anaconda\python.exe' -B assets/characters/elias_final/source/register.py --deflect-only
& 'D:\download\Anaconda\python.exe' -B assets/characters/elias_final/source/export_godot.py game/assets/characters/elias --clips deflect
& 'D:\download\Anaconda\python.exe' -B assets/characters/elias_final/source/check_deflect_pixels.py
& 'D:\download\Anaconda\python.exe' -B game/tests/compare_deflect_assets.py
```

Godot checks use `--headless --fixed-fps 60 --path game --script res://tests/<check_name>.gd`. For window capture use `--path game --windowed --resolution 1280x720 --fixed-fps 60 --script res://tests/capture_deflect.gd`, then run `D:\download\Anaconda\python.exe -B game/tests/make_deflect_evidence.py` to package the results.
