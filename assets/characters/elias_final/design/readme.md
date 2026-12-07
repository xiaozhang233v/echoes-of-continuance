# Elias design references

Design sources for the final pixel animations and previews of the final set. The character design is v6 with additional in-betweens. A `.gdignore` keeps Godot from importing this directory.

## Identity and proportions

- `identity/S1_idle_cut.png`: stowed idle, with the cutter on his back. Use as the identity reference for all unarmed actions.
- `identity/key_A_cut.png`: key A shows how he holds the cutter and serves as a size reference for the head and body parts.
- **Character details:**
  - About 7.3 heads tall, tousled dark brown hair with one gray-white streak.
  - Charcoal work clothes, short beige scarf, off-white shoulder and knee armor, brown belt and cross-body strap.
  - Mechanical bracer on the far forearm with a cyan light strip.
  - The Arc Cutter has a wrapped handle, circular pivot and slotted C-shaped head. It stays on the back except during attacks.

## Key poses and concepts

- `keys/`: 9 original key-pose images (webp), covering idle, cutter, crouch, slide, double jump, heavy landing, running, drawing, stowing, push and pulse. The same-named PNG files were attached as generation references. `split/` holds the 15 individual poses.
- `concepts/`:
  - `elias_original_concept_sheet.jpg`: the original Elias concept sheet and basis for his design. It was originally stored at the repository root.
  - Attack concepts and prompts: A heavy blow, B agile quick slash, C cutting and D aerial. B was selected for the ground combo and D for air slash and plunge.

## Motion references

- `run_pose_guide/`: running skeleton in 16 phases.
  - Orange marks near (right) limbs, blue marks far (left) limbs, and the cyan dot is the bracer.
  - Arms swing continuously like pendulums opposite the legs.
  - Inverse kinematics solves the support leg. The body rises and falls by about 4 pixels.
- `motion_board/elias_motion_board.html`: motion board on the v6 timeline, with 18 actions, per-tick playback and a timeline.

## Final previews (`previews/`)

| File | Contents |
|---|---|
| `clips/` | GIFs of 34 game clips built only from the strips and `manifest.json` in `../godot/`, using the same composition as the game. `verify_sheet.png` is the overview |
| `all_moves_v6_vs_final.mp4` | All actions, v6 and final side by side, 60 frames/second |
| `run_v6_vs_32_vs_48.mp4` | Run comparison: v6 16, 32 and 48 drawings side by side |
| `run48_0_23.png`, `run48_24_47.png` | Individual drawings of the 48-frame run (first and second halves) |
| `strip_combo.png`, `strip_jump.png`, `strip_slide.png`, `strip_crouch.png`, `strip_death.png` | Combo, jump, slide, crouch and death strips in playback order. Each drawing has its name and tick count; in-betweens are labeled in yellow |

## Pixel specifications

- **Dimensions:** 88 art pixels tall, displayed at ×2.
- **Palette:** one shared 32-color palette (`palette.png` / `palette.json`): 29 body colors, outline #181615, cyan glow #78ecff (only light strips and bolts) and a white hit flash.
- **Outline:** 1 pixel.
- **Consistent size:** each action was aligned to idle. See `size_lineup.png`.
