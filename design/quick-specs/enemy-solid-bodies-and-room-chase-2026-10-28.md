# Quick Design Spec: Solid enemy bodies and persistent room pursuit

**Type**: Addition
**System**: Enemies (patrol hound family and bulwark) + Elias body collision
**GDD Reference**: `design/gdd/enemies.md` — C1 shared rules and common state table
**Date**: 2026-10-28
**Source**: Lead programmer's 2026-10-28 body and pursuit rules. The lead settled edge cases the same day (see "Decisions" below).

## Change Summary

Enemies are solid to Elias and to each other. Nobody can pass through another body or stand on another's head. Once an enemy finds Elias it never abandons pursuit within its room. If Elias enters Memory, it goes to his last position to wait.

## Motivation

- Previously hounds overlapped or passed through Elias. Players could neither read spatial relationships in combat nor rely on body blocking.
- Enemies returned to guard as soon as Elias exceeded `lose_range`. Switching or walking a little farther lost pursuit, removing the pressure of switching (design §2.1).

## Design Delta

Current GDD (C1 rules 3 and 4):

> 3. **Perception:** Guard in place until Elias is detected. Detection requires range and line of sight. Walls and smoke block sight. Once detected: run to attack range → tell → attack.
> 4. **Layer switch:** When Elias enters Memory, enemies immediately lose their target and cancel active tells and attacks. On his return they restart with a tell (v0.3).

The state table returns `CHASE` to `GUARD` when "Elias switches layers or line of sight is lost", and `WAIT` and `TELL` to `GUARD` when "Elias switches layers".

Replace with B (bodies) and C (pursuit) below.

## New Rules

### B. Bodies (new C1-12)

**B1 Solid bodies.** Enemies are solid in their own layer. Elias and enemies block one another, as do enemy pairs. Enemies only exist in Present, so neither collides with the other while Elias is in Memory.

**B2 Nobody pushes another body.**
- An enemy walking into Elias stops without moving him. This also removes the bulwark's current pushing behavior.
- An enemy therefore cannot squeeze Elias against a wall.
- Knockback velocity, shove displacement (K) and stagger displacement all stop on another body without chain pushing or penetration.

**B3 Passable states.** Only bodies in these states allow passage:
- Dead (`DEAD`, including the 3 s overload flash).
- Gone (`GONE`).
- Bulwark falling into the pit (`FALLING`).

Staggered, shocked, hurt, dormant and whiffing bodies remain solid.

**B4 Jumping over is possible. Standing on heads is not.**
- Elias can jump over enemies.
- Landing on top slides him sideways at `head_slide_speed`, toward whichever side his center occupies. If blocked, slide the other way.
- Sliding off does not count as grounded: no takeoff, double-jump reset or slide attack.
- The same rules apply to enemies landing on Elias or each other.
- Jumping over the bulwark to reach its back (C2) remains possible. The low R6 passage still prevents it: 186 px is less than the bulwark's 82 px plus Elias's 108 px.

**B5 Slide.**
- Sliding into an enemy body ends the action in front of it, like hitting a wall.
- The slide invulnerability window runs its normal duration even after stopping on contact.

**B6 Pin exception.**
- When a patrol hound pins Elias (`PIN`), each ignores collision with the other, allowing visible overlap.
- On the exact frame the pin ends, move the hound flush against Elias on its approach side, then throw it off as usual. Pins end on a K escape, hit, shock, death or Elias switching layers.
- If a wall blocks that side, continue mutual collision exclusion until the pair separate.

**B7 Contact counts.**
- Pounces are solid. Touching Elias's body scores the pounce and pins him.
- If Elias is invulnerable, the dog stops on him, lands on its approach side and enters `WHIFF`.
- Quick bite and shield bash also register on contact. A bash blocked by invulnerability stops the bulwark in front of Elias and enters `RECOVER`.

**B8 Queueing.**
- Melee slot rules remain: only one enemy may wind up at a time.
- An enemy without the slot stops if another enemy is directly ahead (gap below `queue_gap`). Play idle or prowl instead of running against the body. Dogs on one side form a queue.
- Once the slot frees, dogs in `WAIT` return to `CHASE` to claim it. Previously they waited for Elias to approach before acting.

**B9 Accidental overlaps.** If an enemy resets, falls or spawns overlapping Elias, the enemy moves sideways out of him without squeezing him into a wall.

### C. Pursuit (replaces C1-3 and C1-4)

**C1 Perception.**
- First detection still needs range and sight. Walls and smoke block sight.
- After detection the enemy enters a "hunt" and never gives up inside its room. Remove `lose_range`.
- During a hunt the enemy knows Elias's location whenever he is in Present in the same room.
- Walls and smoke affect initial detection and gun hound fire only once pursuit rules are applied.

