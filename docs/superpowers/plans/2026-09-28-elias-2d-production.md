# Elias 2D production plan · Full-body keyframes first

2026-09-28: The user rejected the original parts-first plan and the previous implementation was retired. Follow the revised requirements below.

## Stage one: Drawing and static review

- [x] Inspect the previous art and implementation. Record independent scaling, guessed anchors and missing anatomical key poses.
- [x] Disable the old animation entry point and retain the files for traceability.
- [x] Draw candidate standing/ready proportions for the simplified character (still awaiting approval).
- [x] Draw an initial set of eight walking key poses. Separate the two support half-cycles and correct the passing poses.
- [x] Draw running key poses separately. Distinguish support from flight and correct the left foot's cushioned landing point.
- [x] Draw initial full-body key poses for takeoff/landing, dodge, attack and supporting actions.
- [x] Inspect each drawing, record issues and full prompts, and provide a single static review entry point.
- [x] Correct major issues including head/body proportions across sheets, walking arm motion, dodge transitions and elbow bend during the slash. Weapon and armor fine lines remain for final unification.
- [x] Following the user's direction to continue and feedback on proportions, correct keyframes before drawing in-betweens and complete two visual reviews. Final art acceptance follows separately.

## Stage two: Continuous movement (current review draft faces right)

- [x] Standardize the character canvas, sole baseline and size. Fix major proportion drift and whole-frame jumps caused by selecting the rear boot by mistake.
- [x] Draw actual in-betweens and define exposure, loop seams and endings: 11 actions, 90 unique drawings, 110 frame appearances.
- [ ] Align world movement speed with support-foot placement to prevent foot sliding.
- [ ] Add final scarf follow-through and dodge trails. Full-body breathing frames and separate slash and pulse effects are already available.
- [x] Calibrate hits, hitstop and recovery. The player supports 0.25× speed, frame stepping and keyframe comparison.

## Stage three: Engine assets (after continuous-motion review)

- [ ] Draw separate left-facing assets for asymmetric equipment.
- [ ] Import into Godot and check transitions, collisions, center of mass and trigger events.
- [ ] Preserve body position and momentum in cross-layer effects. Effects must never conceal movement errors.

Stage-one pose sketches do not automatically qualify as accepted animation. Previous numerical tests are inapplicable to art acceptance at this stage.

