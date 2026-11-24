# Elias Motion Design (v2)

> **Date**: 2026-10-03
> **Why**: the lead rejected walk v1 and idle v1. The walk was mechanical, the body stiff with no rhythm, and the arm swing unnatural. The idle had no living rhythm. The poses did not follow human movement, and there were too few in-betweens.
> **Inputs**: six specialist reviews run in parallel on 2026-10-03: art-director, technical-artist, game-designer, gameplay-programmer, godot-specialist and qa-lead. Their reports were relayed in session and are summarised here.
> **Decisions by the lead (2026-10-03)**:
> - Locomotion and idle are "natural first"; attacks, hurt, dodge, push and pulse stay "clearer first".
> - Frame budget: the standard tier.
> - Movement: walk by default, hold to run; walk about 130 px/s at 1080p.
> - The bracer may be hidden by Elias's own body.
> **Feeds**: art bible §1, §4, §5 and §8 amendments (2026-10-03); `design/assets/specs/elias-assets.md` re-run by `/asset-spec`.
> **Updated**: 2026-10-03 by `/asset-spec character:elias --review full`: §5 idle shoulder cap and fidget entry/resume, §6 jump numbering, recoveries and transitions, §9. Decisions are recorded in `elias-assets.md` "Decisions 2026-10-03".

Units: px at the 1080p tier, where Elias is about 220 px tall and H (one head-height) ≈ 30 px. Ticks are at 60 Hz. Angles use the puppet convention: + is a forward swing, 0 is hanging straight down.

## 1. Why v1 read as mechanical (measured)

- **Spacing.** 8 drawings × 7 ticks plays at 8.6 fps with even holds. The arm and torso channels were triangle waves, so there was no slow-in or slow-out.
- **No foot lock.** The planted foot slid back 8–24 px per hold, unevenly, then snapped. The near-leg step was 42 px and the far-leg step 78 px: a limp. The cause was the far hip joint sitting 18 px ahead of the near one, where in profile the two should coincide.
- **Weight.** Pelvis height came from snapping the lowest sole to the ground. It bobbed about 3 px, with the low and high points one drawing off.
- **No overlap.**
  - Every channel peaked on the same frame.
  - The tool was welded to the forearm, and the head and scarf to the torso.
  - The bracer swung about its elbow because the far upper arm had no pixels and no shoulder.
- **Idle.** One breath every 2 s is 30 a minute, a panting rate. Three drawings popped 1.5 px between holds. The breath warp stretched the torso about 4% while the hands stayed still.

## 2. Method (kept and changed)

- **Kept:** frames are baked offline and played by the manifest player (`src/characters/elias/elias_sprite.gd`). Puppet parts are rotated at about 6× the 1080p tier and downsampled once with premultiplied Lanczos, which keeps the painted outline crisp and meets the art bible §8 1:1 rule. A runtime cutout rig would re-filter the outline at display size and show seams (godot-specialist and technical-artist agree).
- **Changed:** locomotion is generated from continuous gait curves (normative human joint-angle data) instead of typed keys. The planted foot is locked to the ground and solves the pelvis. Secondary parts (tool, head, scarf, bracer fist) follow on damped springs. Non-looping clips interpolate their keys with Hermite splines and stagger the joints.

## 3. Rig v2 (technical-artist)

One pivot table (`art/character_2d/elias/puppet/rig.json`) is read by both the segmenter and the renderer.

| Part | Change |
|---|---|
| head | split from the torso at the top of the scarf wrap; pivot at the neck; sits behind the wrap |
| chest / pelvis | cut along the belt; lumbar pivot; the chest tucks under the belt |
| far upper arm | new: built from the near sleeve pixels (no pad, no cuff); hangs from a far shoulder beside the near one; the bracer hangs 177 px (source) below it |
| clavicle | the near shoulder pivot moves ±10 / −4 source px with the arm swing |
| scarf tail | its own layer, a 2–4 segment spring chain; the only part allowed to stretch (art bible §5) |
| boots | heel and ball pivots (ball at 70% of the sole) |
| hips | both hip joints within 6 tier px in x; the far thigh is filled up to its true hip under the pelvis |
| joints | every child carries a filled fabric disc around its pivot, tucked under the parent, so no gap opens at any angle; only fabric-on-fabric edges are feathered, never outlines |

## 4. Walk (ASSET-003)

