# Elias 2D character and animation production spec · Keyframes first

2026-09-28 revision: The user observed poor proportions, misaligned parts and unnatural walking in the parts-based animation, and explicitly requested key drawings for every action before animating. This requirement supersedes the previous parts-first approach.

## Goal and chapter

A team of five with no professional artist will make a roughly ten-minute "First Breach of the Middle Core" slice: 0–2 minutes to breach the boundary, 2–6 minutes for a cross-layer maintenance-hall puzzle, 6–9 minutes for combat and escape through a shaft, and 9–10 minutes at the inner overlook. The full story comes later.

Current deliverables are the character proportion baseline, full-body key pose sketches, action list and a static review entry point. The sketches do not constitute continuous animation, a precise frame sequence or game-importable assets.

## Character conventions

- Elias is a middle-aged man with short unruly hair, graying temples, stubble and a lean athletic adult build. Aim for about 7–7.5 heads tall and visually review the actual drawings.
- Charcoal industrial clothes, short beige scarf, simplified off-white worn shoulder and knee guards, a brown belt and a few pouches. Limit small textures and straps to prioritize silhouette.
- The anatomical right hand holds the Arc Cutter. The right forearm is bare and the left forearm has a mechanical bracer. Retain the short handle, round hub, slotted cutter head and cyan light strip.
- Draw the complete body pose in one pass. Keep the same head, rib cage, pelvis, limb lengths and weapon size. Never scale individual body parts to fit the picture.
- The first pass faces right. Asymmetric left-facing equipment needs separate drawings later. Mirroring does not complete the left-facing assets.

## Production order

1. Draw the full-body proportion reference and inspect standing and ready poses and equipment side.
2. Draw full-body keyframes for each action. Record support foot, pelvis height, center of mass and weapon grip.
3. Review poses side by side. Check anatomy first, then motion causality and silhouette. Return issues to the drawings for correction.
4. Add in-betweens, holds and acceleration only after the user's keyframe review. A generated pose sheet cannot be used directly as a looping sprite.
5. Reserve hybrid animation for controlled secondary effects such as the scarf, breathing and weapon trails. Reviewed body poses determine primary weight-bearing, hits and landings.
6. Finally crop to a common canvas, mark sole and body references, integrate with the engine and check speed, collision and transitions.

## Slice action scope

Armed idle, natural walk, run, takeoff through landing, short dodge, basic slash, left-arm shove, left-bracer pulse, light hurt, death and terminal interaction. Successful and failed layer switches use separate effects without resetting body pose, position, direction or momentum.

Both walking half-cycles include contact, down, passing and up. Running must be drawn separately with a flight phase. Attacks must show anticipation, drive from the floor, contact, follow-through and recovery. Moving the arms alone is insufficient.

## Review criteria

| Check | What to look for |
| --- | --- |
| Proportions | Head/body ratio and limb lengths stay consistent across frames. Foreshortening has a visual basis |
| Connections | Shoulder to elbow to wrist, and hip to knee to ankle, form continuous chains. No extra limbs or detached hands or feet |
| Gait | Walking always has support. The support foot passes the body from front to rear, the swing foot lifts visibly, and the same foot cannot make two successive contacts |
| Center of mass | Support corresponds to the pelvis dropping and rising. Jumping, landing and dodging show push-off and cushioning |
| Equipment | The right hand holds the handle and the left bracer stays on the correct side. The weapon cannot change shape or switch hands without cause |
| Hits | The ground, hips, torso and wrist form a chain of force. Distinguish the contact frame from follow-through |
| Asset state | Distinguish sketch, needs correction, reviewed and ready to animate. Successful generation and numerical checks cannot replace art acceptance |

Retain all original models, references and generation records. Use built-in imagegen to draw and correct images. Local scripts only verify files, take read-only measurements and create review pages. They cannot replace drawing the character.

