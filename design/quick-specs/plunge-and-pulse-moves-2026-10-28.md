# Quick Design Spec: Elias plunge and pulse (G14)

**Type**: Addition
**System**: Elias combat moves ↔ five mechanical hounds
**GDD Reference**:
- `design/gdd/enemies.md`: C1 rules 3, 6–8, 12. C2 bulwark and arc hound. C3 handler. The slice has no handler, so its antenna is deferred.
- Elias has no separate GDD. Use the `design/game-brief.md` kit (ranged pulse) and design §11 ("limited ranged pulse with automatic or station recharge").

**Follows**: G14 of `design/quick-specs/hound-interaction-pass-2026-10-28.md`
**Date**: 2026-10-28
**Status**: Lead approved on 2026-10-28 (inputs: airborne ↓/S + J and L, auto-aim, 3 charges, regenerate 1 every 2.5 s).

> **2026-11-04 slice update**: The slice disables aerial slash and plunge. Pulse remains available. Plunge rules here remain for regressions with `air_moves_enabled` enabled and are not part of the current slice controls or completion requirements.

## Change Summary

- **Plunge:** Hold ↓/S in midair and press J. Hover in anticipation for 8 ticks, then fall straight down at 1023 px/s. On landing every dog in the ±72 × 48 px box takes 2 damage. Landing on a dog's head bounces Elias upward.
- **Pulse:** Press L on the ground. Fire a bolt on tick 9, automatically aiming at the nearest dog for 1 damage. The HUD shows 3 charges, with 1 restored every 2.5 s.
- **Hound reactions:** Both moves use existing `take_hit`. Armor, vulnerability windows, dormancy and corpses follow existing rules, without changing hound stats.

## Motivation

- **Pulse in the GDD:** Arc hound: "finish it with a ranged pulse". Bulwark: "pulse is ineffective from the front". A ground attack from behind can hit the handler's antenna without using plunge.
- **Brief and audit:** Ranged pulse is the last unimplemented move in the brief's fixed kit. Audit matrix B lacks both columns.
- **Player experience:** Currently the arc hound can be killed only up close, leaving Elias in its arc field. The game teaches "don't finish it in melee" but gives no way to act on that advice (MDA: Challenge).
- **Why auto-aim:** The bracer fires 96 px above ground. Dog hurtboxes are only 51–53 px tall (bulwark 82 px). A horizontal bolt would miss every dog.

## Design Delta

- **Current GDD C1 rule 12, "Heads":**

  > You can jump over an enemy but cannot stand on its head. Landing on top slides you off to one side. Sliding off does not count as grounded.

  Append: "A plunge onto an enemy's head scores a hit. Elias bounces up, then lands or slides off under this rule."
- **Current GDD C2 bulwark, "Frontal immunity":**

  > Melee, shove and pulse are ineffective from the front and can neither move nor stagger it.

  Change to "Melee, shove, pulse and plunge are ineffective from the front..." and append: "For plunge use the side of its centerline where Elias lands. An exact center hit counts as front. For pulse use the direction the bolt came from."

## New Rules / Values

### Inputs

- **New actions:** Bind `move_down` to S and ↓, `pulse` to L.
- **Priority:** One action per frame: interact E > switch Q > slide Shift > shove K > pulse L > attack J. Plunge is a type of attack.
- **Pause card:** Add "Airborne S/↓ + J: plunge" and "L: pulse (3 charges, automatic recharge)".

### P1 Plunge

1. **Input:**
   - Requirements: airborne, not sliding off a hound's head, controls available, no attack in progress (aerial slash must have reached cancel_from at tick 11). Hold ↓ and press J to plunge.
   - Without ↓: still aerial slash, G2 unchanged.
   - ↓ + J on the ground: normal first hit.
   - One plunge per airtime. Only ground contact resets it. The bounce does not count.
2. **Anticipation `plunge_start` (8 ticks):** Zero velocity, suspend gravity and hover in place. A hit during this phase cancels the plunge.
3. **Descent `plunge_fall`:**
   - Drop vertically at 1023 px/s (manifest `plunge_fall_speed` 2045.45 ÷ 2), no horizontal velocity.
   - No turning or cancellation.
   - Q does not interrupt the plunge. Impact hits enemies in the new layer.
   - A hit during descent cancels plunge, plays normal hurt and resumes normal falling.
4. **Landing `plunge_land` (26 ticks):**
   - Resolve hits on the landing tick. Center the box on the soles, extending 72 px to either side and 48 px upward from ground. Each dog in the box takes one hit for 2 damage.
   - Lock until tick 14 (cancel_from). Then allow move, jump, slide and attacks.
   - Landing grants no invulnerability.
   - Keep existing landing shockwave, dust, debris and camera events.
5. **Head impact:** If descending feet touch a living enemy's top, resolve one landing hit that tick with the same box and values (the impacted hound is always inside). Then:
   - Bounce Elias upward at jump speed × 0.7, reaching about half jump height (about 53 px).
   - Play `jump_rise` → `jump_apex` → `jump_fall`, without `plunge_land`.
   - After bouncing, allow normal horizontal movement, aerial slash and double jump if available. No second plunge in this airtime.
   - On landing on another head, slide off per C1-12.