- **Timing:** 24 drawings × 3 ticks = 72 ticks = 1.2 s per cycle (100 steps/min).
- **Speed:** stride ≈ 156 px per cycle, so about 130 px/s. The speed is derived from the drawings and written to the manifest; the controller never types it in.
- **Legs:** sagittal curves through normative walking data (Winter; Perry & Burnfield). Near-leg phases, with the far leg half a cycle later:

  | Joint | Phase %: angle |
  |---|---|
  | Thigh | 0: +22, 10: +20, 30: +4, 50: −15, 60: −10, 73: +12, 87: +25 |
  | Knee | 0: 3, 15: 18, 40: 4, 60: 38, 73: 62, 87: 30, 97: 2 |
  | Sole | toe up 14 at heel strike, flat 9–40%, heel rises from 42%, push-off on the ball to −38 at 63%, toe clears in swing |

- **Contact point:** heel at 0–7%, whole foot to 40%, ball to 62%. The contact point is locked in the world and solves the pelvis x and y.
- **Pelvis:**
  - The bob comes out of the foot lock: 5–7 px peak to peak, lowest just after contact, highest at passing. It drops fast and rises slowly.
  - Pelvis tilts ±1.5° and the chest counter-pitches ±1°, each twice per cycle. Lean is 3–5°.
- **Arms:**

  | Arm | Shoulder | Elbow | Lag behind the opposite thigh | Other |
  |---|---|---|---|---|
  | Bracer | 0.6 × the opposite thigh: about −20 to +15° | 12° at the back of the swing to 35° in front | shoulder 6% of the cycle (4 ticks); elbow a further 3 ticks | swings from the shoulder |
  | Tool | about ±10° | 15 ± 4° | — | Arc Cutter world pitch within ±4°; the wrist counters the shoulder at half its angle, 2 drawings late, overshooting 1–2° at each reversal; the tool head dips 1–2° one drawing after each down |

- **Head:** world pitch within ±1°; it cancels 70% of the chest pitch and rides the bob at 0.8×, one drawing late.
- **Scarf:** trails 10–12° behind its rest angle. It swings ±4° per step, 2 drawings behind the bob, and the lower segment ±6° one drawing later. It never trails more than 1.2 H behind the back.
- **Asymmetry:** the tool-side down is 1 px deeper. Amplitudes may differ between sides; timing never does, or it reads as a limp.

## 5. Idle (ASSET-002) and fidget (new)

