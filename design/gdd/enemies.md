# Enemies · Enemy roster (hound family and humanoid elites)

> **Status**: In Design
> **Author**: Lead programmer + Claude (`/design-system` in solo mode)
> **Last Updated**: 2026-10-28 (C1-3, C1-4 and C1-12 bodies and hunting, `SEARCH` state table. Hound interaction pass: C1-3 dormancy, C2 patrol death and C2 arc attack, see `design/quick-specs/hound-interaction-pass-2026-10-28.md`. Plunge and pulse: C1-12 and C2 bulwark, see `design/quick-specs/plunge-and-pulse-moves-2026-10-28.md`.)
> **Last Verified**: 2026-10-15
> **Slice update (2026-11-04)**: The slice disables aerial slash and plunge. Ground attacks, double jump and layer switching are unchanged. Plunge interactions below apply only when `air_moves_enabled` is on. They are not slice solutions.
> **Implements Pillar**: Design §2.5 Mastery Instead of Statistical Growth and §2.1 One Place, Two Operational Realities
> **Workflow**: The project profile is `minimal`. This document follows the eight-section `full` format without overriding `project.yaml` (lead decision, 2026-10-15). Other skills still check it against the minimal profile.

## Summary

[To be designed]

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: `[To be designed]`
> (Category: Gameplay, Layer and Priority are inferred from `design/game-brief.md`. This profile has no systems index.)

## Overview

- **What they are:** Legacy robots still executing obsolete orders before the middle-core breach (prologue and the three investigation threads). Their threat comes from malfunction rather than malice.
  - Common enemies are mechanical hounds: patrol hound and four variants, scout, bulwark, arc and gun.
  - The three elites are faceless humanoid robots: handler, lineman and isolation orderly.
- **For the player:** **Elias's attacks can kill every type.** No enemy is unkillable, though the bulwark must be hit from behind. Many situations allow solutions other than a stand-up fight:
  - Go around.
  - Jump over.
  - Switch layers and pass through.
  - Trigger a trap with a puzzle in later levels.

  Design §11: "Most encounters are avoidable, brief, or combined with traversal puzzles."
- **Reading enemies:** Each has a single readable tell and a weakness. Enemy combinations, terrain and switching pressure supply difficulty without growing health or damage (§2.5).
- **Data:** `assets/characters/enemies/**/godot/manifest.json` is the sole source for clip durations, tells, active frames and weakness windows. This document defines behavior and combat stats without duplicating timing tables.
- **Out of scope:** Memory's ARGUS processes, fixed turrets, doors and traps. Under §11 these are separate threat types.

## Player Fantasy

- **Interaction:** Direct. The player reads the tell and strikes the weakness.
- **Core feeling:** Fighting is infrequent (about 20% in the brief), so each fight should be **short, precise and weighty**: "I understood it, then took it apart." Every enemy can die. Going around is a legitimate choice.
- **Anchor moment:** A patrol hound misses its pounce and the exposed flank battery lights up. The first two combo hits land inside the 52-tick weakness window and the third kills it. The body flashes for 3 seconds as Elias backs off to watch it explode.
- **Identity:** A careful investigator clears malfunctioning machines without slaughtering them. The brief says "careful investigator, not chosen saviour". Art bible §3 describes the machines as "pitiful and dangerous".
- **Elites:** Each is a small "read it, then take it apart" encounter. Its own attack and weakness require one more layer of interpretation than a common enemy. Section C gives details.
- **Game references:**
  - Hollow Knight: few attack poses, strong silhouettes, readable tells and rewards for timing.
  - Dead Cells: fast pacing, short punish windows and the satisfaction of fitting a combo into an opening.
- *`creative-director` was not consulted (Solo mode). Review manually before production.*

## Detailed Design

### Core Rules

*`game-designer`, `systems-designer`, `ai-programmer` and `art-director` were not consulted (Solo mode). Review manually before production.*