6. **Pit:** Plunging into a pit results in normal death. That choice belongs to the player.

### P2 Pulse

1. **Input:**
   - Requirements: grounded, off hound heads, able to act, neither attacking nor shoving, at least 1 charge remaining.
   - Direction held on L turns Elias first, as for shove.
   - Airborne L has no effect and is not buffered.
2. **Clip `pulse` (25 ticks):**
   - Stand still. Horizontal velocities in the manifest are all 0 and ground velocity decays to 0.
   - At tick 9 (`fire` event), shoot and spend 1 charge simultaneously.
   - From tick 14 (cancel_from), allow moving, jumping, sliding and attacking.
   - Interruption before tick 9 (hurt, pin, shock) neither fires nor consumes a charge.
3. **Bolt:**
   - **Origin:** `fire` event point (66.1, −96) art px, mirrored with facing.
   - **Speed and range:** 818 px/s (manifest 1636.36 ÷ 2), lifetime 30 ticks, range about 409 px.
   - **Auto-aim:** Choose direction on firing, then fly straight without steering.
     - Candidates: hittable, awake enemies in the same layer (exclude dormant dogs). The hurtbox center must be ahead of Elias, within 409 px of the origin, between 45° below horizontal and 20° above it, with no wall or smoke blocking line of sight.
     - Aim at the nearest candidate's hurtbox center. With no candidate fire horizontally.
   - **Visual:** Rotate bolt art along flight direction. Ignore scene lighting as shells do.
   - **Collision:**
     - Dissipate on walls or ground in this layer, with only a cyan flash.
     - Resolve the first hittable enemy and disappear without penetration.
     - Pass through corpses, arc fields, smoke and shells (smoke blocks aiming only).
     - Disappear when Elias switches layers.
4. **Charges:**
   - Start full at the maximum of 3.
   - Below 3, a timer runs continuously and restores 1 every 2.5 s. Firing does not restart it.
   - Switching and taking damage leave charging uninterrupted. Respawn restores full charges.
   - L at zero charges makes no attack. The HUD's three arcs flash twice with the same muted blink as a refused switch.
5. **HUD:** Add a small three-segment ring to the right of the Anchor ring. Cyan segments are charged, dark ones empty. The recharging segment gradually brightens.

### P3 Reactions by hound type

- **`from` argument:** Pass Elias's soles for plunge and the bolt origin for pulse. It determines bulwark front/rear, hound facing and recoil direction.
- **All reactions use existing rules.** Each cell is explicit for test comparison.

| Hound · state | Plunge (2 damage) | Pulse (1 damage) |
|---|---|---|
| Patrol: guard, chase, wait for slot, tell, pouncing, recovery, search | Lose health, enter hurt, recoil, interrupt tell | Same. On a distant hit while guarding, chase after hurt ends |
| Patrol: weakness window (whiff, shocked) | Lose health without hurt or recoil. Hitstop +2. Slow motion for the encounter's first weak hit | Same |
| Patrol: pinning Elias | — Elias cannot attack while pinned | A bolt already in flight hits normally and releases the pin under existing rules |
| Patrol: dormant | Deflect: white spark 0.6, dog white flash 0.3, no damage or wake. Elias skips deflect and lands or bounces normally | Bolt disperses on contact with white sparks, no damage or wake. Excluded from auto-aim |
| Patrol: dead/overload | Pass through (G13) | Pass through |
| Scout: any state | Shatters with kill feedback | Shatters with kill feedback |
| Arc hound: normal, charging, discharging | Lose health, hurt, interrupt discharge. A kill leaves an arc field with Elias inside (GDD intent: avoid melee kills) | Lose health, hurt, interrupt discharge. A kill beyond 76 px leaves Elias outside the field |
| Gun hound: normal, stationary tell, volley | Lose health, hurt, interrupt volley | Same |
| Gun hound: reload weakness | Lose health without entering hurt | Same |
| Bulwark front (landing point or incoming direction on shield side) | Ineffective: block when calm, shield spark and light when busy (G7). Elias lands or bounces normally | Bolt disperses against shield with same shield response |
| Bulwark rear | Lose health, vent sparks and steam. Play vent_hurt when calm, retain clip when busy (G8) | Same |

### Feedback tuning

| Situation | Hitstop | Shake | Effects |
|---|---|---|---|
| Plunge hit | 7 (+2 on weakness, 8 on kill) | 0.45 (+0.25 on kill) | Sparks 1.4, debris 0.8 |
| Plunge miss | — | Manifest camera event only | Existing landing impact |
| Plunge blocked (shield, dormant) | 2 | 0.12 | White sparks 0.6 |
| Pulse hit | 2 (+2 on weakness, 8 on kill) | 0.12 (+0.25 on kill) | Sparks 0.5, cyan flash 0.06 s |
| Pulse blocked | — | — | White sparks 0.6 |
| Bolt hits wall or expires | — | — | One cyan flash |

### Edge cases

