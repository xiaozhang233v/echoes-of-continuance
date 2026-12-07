# Elias three-hit attack redraw design (2026-11-04)

Status: draft awaiting the lead programmer's confirmation.

## Intent

Lead programmer's 11-03 playtest feedback: the attacks look implausible. Use three-part weapon attacks in comparable games as a reference. All three existing hits are straight-arm lunges, with the entire swing arc communicated by effects. The weapon only lifts after hit 1, and it nearly disappears in the thrust on hit 3. These problems originate in the drawings and require a redraw.

## Scope

**Included:** New drawings, timing, hit positions and effects for `attack_1`, `attack_2` and `attack_3`.

**Excluded:** Run stops, jumps and double jumps (reconsider after seeing the attacks), aerial slash, plunge, sheathing, armed idle, attack bindings, damage and combo windows.

**Constraints:** Preserve Elias's design, consistent weapon size and responsive input. The three hits must have distinct timing. The finishing pose may hold, but anticipation must feel responsive.

## Options

| Option | Trade-off | Decision |
|---|---|---|
| Rearrange current drawings | Uses no quota, but leaves the straight arms and missing swing arcs | Rejected |
| Redraw attacks only for now | Bounded quota and an early check of consistency between new drawings and old frames | **Selected by the lead** |
| Redraw all actions | Most consistent style, but roughly doubles quota and proportion-calibration work | Decide after seeing results |

## Action design

The lead specified on 11-04 that hit 1 has no draw-from-sheath. From Elias's perspective, hit 1 cuts upper right to lower left, hit 2 sweeps horizontally left to right, and hit 3 chops vertically. Avoid thrusts. Elias faces screen right: his right side is nearer the camera and his left side farther away.

Each finishing pose starts the next hit. The Arc Cutter swings across the body from one side to the other on every hit. The body rotates and weight shifts to drive the motion.

| Hit | Name | Weapon path | Finishing pose | Notes |
|---|---|---|---|---|
| 1 | Upper-right to lower-left diagonal cut | Above near shoulder → across front → below far hip | Weapon at far waist, head pointing behind | Starts armed, no draw frame |
| 2 | Left-to-right horizontal slash | Far waist → around front at chest height → behind near side | Weapon on near side, head pointing behind | Chest rotates from facing away from the camera to facing it |
| 3 | Vertical chop | Raise overhead → step in → chop straight down to floor level | Deep crouch, heavy recovery | Longest anticipation, ends in armed idle |

Entering hit 1 from idle switches the weapon directly from back to hand, concealed by a single smear drawing.

## Timing

On 11-04 the lead requested a longer interval between hits. Hold the final pose of each hit before transitioning. Hit 1 stops at the character's left in the starting pose for hit 2. Hit 2 stops behind the character's right side. Total duration increases by about 15 ticks over the original design.

| Hit | Total ticks | Hit starts | Active duration | Finishing hold | Forward travel (art pixels) |
|---|---|---|---|---|---|
| 1 | 34 | 9 | 4 | 16 | About 12 |
| 2 | 29 | 5 | 4 | 16 | About 10 |
| 3 | 38 | 15 | 6 | None | About 14 |

Between hits 2 and 3, separately drawn transition frames lift the weapon overhead over about 12 ticks. Draw the weapon thicker. Extend the arms and lengthen the stride in hits 1 and 2. Move the combo window later into the finishing hold, tune exact values in-game and recheck combat tests. Remeasure hit positions from the drawn weapon. Hit 2 points toward the camera in the art, while the hitbox remains in front of the character.

## Art method

- Draw one row per hit with 6 key poses per row. Hit 1 omits the draw frame and uses only 5 drawings. Produce 2 candidates per row.
- Follow `sprite-gen` and the existing `sprite-request` format: magenta background, identity reference `key_A_cut.png` and weapon reference `S2_arc_cutter.png`.
- Add in-betweens as needed, favoring a few clear frames. Redirect the existing `crescent` effect to match the arcs and add ground dust on hit 3.
- Match proportions to `idle_armed` using the head template.

## Approval points

1. **After generation and before pixelation:** Show the lead candidate rows and continue after selection.
2. **After export:** Show the lead GIFs and in-engine motion to decide whether to redraw further actions.

## Acceptance

- Pass `combat_checks`, `defense_checks`, `hound_interaction_checks`, `variant_and_feel_checks` and `plunge_pulse_checks`.
- Full regression results meet or exceed baseline.
- Retain real window captures and a three-hit GIF.
- Obtain the lead programmer's playtest confirmation.
