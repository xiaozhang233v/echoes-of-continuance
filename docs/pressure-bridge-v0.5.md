# v0.5 Source review and Residual Pressure Bridge verification

Date: 2026-10-05. Baseline commit: 8f79ed3. Environment: Godot 4.7.2 / Windows / Compatibility.

## Review of existing code

Read every game, UI, save, verification and test GDScript, the scenes, project and export configuration, and text resources. Checked input priority, taps and holds, pause and focus, damage and action cancellation, cross-layer collision, enemy behavior, and save replacement and recovery.

Baseline import succeeded. All 88 core, 38 movement, 45 combat and 51 defense checks passed (222 total), along with the existing real-input playthrough. Independent review found no reproducible existing defects and passed 10 further cases involving actual menu keys, paused input and refused switches. These results cannot guarantee a bug-free game.

## Puzzle implementation and findings

The five mechanisms retain their designed rules. The solution uses existing E interactions and the terrain of both layers. The exit checks actual pressure, without requiring a pin quest flag. This pass did not expand player actions, combat abilities, music or final model production.

1. The abstract state graph missed a place players could actually stand: the lowered bridge at the bottom of the shaft. The first solid west platform blocked the return from under the bridge to the pump room, failing the physical return test. Making the platform thin and retaining a lower west passage passed the same test. The solid east bank still prevents a bypass.
2. New save-version membership validation was incompatible with Godot's JSON number type: the parsed 2.0 was absent from the integer array [1,2]. A minimal engine probe confirmed the cause. Numeric comparison passed the v2 round trip, old-version migration, and retention of the original save after an invalid write.
3. On-site visual checks corrected the pump's running/stopped text, the Memory equipment reference state, and the distinction between diverter direction and effective pressure.
4. The early-movement case triggers E and Shift separately and confirms the dodge actually started, preventing same-frame input priority from masking the case.
5. Final independent review found the original comparison raised script errors on boolean, string, array and dictionary version values. Bad writes still preserved good saves, but should produce no errors in the log. Added 7 sets of malformed-version read/write checks and counted runtime log errors as failures. Before the fix there were 10 SCRIPT ERROR entries. Afterward all 130 puzzle checks passed with no error logs.

## Current verification

| Item | Result |
|---|---|
| Core / save recovery | 88 passed |
| Character actions | 38 passed |
| Combat | 45 passed |
| Defense | 51 passed |
| Puzzles | 130 passed, including 30 bypass attempts without a pin and malformed-version reads/writes |
| Total | 352 automated checks |
| Full route | Actual input completed the whole new puzzle from the wake-up point and exited, without teleportation or directly granting puzzle progress |
| Graphics | Rendered checks of the pump room, valve platform, east stairs, locking pin and open gate |
| Final independent change review | Reviewed 8f79ed3..4ed0904. No Critical/Important findings. One Minor save-validation issue was reproduced and fixed |
| Windows export | The final v0.5.0 executable passed the full route with exit code 0 and no script errors in the log |

See game/README.md for how to run checks. Tests use testing=true or a separate test save and do not write to the player's normal save.

The native moving bridge and gate use [Godot AnimatableBody2D](https://docs.godotengine.org/en/stable/classes/class_animatablebody2d.html). Added checks exercise their actual movement and collision.

## Implementation trade-offs

- W1 shows the complete bridge/gate relationship. The entrance first gives the exit direction and local fault. This fits the existing 1280×720 camera, at the cost of showing the full gate a little later.
- Migrated completed saves continue from the old exit checkpoint, preserving earlier progress and unlocking the new puzzle. Players must complete the newly added section.
- Geometry and instructional graphics are functional placeholders. Blind testing remains outstanding. The target is still 8–12 minutes. Automated run time cannot establish human play time.
- Physical tests cover the listed combinations. They cannot mathematically prove every input sequence. Real system focus, controls on different devices and power loss during a save still need hardware/manual validation.

## Final delivery and review

Independent review ran 127 additional probe assertions, including 32 jump/dodge rushes onto the bridge from the farthest legal diverter interaction point, Continue/New Game during motion, and E before and after pause. No bypass, embedding on switch, stranding under the bridge or lost recovery state was reproduced. The malformed-version issue was fixed. No review issue was intentionally deferred.

Final verification: successful project import, 88 + 38 + 45 + 51 + 130 = 352. The full route passed both in source and in the delivered EXE. Six actual rendered views were inspected. The tests exited with code 0. Logs were also checked for SCRIPT ERROR / ERROR: to catch engine errors that test return values alone could miss.

Delivery is in builds/EchoesOfContinuance-v0.5.0/ in the project, with a ZIP of the same name containing play instructions, the Godot license and third-party notices. Earlier demo packages were retained. The code remained in the codex/opening-demo worktree without a merge or push.

Final EXE SHA256: DE08651D15F7BA96F7959265481C19C153192B57FF6B6905B5532EBAB10EAF3C.