**C1 Shared rules**
1. **Appearance:** Only in Present during the prologue and the three investigation threads. No mobile enemies spawn after the middle-core breach (design §7.8 and §11).
2. **Stats:** Small integer health pools, fixed integer damage, no progression. See Formulas for values.
3. **Perception:** Guard in place before detecting Elias. Detection requires range and line of sight. Walls and smoke block sight. Once detected: run into range → tell → attack.
   - **Hunt (2026-10-28):** After detection never abandon pursuit inside the home room. No loss distance. During the hunt enemies know Elias's location whenever he is in Present within the room. Walls and smoke only affect initial detection and gun hound fire.
   - **Room:** Enemies never leave their spawn room.
   - **Dormancy:** Dormant dogs must first wake and then guard. Attacks and shoves deflect from dormant dogs without damaging or waking them.
4. **Switching:** When Elias enters Memory or leaves the room, cancel ongoing tells and attacks. Enter `SEARCH` and go to his last location to wait or prowl.
   - Gun hound faces that location in place. Bulwark slowly approaches within its section of passage.
   - When Elias returns to Present within the room, resume pursuit immediately and restart attacks from their tells (v0.3).
   - If an enemy occupies the return position, refuse the switch and outline the enemy.
   - See `design/quick-specs/enemy-solid-bodies-and-room-chase-2026-10-28.md` for details.
5. **Tell:** Every damaging move has a tell with an amber flash. No damage without warning.
6. **Hit:** A hit deals damage whenever it lands. A normal hit enters hurt for 12 ticks with knockback, interrupting active tells and attacks.
7. **Shove K:** Causes stagger and displacement without damage, and can push enemies off platform edges (v0.4). Two exceptions: shove shatters the scout, and frontal shoves are ineffective against bulwarks.
8. **Timed weaknesses:** Patrol whiff and gun hound reload. The first two hits of the three-hit combo (1+1+2) land during the window without hurt or knockback. The third lands after the window and kills for 2 damage.
9. **Pounce and grab (pin):** A successful pounce or grab immediately deals damage, then deals periodic damage during the pin. Press K once to escape. No mashing or QTE.
10. **Pack:** Only one hound at a time can telegraph a close-range attack (pounce, quick bite, discharge, shield bash). Others circle outside attack range.
    - Gun hound fire needs no slot. It stands farther away and warns by standing still, so its tell is distinct from melee tells.
    - The handler's active beacon is an exception, see C3.
11. **Death:** Disable hit detection and attacks immediately.
12. **Bodies (2026-10-28):** Enemies are solid in their layer. Elias and enemies block one another, and enemies block each other. No body can push another. Knockback and shove stop on contact with another body.
    - **Passable:** Only dead (including overload), gone or falling-into-pit bodies. Staggered, shocked, hurt and dormant bodies still block the way.
    - **Heads:** Jumping over is allowed. Landing on a head slides to one side without counting as grounded. The same applies to enemies on Elias or each other. A plunge on an enemy's head scores a hit. Elias bounces and then lands or slides off under this rule.
    - **Slide:** Sliding into an enemy stops in front, retaining the full invulnerability window.
    - **Pin exception:** Allow visible overlap during the pin. Separate both bodies on the frame of escape.
    - **Contact counts:** Pounce, quick bite and shield bash hit on touching Elias's body. A pounce blocked by invulnerability lands directly in front and enters whiff.
    - **Queue:** A dog without a slot stops behind the body ahead and waits in line, advancing once the slot frees.

**C2 Mechanical hounds**

- **Patrol Hound** (timing locked, see hound manifest)
  - **Attack:** The 28-tick windup is the sole tell. An amber flash occurs at tick 18. Pounce is active from takeoff at tick 3 through landing along a physics-driven arc. A hit pins Elias (rule 9).
  - **Whiff:** Enter whiff for 56 ticks, with flank battery exposed for a 52-tick timed weakness. Then recover for 12 ticks and return to idle.
  - **Window adjustment (2026-11-15):** With the slower combo, patrol whiff and gun hound reload windows extend to 52 ticks, fitting the first two hits without hurt or knockback. Hit 1 and hit 3 are 70 ticks apart. Hit 3 kills for 2 damage after the window ends. All three need not fit inside it.
  - **Interrupt:** An attack or shove can interrupt windup (rule 6).
  - **Death:** Fall for 12 ticks, then flash with accelerating overload for 180 ticks (3 s). At tick 192 self-destruct. Elias in range is knocked down and other enemies take damage. See Formulas for range and damage. The corpse has no hit detection and cannot be shoved.