- **Loop:** 24 drawings × 18 ticks = 432 ticks = 7.2 s. Three layers with different periods keep their peaks apart, so the loop does not tick.
  - **Breath, 2 per loop:** 3.6 s each, about 17 a minute. Inhale 86 ticks, exhale 97, pause 33.
    - The shoulders rise at most 1.8 px (the art bible's 0.06 H near-still cap; decided 2026-10-03) and the head 1.3 px.
    - The arms and tool rise 1.1 px, 6 ticks late. The chest opens 0.5–0.8°.
    - Parts move rigidly; nothing is warped.
  - **Postural sway, 1 per loop:** the body tilts ±0.4° about the ankles and the pelvis shifts ±1 px.
  - **Scarf, 3 per loop (2.4 s):** ±2°, trailing the breath by 10 ticks.
  - **Tool:** the head dips 1° nose-down 8 ticks after each inhale peak.
- **Fidget (heft the Arc Cutter, ASSET-020):**
  - Shape: the shoulder dips 2 px, the tool nose drops 6°, then returns with a 2° overshoot. 8 drawings, 60 ticks (8, 8, 7, 7, 8, 8, 7, 7). The 2 px dip is a gesture, exempt from the idle's 1.8 px cap.
  - When: first after 10 s idle, then every 15–25 s on a seeded random. Never during encounters. Any input cancels it on the same tick.
  - Entry and resume (decided 2026-10-03): it enters only at idle tick 0 (idle_01, the one phase where breath, sway and scarf align), so it can wait up to 7.2 s after the timer. It resumes the idle at tick 60, inside idle_04 with 12 ticks left. Its drawings carry the idle's breath, sway and scarf channels for idle ticks 0–60 plus the heft, so both joins are pose-continuous.
- **Layers:** the same drawings play in the Present and the Memory Layer. The small breath variation is what tells Elias apart from the exactly looping behaviour models.

## 6. Other clips (one-line principles)

- **Run (ASSET-004):** 20 × 2 ticks = 40 ticks.
  - Stance lasts 38% of the cycle, and the flight drawings are not grounded (pelvis 0.25 H higher).
  - Lean 10–12°, with the head countered by −6°.
  - Bracer elbow 85 ± 10°, shoulder ±35°. Bob 8–12 px.
  - Speed ≈ 386 px/s, derived from the stride.
- **Jump (ASSET-005):**
  - The scarf and the bracer arm drag behind his velocity. The knees tuck one drawing after takeoff.
  - Add an apex-hang drawing and a landing-compression drawing: 10 drawings (ASSET-005).
  - Soft land plays 08 → 10; hard land plays 08 → 09 → 10 (09 is the compression, hard only).
- **Dodge (ASSET-006):** counter the head −15° against the 30° lean. The pelvis travels a low arc 0.4 H down. The glide gets 2 drawings; the first is a low crouch with the back shin trailing (at 0.4 H the back knee stays well above the ground).
- **Attacks (ASSET-007 to 009), push and pulse:**
  - Keys stay clear and timing-critical.
  - Joints fire in sequence one drawing apart: hips, chest, shoulder, elbow, tool.
  - Add one easing in-between to the wind-up and one to the recovery; keep the contact hold.
  - The swing stays in the picture plane and the smear carries the arc.
  - **No encounter idle** (decided 2026-10-03): every recovery (attacks, push, pulse, dodge, hurt) ends on the exploration idle_01 pose, so `exit: idle` has no pose pop.
- **Transitions** (drawings / ticks):
  - Walk start 2/8, landing on walk_01.
  - Walk stop, two variants: `walk_stop_a` 2/12 ends with the far foot forward (idle's arrangement); `walk_stop_b` 3/18 adds a lift-and-place drawing so the far foot steps forward, with no slide. The support leg goes in the manifest `enter`, never in the name.
  - Run stop 3/18, one variant, far foot forward.
  - Turn 2/6 as 3 + 3 ticks.
  - Soft and hard landings reuse the jump frames.
  - Animation never delays movement: velocity and facing respond on the input tick, and any locomotion drawing can be cut.

## 7. Runtime data (gameplay-programmer)

- **Manifest, per clip:** `drive` (time | distance), `stride_px`, `authored_speed`, `rate_range`, `markers` (contact_r, pass_r, contact_l, pass_l), `events` (footstep, dust, land), `exit` and `cancel_from`.
- **Manifest, per step:** `root_x`, `stance`, `foot`.
- **`EliasSprite`:** `advance_distance(dx)`, `play_synced(id)`, `foot_lock`, `anim_event` and `marker_passed` signals.
- **Locomotion clips** advance by the distance actually moved, so they cannot moonwalk.

## 8. Acceptance (qa-lead)

- The pipeline prints observations; the lead's review decides.
- **Blocking thresholds:**
  - **Feet and body:** stance foot slide over 3 px; pelvis bob under 1%; a knee or elbow bent backwards; an arm swinging with its same-side leg.
  - **Spacing and seams:** any point moving more than 1 H between drawings; a loop seam over 1.5× the largest in-cycle step.
  - **Model and lights:** more than 3 cyan lights; model-sheet drift over 0.15 H.
- **Evidence:** `production/qa/evidence/asset-NNN-<clip>-v2-*`. The lead watches 3 loops at 1:1, then at 50%, then frame by frame, and once as a silhouette.

## 9. Open

- No movement GDD: acceleration, deceleration and landing-lock numbers in §6 are proposals (game-designer).
- Engine items (godot-specialist):
  - Set the physics tick explicitly to 60 in `project.godot`.
  - The base viewport is still 1100×680, so nothing is 1:1 at 1080p until the base matches the 1920×1080 tier.
  - Keep the drawn sprite on whole pixels.
- A side-on reference walk video would help the lead's review (qa-lead); the repo only has still references.
- From `/asset-spec` 2026-10-03 (details in `design/assets/specs/elias-assets.md`):
  - Pipeline prerequisites: the manifest purge bug, §7 fields and `sequences`, and the `EliasSprite` §7 API (Production method).
  - The idle's estimated largest step (≈ 0.6 px) is above the art bible's 0.5 px idle exemption; measure at export.
  - Stop `enter` windows must keep the free foot's cut under the 1 H spacing limit (gameplay-programmer).