- **Plunge close to ground:** Allowed, retaining the 8-tick hover.
- **Sliding off a hound head:** Neither plunge nor pulse is available, preventing repeated plunges off the same dog.
- **Two dogs in the box:** Both are hit, once each.
- **Landing on bulwark's exact center:** Counts as frontal.
- **Point-blank fire:** If an awake dog's hurtbox reaches under the bracer (horizontal extent intersects the area from Elias's centerline to the muzzle, with its top below the muzzle and above his soles), the bolt cannot descend far enough. Hit immediately on the firing tick, at its top edge. Implementation clarification, 2026-10-28.
- **In Memory:** Both moves work normally, with no enemies to hit.
- **While paused:** Ignore input.

### New tuning parameters (all exported with defaults)

| Location | Value | Safe range | Effect |
|---|---|---|---|
| player | `plunge_damage` 2 | 1–3 | How quickly plunge dismantles a hound |
| player | `plunge_reach` (72, 48) | x 40–110, y 32–64 | Landing range |
| player | `plunge_bounce` 0.7 | 0.5–0.9 | Head-impact bounce height |
| player | `pulse_damage` 1 | 1–2 | Shots needed for a ranged finish |
| player | `pulse_charges` 3 | 2–4 | Sustained ranged pressure |
| player | `pulse_recharge` 2.5 s | 1.5–4 | Frequency of ranged use |
| player | `pulse_aim_down` 45°, `pulse_aim_up` 20° | 30–60°, 0–30° | Auto-aim tolerance |
| world | `plunge_hit_stop_ticks` 7, `plunge_trauma` 0.45 | — | Plunge impact weight |
| world | `pulse_hit_stop_ticks` 2, `pulse_trauma` 0.12, `pulse_spark` 0.5 | — | Pulse impact weight |

Read plunge speed, bolt speed and lifetime from the manifest. Fallbacks when absent: 1022.7 px/s, 818 px/s and 0.5 s respectively.

## Affected Systems

| System | Impact | Action Required |
|---|---|---|
| Elias `player.gd` | Add plunge and pulse states, charges, bounce | Change code |
| `elias_visual.gd` | Map plunge_start → plunge_fall → plunge_land, pulse, jump_rise after bounce | Change code |
| `slice_world.gd` | Bind S, ↓ and L, dispatch by priority, resolve plunge, spawn bolt, pause card | Change code |
| Bolt | New `game/player/pulse_bolt.gd` | Add |
| `slice_hud.gd` | 3 arcs | Change code |
| Hounds: hound, variant, bulwark | Use existing `take_hit`, fill gaps only | Little or no change expected |
| FeelFx | Use existing `flash_light` for cyan flash | No change |
| GDD `enemies.md` | C1-12 and C2 bulwark | Seek separate approval |
| Art, levels | All clips already exist in the manifest | No change |

## Acceptance Criteria

- [ ] **Plunge input:** Airborne ↓ + J enters plunge. Airborne J alone remains aerial slash. Ground ↓ + J is hit 1.
- [ ] **Anticipation and descent:** Height remains fixed for 8 ticks, followed by falling speed 1022.7 ± 1 px/s and zero horizontal speed.
- [ ] **Landing area:** On landing tick a patrol hound in the box loses 2 health. Beyond 80 px it loses none. Lock for 14 ticks, then movement works.
- [ ] **Head-impact bounce:** Landing on a patrol hound's head removes 2 health. Elias's upward speed is about jump speed × 0.7 and he plays jump_rise without plunge_land. Another ↓ + J in the same airtime does not plunge.
- [ ] **Bulwark:** Landing on rear half deals damage and gives vent feedback. Landing on shield half gives shield feedback without damage. Front pulses deal zero, rear pulses deal 1.
- [ ] **Dormant hound:** Neither plunge nor pulse damages or wakes it.
- [ ] **Scout:** Plunge and pulse both shatter it.
- [ ] **Weakness window:** During patrol whiff or gun hound reload, plunge and pulse deal damage without hurt.
- [ ] **Pulse input:** Ground L plays pulse. Tick 9 spawns the bolt and spends 1 charge. Interrupting before tick 9 spends none. Airborne L does nothing.
- [ ] **Auto-aim:** Hit a patrol hound 200 px ahead. No targeting behind Elias or behind walls. With no target the bolt flies horizontally and dissipates on a wall.
- [ ] **Range:** Bolt disappears after 30 ticks and travels about 409 px.
- [ ] **Arc hound:** Two pulses kill it from more than 300 px away and its arc field cannot reach Elias.
- [ ] **Charges:** After spending all 3, L cannot fire and the HUD flashes. Regenerate 1 after 2.5 s. Respawn refills all.
- [ ] **Hitstop:** FeelFx records 7 on plunge hit, 2 on pulse hit and 8 on either kill.
- [ ] **No regression:**
  - Aerial slash retains G2 hit detection.
  - Three-hit combo, shove, slide and shells are unchanged.
  - All 43 `hound_interaction_checks` and other suites pass.

## GDD Update Required?

Required. Update `design/gdd/enemies.md` C1 rule 12 "Heads" and C2 bulwark "Frontal immunity" using the Design Delta wording above.