- **Scout**
  - **Speed:** Fastest.
  - **Attack:** Quick bite with a shorter tell than patrol. Bite at close range without pinning, then retreat.
  - **Fragility:** Shatters on any hit, including shove.
  - **Smoke canister:** Smoke temporarily blocks both sides' sight like a wall. Gun hounds cannot fire through it. Bodies are difficult to see in smoke but amber tell flashes remain visible.
- **Bulwark**
  - **Movement:** Advances slowly with shield toward Elias. At close range it shield-bashes with knockback.
  - **Frontal immunity:** Melee, shove, pulse and plunge from the front cannot damage, displace or stagger it. For plunge use Elias's landing side relative to its centerline, counting dead center as front. For pulse use the incoming bolt direction.
  - **Weakness:** Only the rear cooling box takes damage.
  - **Flanking:** Turns slowly. Jump over, approach from an upper platform or switch layers to pass (it exists only in Present).
  - **Rear shove:** Staggers and displaces. Can push it off a platform.
  - **Trap:** Later levels may let a puzzle trigger a level trap that kills it.
- **Arc**
  - **Attack:** Coil charging and brighter arcs telegraph a ring discharge around it. A hit deals damage and paralyzes Elias. During paralysis input is locked and `shocked` plays with arcs crawling across his body.
  - **Weakness:** None. Low health.
  - **Arc field:** Leaves a 5 s arc field at its death location. Contact damages and paralyzes Elias or other enemies. Normal post-hit invulnerability applies.
  - **Design intent:** Avoid a close-range kill. Finish with a ranged pulse.
- **Gun**
  - **Ranged only:** No pounce, charge or contact attack.
  - **Firing:** Standing still is the tell. The back launcher then fires a visible volley of physical rounds. Walls block them, dodge invulnerability passes through them and jumping evades them. A hit plays Elias's shot reaction (`design/quick-specs/elias-shot-reaction-2026-10-28.md`). Subsequent missiles hit consecutively for damage each time. Leave at least 2.5 s between volleys.
  - **Spacing:** Retreat into firing range when Elias approaches, without closing on him.
  - **Weakness:** Reload after each volley is a timed weakness (rule 8).

**C3 Humanoid elites**

Each investigation thread has one elite encounter as its combat climax. Players can defeat it directly or use the level's puzzle solution.

- **Shared rules:**
  - Body hits deal damage, but elites **do not enter hurt or recoil**.
  - Only a hit on the component weakness causes hurt.
  - Breaking the weakness permanently removes one ability. Continue striking the body to finish.
  - Shoving an elite body gives no stagger or displacement, but K still releases an elite grab.
- **Handler** (security thread)
  - **Appearance:** Always accompanied by 2–3 dogs, never alone.
  - **Baton:** Raising the baton and an amber tip warn of a close horizontal sweep.
  - **Beacon:** While it glows, two dogs can wind up simultaneously on opposite sides for a pincer attack, with synchronized tells. Exception to rule 10.
  - **Weakness:** Rear signal antenna. Circle behind and use ground attacks, without needing aerial slash or plunge. Breaking the antenna extinguishes the beacon and restores "one at a time" for the pack.
- **Lineman** (energy thread)
  - **Pincer grab:** Pincers extend a short distance. A successful grab pins (rule 9), K releases.
  - **Ground slam:** Long tell with raised pincers and an amber light flashing increasingly fast. On impact a shockwave travels both ways along the floor. Jump to evade. The pincers lodge in the ground briefly afterward, allowing a flank.
  - **Weakness:** Rear cable spool. Breaking it removes the shockwave from the ground slam.
- **Orderly** (medical thread)
  - **Mist:** Follows a fixed routine, spraying disinfectant at designated stops. The mist lingers on the ground and damages on contact, closing routes.
  - **Direct spray:** When Elias approaches, point the nozzle forward and spray directly.
  - **Weakness:** A canister replacement interval in its routine opens the rear disinfectant tank. Observing the full routine in Memory reveals where and when the gap occurs (design §10 Procedure Observation). Its Memory counterpart models the pre-disaster routine for observation and cannot attack.
  - **After weakness breaks:** Destroying the tank disables spraying.

### States and Transitions

**Common states**