**C2 Layer switches.**
- When Elias enters Memory, cancel active tells/attacks. Enemies enter the new `SEARCH` state and go to his last location, clamped inside the room. Per unit:
  - Patrol, scout and arc hounds run there, then patrol within ±`prowl_radius`, playing prowl if available.
  - Gun hound stays put facing the location. Keep spacing rules.
  - Bulwark walks slowly toward it within its leash, shield facing that way, then stands still. Slow turning stays in effect.
- Once Elias returns to Present in the room, enemies immediately resume `CHASE`. The bulwark resumes `ADVANCE`, or `TURN` if he is behind. Attacks restart from their tells.

**C3 Room bounds.**
- Enemies never leave their spawn room. Use the room x range in `SliceLayout`, inset half a body width at each end.
- Treat Elias leaving as a layer switch: use the room edge for last position, `SEARCH` there, resume pursuit on his return.
- R6 exception: the three C2 enemies stay west of the C3 entrance (x < 13700). C3 remains a solo bulwark puzzle (lead, 2026-10-28).

**C4 Dormancy.**
- Dormant patrol hounds still require `wake()`.
- On waking enter `GUARD` and apply normal detection. The old code entered `CHASE` directly. Now dogs cannot rush to wait at the door when R6 lights up while Elias is still in R5.

**C5 Refuse a return switch into an enemy.**
- Refuse returning to Present if the destination overlaps an enemy body. Reason: `DESTINATION_BLOCKED`. `RefusalOutline` traces the enemy body box.
- If an enemy blocks the switch, do not raise the landing point (`switch_step_up` applies to terrain only). Never place Elias on top of the enemy.
- In play the dog patrols where he disappeared. He must move aside in Memory or wait for the dog to clear before returning.

### New state `SEARCH`

| Enter | Behavior | Leave |
|---|---|---|
| Hunting when Elias enters Memory or leaves the room | Go to last location and wait or patrol (per-unit behavior in C2) | Elias returns to Present inside room → `CHASE` |

## Tuning Knobs

All are exported and adjustable in the Inspector.

| Knob | Default | Safe range | Effect |
|---|---|---|---|
| `head_slide_speed` (Elias, enemies) | 360 px/s | 240–600 | Speed off a head. Higher values clear it more briskly |
| `prowl_radius` (hounds) | 60 px (0.5 EH) | 0–120 | Search patrol radius. 0 waits in place |
| `queue_gap` (hounds) | 10 px | 4–40 | Queue spacing behind the preceding dog |
| `search_arrive` (all) | 8 px | 4–24 | Distance that counts as "arrived" at the last location |
| `contact_pad` (pounce, quick bite) | 3 px | 1–8 | Margin for registering contact |

## Affected Systems

| System | Impact | Action |
|---|---|---|
| `game/enemies/**` | Collision layers/masks, SEARCH, room bounds, head slide, queue, pin separation | Implement |
| `game/player/player.gd` (collision) | Head slide. Stop slide on contact but retain invulnerability | Small change. Leave `take_damage` and reactions alone |
| `game/slice/slice_world.gd` | Enemy body bit, include enemies in switch refusal, `chase_span()` | Implement |
| `game/slice/vertical_slice.gd` | Return room from SliceLayout for `chase_span()` | Small change |
| `game/slice/rooms/r6_service.gd` | Add `chase_span` to three C2 enemies | One parameter |
| `design/gdd/enemies.md` | C1-3, C1-4, new C1-12 and state table | Update together |

## Acceptance Criteria

Headless test file: `game/tests/enemy_body_checks.gd`.

- [ ] During pursuit and mutual pressure, Elias never overlaps a live enemy body except during PIN
- [ ] Elias can jump over a patrol hound. On a patrol hound or bulwark's head, he slides to the ground within 30 frames and cannot jump during the slide
- [ ] Sliding into a patrol hound stops in front. Invulnerability still follows its original window
- [ ] Overlap is allowed during PIN. Within 2 frames after K there is no overlap
- [ ] Two hounds chasing from one side never overlap. A dog landing on another slides off
- [ ] After detection, Elias can move farther than 620 px and the enemy stays in CHASE. Enter Memory to trigger SEARCH, travel to the last position and stay within ±prowl_radius. Returning immediately triggers CHASE
- [ ] Enemies never leave chase_span
- [ ] A dormant hound cannot wake itself with Elias in front. After wake it enters GUARD
- [ ] Returning into an enemy is refused with its body outline. Moving aside allows a return
- [ ] Regressions: `slice_route_playthrough`, `vertical_slice_checks`, `variant_and_feel_checks` and `slice_foundation_checks` all pass

## Decisions (lead programmer, 2026-10-28)

- Classification: Addition.
- Passable states: only dead, overloading, gone and falling into pit.
- Enemy occupying return destination: refuse and draw outline.
- A pounce is solid. Contact counts. If blocked by invulnerability, land directly in front of Elias.
- R6: limit C2 enemies to the C2 half.

## GDD Update Required?

Required. Update `design/gdd/enemies.md` C1-3, C1-4, new C1-12 and common state table. Lead approved on 2026-10-28.
