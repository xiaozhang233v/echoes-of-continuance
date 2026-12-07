# v0.9 Scene revision review

## Scene construction

The three depth planes preserve two background layers and the character foreground. The medical area, lab, interior corridor and hydraulic shaft remain enclosed rooms. The exterior city appears only through the exit observation window. Room, equipment, site and structural anchors correspond in both layers.

Present has four slopes with actual collision: rubble in front of the collapsed wall, the fallen carrier's face, the surviving foot of the west service ramp, and remnants of the collapsed east stairs. Memory has two revisions: a short slope at the transfer entrance and a continuous west service ramp. East retains its stairs to vary the walking rhythm within the same scene.

In Memory TR-02 shuttles along a fixed track, stops at both ends and carries the player. Present places the broken rail and fallen carrier in the same location. The fallen carrier outline matches its slope collision. The floor below is intact in Memory, making the shuttle an optional route. The platform does not transport anyone through time. Operating it cannot rewrite the other era.

Foreground reinforced concrete, twisted ducts, fallen housings, cables and railings have top faces, side faces, breaks, shadows and contact with the ground. In Memory their counterparts are intact equipment casings and protective structures. Debris never bridges a gap visually. Low objects remain visible, while tall occluders clear sight lines to the character and interactions.

The background adds perspective floors and inner walls to equipment recesses, plus screens, fasteners, feet, cable trays and vents. Memory fans and screens run continuously. Present maintenance equipment returns with power, while the prototype area stays isolated. Drips appear only near damaged pipes.

## Inspection and subsequent fixes

| Finding | Fix and verification |
|---|---|
| Old steps required jumps, while drawn debris had no physical slope | Used convex polygon slopes and drew from collision vertices. Verified actual travel uphill and downhill, stopping and ground contact on descent |
| New debris might bypass story obstacles | Limited Present slope heights to 54, 24, 30 and 32 px. Checked the collapsed wall, W1, E2 and the existing hydraulic lock route |
| Applying the old broad transparency to low foreground debris made it hard to see | Separated opacity for tall occluders and low debris. Landing points still check actual floor in the current layer |
| New wall surface covered the medical sign | Adjusted draw order for decoration and signs and rechecked final screenshots |
| High debris covered east route text | Moved it down to the nearer slab face, retaining its silhouette and text legibility |
| Top and bottom details interfered with the HUD | Darkened both information backings |
| The prototype-area fan in Present incorrectly started with maintenance power | Corrected the power boundary using the scene's original isolation rules |
| Restoring a checkpoint while on the carrier retained platform displacement | Clear cached platform follow only on the first physics frame after recovery. Normal jump-off and switching inertia remain |
| Restoration on certain physics frames registered moving-body callbacks twice | Only when restoring within a physics frame, reattach valid moving bodies to their original physics space and clear pending callbacks. Retain RID, position, velocity and queued target |

The pause fix follows Godot's native callback and space cleanup order. It checks the relative character/carrier positions on the first resumed frame without extending the test wait to hide errors. Sources: [GodotBody2D](https://raw.githubusercontent.com/godotengine/godot/4.7-stable/modules/godot_physics_2d/godot_body_2d.cpp), [CharacterBody2D](https://raw.githubusercontent.com/godotengine/godot/4.7-stable/scene/2d/physics/character_body_2d.cpp).

## Verification scope

- 49 new terrain and shuttle checks: continuous slopes, boarding with an actual jump, docking, carrying in reverse, jumping off, pausing, first-frame recovery, checkpoint restoration and layer-switch collision.
- Existing regressions for movement, combat, defense, hydraulic puzzles, layer mapping, foreground support and interior occlusion.
- The complete real-key-input source playthrough includes boarding and riding, Esc pause/resume, slopes in both layers, hydraulic routing and operation of the load-bearing pin.
- 24 screenshots of both layers and operating states, plus three separate depth-layer inspection images.
- Independent read-only review and a recheck after correction. See VERIFICATION.txt for the final assertion count and exported-build playthrough.

This work refines the existing opening route. The full chapter, later investigation areas and final encounter in the original design are outside this completed pass.