| State | Entry | Behavior | Exit → next state |
|---|---|---|---|
| `GUARD` guard | Spawn, checkpoint reset or wake | Idle in place | Detect Elias → `CHASE` |
| `CHASE` approach | Detect Elias | Move into range, keep pursuing through distance or lost sight | In range with slot → `TELL`. In range without slot or blocked by body ahead → `WAIT`. Elias switches or exits room → `SEARCH` |
| `WAIT` for slot | Another dog holds slot | Keep distance outside range, queue without overlap | Slot free → `CHASE` (advance to claim). Elias switches → `SEARCH` |
| `SEARCH` search | Elias switches or leaves room | Wait or patrol at last location. Gun hound faces it in place | Elias in Present within room → `CHASE` |
| `TELL` telegraph | Acquire slot | Play tell with amber flash | Tell ends → `ATTACK`. Hit → `HURT`. Shoved → `STAGGER`. Elias switches → `SEARCH` |
| `ATTACK` attack | Tell ends | Hit detection active | Pounce/grab connects → `PIN`. Otherwise → `RECOVER` |
| `PIN` hold | Pounce or grab connects | Elias pinned, takes damage at intervals | Elias presses K → `STAGGER`. Elias dies → encounter restarts |
| `RECOVER` recovery | Attack ends | Timed weakness opens here | Clip ends → `CHASE` |
| `HURT` damaged | Hit outside weakness window. Elites enter only on a weak-point hit | 12 ticks with knockback | Clip ends → `CHASE` |
| `STAGGER` stagger | Shoved or thrown off by K during `PIN` | 0.3 s stagger with displacement | Ends → `CHASE` |
| `DEAD` dead | Health reaches 0 | Hit detection off, body no longer blocks. See each unit | Disappear |

- **Slot (melee tell slot):** Acquire on entering `TELL`. Release on entering `RECOVER`, `PIN`, `HURT`, `STAGGER`, `DEAD` or returning to `GUARD`. A pin frees the slot, allowing another dog to attack while Elias is pinned.
- **Encounter restart:** On Elias's death restart only the current encounter (brief). Return every enemy to spawn in `GUARD`.

**Unit differences**

| Unit | Clip mapping / special states |
|---|---|
| Patrol hound | `GUARD`=idle, `CHASE`=run, `TELL`=windup, `ATTACK`=pounce, `RECOVER`=whiff + recover (weakness in whiff), `HURT`=hurt, `DEAD`=death (fall, 3 s overload, explosion, disappear). `PIN` and `WAIT` have no clips yet and temporarily use idle. `PIN` animation remains to be made |
| Scout | After `ATTACK` (quick bite) add `RETREAT` to gain distance, then return to `CHASE`. Deploy smoke canister during `CHASE` |
| Bulwark | `CHASE` advances slowly with shield toward Elias. If Elias reaches its rear enter `TURN`: slowly rotate, leaving rear cooler vulnerable during the turn. Frontal hits never enter `HURT` or `STAGGER` |
| Arc hound | `TELL`=coil charge, `ATTACK`=ring discharge. `DEAD` spawns a 5 s arc field |
| Gun hound | `CHASE` moves to firing range. If Elias enters minimum distance, `RETREAT` backs into range. `TELL`=stand still, `ATTACK`=volley, `RECOVER`=reload (weakness). Takes no slot |
| Handler | `BEACON` is on while the antenna is intact. When on, two dogs can enter `TELL` on opposite sides together. Breaking the antenna turns it off |
| Lineman | Two attacks: pincer grab (can enter `PIN`) and ground slam. After slamming enter `STUCK`: pincers lodged in ground, allowing a flank |
| Orderly | Never enters `CHASE` or pursues on detection. Always follows the fixed `ROUTINE`: spray at routine stops, spray directly when Elias approaches with a tell. The canister change is `REFILL`, exposing the tank |

### Interactions with Other Systems

[To be designed]

## Formulas

[To be designed]

## Edge Cases

[To be designed]

## Dependencies

[To be designed]

## Tuning Knobs

[To be designed]

## Visual/Audio Requirements

[To be designed]

## Game Feel

[To be designed]

## UI Requirements

[To be designed]

## Cross-References

[To be designed]

## Acceptance Criteria

[To be designed]

## Open Questions

[To be designed]
