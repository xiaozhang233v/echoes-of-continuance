# Moving-bridge hitstop fix · 2026-11-30

This fix addresses freezing and recovery after hits on the R7 moving bridge. The comparison baseline is uploaded new-demo commit a7558f2c1eb9e62ba4a0b4951be5bd4684ba6511. This report documents subsequent local verification, preserving the original failures in the upload snapshot.

## Root cause and changes

Actual fault: in its physics callback the mechanism queued the next movement for a sync_to_physics AnimatableBody2D. If an enemy hit happened after that callback, disabling game callbacks did not cancel queued movement. On the next synchronization the bridge rose 5px while the character was already frozen. The new end-of-frame impact reproducer consistently captured this contact-position drift.

In SliceWorld._freeze_gameplay_callbacks, before pausing game callbacks, the fix resets moving bodies' physics targets to their current scene poses, canceling pending movement. Bridges and gates hold position in both worlds. Original speeds, collisions and mechanism states resume after hitstop. Global time scale, player controls and world independence are unchanged.

The old test had another issue: one render poll can span multiple 60Hz physics frames but the check used a fixed single-poll displacement limit. It could also require continued ascent after the bridge arrived or check FX decay before its render update. These false positives mean the three historical upload failures cannot all be attributed to actual teleportation. The new check samples each physics frame, retains speed limits (bridge speed × delta + 2px player contact tolerance; platform speed × delta + 0.1px), and separately checks that the player and four bodies hold their impact positions to within 0.1px during the freeze.

## Baseline comparison and real-time checks

The same enhanced test failed **189 / 5023** checks on original-commit game code, capturing freeze drift from queued motion. Results after the fix follow. All used real-time --max-fps without --fixed-fps. Each set of 64 impacts includes the initial 20, then 10 end-of-frame hits each for both worlds × ascent/descent and 1 hit per case after arrival. Peak actual physics-step movement was 5.084px for the player and 5.000px for the platform, with no drift during the freeze.

| Render frame-rate cap / mode | Platform hits | Checks | Result |
| --- | ---: | ---: | --- |
| 15 FPS / headless | 64 | 8839 | Passed |
| 30 FPS / headless | 64 | 6176 | Passed |
| 60 FPS / headless | 64 | 4812 | Passed |
| 144 FPS / headless | 64 | 5072 | Passed |
| 60 FPS / Intel Iris Xe, actual OpenGL window | 64 | 5696 | Passed |

The four headless frame-rate caps covered **256** platform hits, plus 64 on real graphics hardware. Counts depend on real-time samples and are not fixed case counts.

Coverage includes both worlds rising, descending and arriving, the player standing continuously on the bridge, newly spawned projectiles freezing, FX/HUD/camera continuing to update, previously disabled enemies remaining disabled, and hitstop leaving the reading UI's pause intact.

Injected real faults as negative controls: a 64px player jump failed 10/5111 as expected and a 64px platform jump failed 7/5018. Per-physics-frame checks explicitly caught both violations. Injection switches exist only in the test script outside normal gameplay. These expected failures are excluded from the post-fix regression failures.

## Related regression

The nine suites below used --headless --fixed-fps 60 to verify logic and routes. Real-time checks are recorded separately above:

| Check | Actual result |
| --- | --- |
| motion_feel_checks | MOTION FEEL CHECKS PASSED (575) |
| hound_interaction_checks | HOUND INTERACTION CHECKS PASSED (108) |
| variant_and_feel_checks | VARIANT AND FEEL CHECKS PASSED (55) |
| layer_fx_depth_checks | LAYER FX DEPTH CHECKS PASSED (38), failures=0 |
| independent_world_checks | INDEPENDENT WORLD CHECKS PASSED (24), failures=0 |
| memory_machine_route | MEMORY MACHINE ROUTE PASSED (12), failures=0 |
| slice_route_playthrough | SLICE ROUTE PLAYTHROUGH PASSED (52) |
| room_return_visibility_checks | ROOM RETURN VISIBILITY CHECKS PASSED (10084), failures=0 |
| enemy_body_checks | ENEMY BODY CHECKS PASSED (47) |

All logs were checked for SCRIPT ERROR, SHADER ERROR, parse errors and test failures. Real-GPU execution reported a local user:// shader-cache directory creation diagnostic and continued to completion without script or shader compile failures. Route checks use existing invincibility and controlled-enemy conditions, without assessing human difficulty or all hardware.

## Recheck

Using Godot 4.7.2, run from the repository root:

```powershell
& 'your-Godot-console.exe' --headless --max-fps 60 --path game --script res://tests/moving_bridge_hitstop_checks.gd
```

For the frame-rate matrix replace 60 with 15, 30 and 144. For the actual window remove --headless and use --rendering-method gl_compatibility. For negative controls append -- --inject-player-jump or -- --inject-platform-jump and expect a failing exit.

[Raw logs and structured results](evidence/hitstop-fix-2026-11-30/results.json) · [Original upload snapshot](demo-upload-2026-11-30.md). Godot's [AnimatableBody2D documentation](https://docs.godotengine.org/en/stable/classes/class_animatablebody2d.html) describes physics-frame synchronization. The specific diagnosis in this report comes from the local reproduction and A/B logs above.

## Desktop installation recheck

The fix was synchronized to C:/Desktop/echoes-of-continuance-demo. All 69 delivery files matched their SHA-256 comparisons and originals were backed up. The actual desktop project imported without script or shader errors. The same enhanced test then passed 5104 checks / 64 platform hits at real-time 60 FPS. Logs: installed-import.log and installed-60.log.
