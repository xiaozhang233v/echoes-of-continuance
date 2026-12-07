# v0.5.1 Mechanism motion and display fixes

Date: 2026-10-05. Baseline: 1a63b36. Environment: Godot 4.7.2, Windows, Compatibility.

## Method

At the user's request, testing moved from Computer Use to real in-engine physics, frame-by-frame input, state checks and native render captures. The temporary on-screen mouse/key panel and key logs from the previous pass were excluded from the production source and this release.

The SHA256 of the original player save matches the pre-test backup. Tests continued to use testing=true or a separate test save. Anomalous physical keycodes injected by a tool did not warrant changes to game input rules.

## Fixes

### Feet sinking into a rising bridge

Reproduction: at the diverter at x3990 or the farthest valid interaction point at x4060, route pressure to the bridge and dodge right. Land on the bridge before it reaches its upper stop. In the original version the visible deck led the actual collision position each frame. The feet penetrated about 6.6 pixels until the bridge reached the top and aligned.

`test_rising_bridge_rider` initially failed from both starting positions. Sampling after the frame's node updates ruled out a false positive from reading an intermediate state when the physics_frame signal fired before the character updated.

Restored [native physics synchronization for AnimatableBody2D](https://docs.godotengine.org/en/stable/classes/class_animatablebody2d.html) to align rendering and collision in motion. Layer switching checks both the current position and the committed next position. Restoring a checkpoint explicitly cancels pending movement, including a move queued while the image remains in its original position. Mechanism rules, speeds and character abilities retain their existing design.

Both reproductions passed after the fix. A native render sample placed the sole at y466.591 and the bridge surface at y466.666, within the normal contact margin.

### Gate obscuring the locking-pin instructions

During motion, the closed gate covered the right ends of LOAD SUPPORT / PIN and ALIGN AT UPPER STOP. Both instructions moved left 55 pixels and were fully visible on re-render.

## Verification results

| Item | Result |
|---|---|
| Core / recovery | 88 passed |
| Movement | 38 passed |
| Combat | 45 passed |
| Defense | 51 passed |
| Puzzle / save / moving bridge | 136 passed |
| Total committed checks | 358 passed, no SCRIPT ERROR / ERROR: |
| Additional motion probes | 72 combinations of raising, lowering, walking, jumping, dodging and reversing. No frame-end penetration in any combination |
| Automated playthrough | Full input-driven route passed without teleportation or directly granting progress |
| Visuals | Checked bridge contact and instructions in the actual graphical engine render |
| Independent review | No actionable problems. Independent reruns passed all 136 puzzle checks and 72 probe combinations |
| Windows v0.5.1 | Full playthrough passed in the delivered EXE, exit code 0, no script errors |

Run the automated checks as described in game/README.md. The new regression is test_rising_bridge_rider in game/tests/pressure_checks.gd. The additional probe remains local at builds/pressure-motion-probe.gd.

This pass fixed and verified reproducible faults. First-time human play and every possible input sequence have yet to be covered. The original puzzle scope was retained.

Delivery: builds/EchoesOfContinuance-v0.5.1/ in the project and a ZIP of the same name. Earlier versions were retained.

EXE SHA256: 3C7D39A494E934AE3351A8717488575A75139492E84D9C4C920DF3B00B05A1FA.
