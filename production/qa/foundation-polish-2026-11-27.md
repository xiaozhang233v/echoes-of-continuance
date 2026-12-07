# Foundation correction and repair of the black obstruction at the opening's left edge

Date: 2026-11-27.

Playtest feedback reported that the previous procedurally drawn blocks lost the original texture detail and the opening had a black-hole-like obstruction on the left.

## Corrections

- The black shape was R1's `fg_heap_a.png` foreground scrap silhouette, incorrectly anchored at `ground + 120`, z=30. It covered the front of the foundation. Floor collision was present. Removed this decoration while retaining all other foreground elements and colliders.
- `FoundationFace` now reads the original Present/Memory `floor_slab_a.png` and crops textures at native pixel scale, preserving cracks, flaking, stains and grain without regenerating or overwriting the source PNG.
- Stable world-coordinate seeds vary sample width, staggered joints, horizontal mirroring and slight brightness from 0.94–1.05. Surface shading adds only about ±1.2% low-intensity variation.
- The floor's top edge still uses original art. The foundation base stays opaque to prevent transparent texture specks revealing holes in the background.
- Adjacent slab/fill sections share a layout before clipping, with continuous samples across seams. Both layers share the layout and sample their respective source materials.

## Actual window comparison

Before images come from the isolated project after the November 25 obstacle polish. After images come from the upload project. Camera, character position and crop are the same.

| Before | After |
|---|---|
| ![Simplified foundation and left-side black silhouette](evidence/foundation-polish-2026-11-27/before/present-floor.png) | ![Original detail retained and obstruction repaired](evidence/foundation-polish-2026-11-27/after/present-floor.png) |

Full frames: [Present](evidence/foundation-polish-2026-11-27/after/present.png), [Memory](evidence/foundation-polish-2026-11-27/after/memory.png).

## Verification

New `foundation_texture_checks.gd` covers original sampling bounds, pixel scale, coverage area, nonoverlapping panels, layer registration, slab/fill seam continuity and the erroneous R1 foreground obstruction, totaling 2298 checks.

See the [results JSON](evidence/foundation-polish-2026-11-27/final-results.json) for final regression and the [upload verification report](demo-upload-2026-11-27.md) for overall upload verification and the known baseline comparison issue.

This change covers foundation rendering, surface shading, R1 foreground decorations and verification scripts. Player movement, jumps, slide, enemies and level collision parameters are retained.
