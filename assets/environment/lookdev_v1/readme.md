# Environment visual development v1 (2026-10-26)

These studies establish the background direction and the protagonist's resolution. They are reference images. The directory's `.gdignore` excludes them from Godot imports.

## Lead programmer's decisions (2026-10-26)

- **Protagonist resolution.** Increase Elias's height from 88 to 120 px. Export the same high-resolution drawings with a finer pixel grid. See `elias_res/`. Re-export enemies at the same relative scale: about 65 px for a patrol hound and 130 px for an elite.
- **Canvas.** The 1280×720 world canvas matches the main v0.28 viewport. One art pixel occupies one canvas pixel.
- **Present backgrounds.** Follow `frames/target_frame_present_a.png`: decaying industrial buildings, encroaching plants, failing amber emergency lights and a ruined city in the fog.
- **Memory.** Design of this layer is the next step.
- **Branch.** Continue on jlv/demo.

## Matching the background and character pixel scales

When generating each background piece, have the model draw a 120 px Elias on the left for scale. Divide the height of the Elias copy in the image by 119 to get the pixel grid size. Snap the background to native pixels on that grid to match Elias. The script is `scripts/snap_module.py`.

Drawing rules:

- **Background plane** (walls): omit outlines, lower contrast and keep values dark.
- **Walkable plane** (floor and props): use Elias's outline color, `#181615`.
- **Glow:** amber only.
- **Excluded colors:** the art bible rules out cyan, blue, magenta, red and bone white.

## Files

| Path | Contents |
|---|---|
| `prompts/` | Generation prompts. `0_common.txt` is their shared opening. |
| `refs/ref_elias120_x3.png` | Elias scale reference, 120 px enlarged 3×. |
| `raw/` | Original Codex outputs, two each for walls, floor, props and distant scenery. |
| `pieces/` | Snapped walls and floor, and props separated into individual pieces. |
| `frames/` | Target frames a and b, and before-and-after comparisons with v0.28. |
| `elias_res/` | Comparisons of Elias at 88, 120 and 132 px, plus sample frames at 120 px. |
| `hound65/` | Sample patrol hound frames at 65 px. |
| `scripts/` | `snap_module.py` (grid alignment), `compose_mock.py` (target assembly), and `run_lookdev.sh` (generation). |

The scripts use paths from the temporary working directory. Change them to repository paths when building the production kit.
