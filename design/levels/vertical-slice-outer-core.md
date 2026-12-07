# Level: Vertical slice · Ruined outer-core research facility

> Lead confirmation, 2026-10-26: 8 rooms, about 40 minutes. Only patrol hounds and bulwarks. Provide both bulwark solutions.
> Sources:
> - Design `docs/superpowers/specs/2026-09-21-echoes-of-continuance-design.md` §§5.1, 7.1, 7.2, 10, 11, 15 and 19.7.
> - Art bible `design/art/art-bible.md` §§1–4.
> - Enemy rules `assets/characters/enemies/readme.md` and `design/gdd/enemies.md`.
> - Existing v0.28 rooms and pressure bridge (main branch `game/opening/facility_layout.gd`).
> - Visual target `assets/environment/lookdev_v1/frames/target_frame_present_a.png`.

## Quick reference

- **Area:** Outer core, a ruined former Continuance research facility near a present-day human settlement.
- **Type:** Mixed staging, tutorial, combat and puzzles.
- **Blind playtime:** Budget about 42 minutes. The design target is 30–45 minutes.
- **Difficulty:** 3/10. This is the opening slice. Failure returns only to the current room or section.
- **Prerequisites:** None. New games start here.
- **Status:** Layout (paper design). Engine and art teams own graybox and art respectively.

## Scale conventions (120 px Elias)

Measure all dimensions in Elias heights: **EH, 1 EH = 120 pixels**. World canvas is 1280×720, one art pixel per canvas pixel.

| Measure | Value | Notes |
|---|---|---|
| Screen | 10.7 EH wide × 6 EH high | 1280×720 |
| Single jump height | About 0.9 EH | Convert the 88 px value in the Elias manifest by 120/88 |
| Double jump height | About 1.5 EH | |
| Jumpable gap | Single jump at most 1.5 EH, double jump at most 2.2 EH | Allow margin for non-pixel-perfect jumps |
| Doorway and passage height | 1.5 EH doorway, minimum passage clearance 2.5 EH | |
| Standable surface | Straight top, edge one shade brighter than face, hard outline | Art bible §3.3 |
| Patrol hound / bulwark | About 0.55 EH / 0.75 EH tall | Re-export source art at the same scale |

v0.28 used a temporary character about 45 px tall. Rebuild each room for the 120 px Elias using the table, rather than directly scaling old coordinates.

## Narrative context

- **Story position:** Prologue. Elias awakens in long-term treatment with total amnesia, encounters Memory for the first time and leaves the outer core.
- **Narrative purpose:** Establish four things for the player:
  - His body is alive and real.
  - Memory is another operational state of the same place, distinct from the historical past.
  - Nobody has come here for years.
  - Give the player a reason to keep investigating.
- **Emotional progression:** Start with "carefully entering a place left behind", then "the shock of the first switch", then "agility when cornered" and finally "seeing the scale of what was lost".
- **Worldbuilding discoveries:**
  - Medical pod label: symptoms only, no world lore.
  - Abandoned Echo Anchor prototype: full switching capabilities were never part of its documented design.
  - Shift handover records in the staff area.
  - Overlook: ruined city and lights in a settlement.
- **Exclude:** Mara's voice or guidance (historical attribution only, design §§4, 18), the settlement's name (undecided, §19.3) and ARGUS hostility (it only observes in the prologue, §12.4 OBSERVING).

## Layout

### Overview (side view, left to right)

```
 R1 Ward          R2 Research corridor    R3 Prototype lab    R4 Collapsed transfer    R5 Staff area       R6 Service passage           R7 Hydraulics (3 levels)     R8 Overlook
[S]!Pod ──= C1 ──= !Anchor P1 ──= P2 ~~collapse~~ ──= P3 handover ──= C2 lights ─ C3 shield wall ──= P4 pressure bridge ↑↑ ──= ! ruined city [E]
  1.3 screens     1.8 screens             1.4 screens         2.4 screens              2 screens           2.4 screens                  2.4 screens (upward)         1 screen
```

### Main route

1. **[S] R1 awakening:** Power fails and lights go out one by one. The pod vents and opens. Elias weakly climbs out, learns movement/jump/crouch and reads the medical label.
2. **R2:** A patrol hound drops from a vent (C1). Learn the full combat vocabulary.
3. **R3:** Exit collapsed. Find and activate the Echo Anchor prototype at the bench, switch for the first time (P1) and learn what a refused exit looks like.
4. **R4:** Fractured route (P2). Switch in midair while preserving momentum. At the end a whole Present floor section collapses. Switch to land in Memory.
5. **R5:** Observe a staff handover in Memory (P3), then reproduce the power sequence in Present.
6. **R6:** Lights come on with power, waking two patrol hounds (C2). A bulwark then blocks the way (C3). Use switching or a trap.
7. **R7:** Hydraulic pressure bridge (P4). Watch the Memory engineer demonstrate it, then reproduce the procedure in Present while climbing.
8. **[E] R8:** See the ruined city, settlement lights and only Elias's own footprints from the overlook. An ARGUS camera turns to watch him, then cut to the demo end screen.

### Optional routes

| Route | Entry condition | Reward | Cue |
|---|---|---|---|
| R1 side-room medical cabinet | Crouch under cable | Medical record fragment containing only symptoms | Cabinet door ajar, faint amber light inside |
| R5 staff locker room | Follow a staff member's fixed route inside | Full shift handover record | That worker enters every cycle |
| R7 top side platform | Double jump and switch | Alternate view of distant city | Platform visible only in Memory |

The slice has no collectibles or progression rewards. New understanding is the reward (design §9).

## Room details

### R1 Ward · Awakening (about 4 minutes, 1.3 screens)

- **Requirement:** §19.7 item 1, waking in the pod and basic Present tutorial.
- **Present only**. Elias has no Echo Anchor yet.
- **Opening sequence (about 40 seconds, skippable):**
  1. Black screen lit only by cold white pod indicators and a cyan point.
  2. Power drops below threshold. Amber corridor lights go out one by one.
  3. Pod depressurizes and its lid opens.
  4. Elias braces on the rim and stands, taking a few weak, slow steps. Art bible §5 allows a slower prologue rhythm.
- **Tutorial (introduce each action once in safety):**
  - **Move:** A flat stretch.
  - **Jump:** Clear a fallen cabinet 0.6 EH high.
  - **Crouch:** Pass beneath a dangling sparking cable bundle. Contact only repels without damage. Teach "amber plus diagonal stripes = danger".
  - **Interact:** Read the pod's medical label.
- **Checkpoints:** Room entry and after reading the label.
- **Assets:** Treatment pod, medical cabinet, cable bundle, failed lights, wall segments.

### R2 Research corridor · Vent ambush (about 5 minutes, 1.8 screens)

- **Requirement:** §7.1 item 6, a damaged threat teaches the fixed combat vocabulary.
- **Present only.**
- For **C1 details** see "Combat design" below.
- **Exit:** The door into the prototype lab is intact. The far lab exit is collapsed.

### R3 Prototype lab · First switch (about 5 minutes, 1.4 screens)

- **Requirement:** §19.7 items 2 and 3, discover prototype, reveal undocumented function, first full-body switch, valid-exit puzzle.
- For **P1 details** see "Puzzle design".
- **Sequence:** On the first switch a seam sweeps outward from Elias (art bible §2.4). Ruins become an intact lab with even steel-blue light and cyan only on operable equipment. Researchers work in fixed loops, unaware of Elias. The music changes arrangement without restarting (§14).
- **Afterward:** Switch freely between layers with a 1-second cooldown.

### R4 Collapsed transfer · Fracture (about 6 minutes, 2.4 screens)

- **Requirement:** §19.7 item 3, movement with preserved momentum.
- For **P2 details** see "Puzzle design".
- **Final sequence and exit:** About 2 seconds after stepping onto the Present transfer platform, the whole section collapses. Switch in time to reach the intact Memory floor. The platform art falls, kicking up dust and leaving debris in the pit. Rubble at the east end of Present reaches the ceiling. Cross in Memory and return before the last Memory gate to leave. Respawning restores the platform and hides debris. Reduced motion disables camera shake. Collapse audio is still unimplemented.

### R5 Staff area · Shift handover (about 6 minutes, 2 screens)

- **Requirement:** §19.7 item 4, observe a Memory behavior model.
- For **P3 details** see "Puzzle design".
- **Reward:** The service passage receives power. Lights come on down the corridor in sequence, opening C2.

### R6 Service passage · Lights / shield wall (about 7 minutes, 2.4 screens)

- **Requirement:** §19.7 item 5 (a fixed-stat fight showing persistent damage across layers) and "cross-layer enemy" from the eight-week plan.
- For **C2 and C3 details** see "Combat design".
- **Damage persists across layers:** The player will switch during C3. The health HUD shows the injury remains after switching.

### R7 Hydraulics · Pressure bridge (about 6 minutes, 2.4 screens, three levels up)

- **Phase 3 layout (2026-11-04, west section revised 2026-11-15):** F1 power `x=15780`, demo terminal `x=15600`, west stairs `x=15900..16335`, F2 west diverter `x=16410`, bridgehead pin `x=16525` (both interaction radii 60). F2 east Arc remains at `F2_EAST.x + 220`. F3 holds only the exit gate, with no pin.
- **One-way route:** F1 power on → Memory west stairs → F2 west raise bridge, pin it, divert to gate → cross bridge → Arc → Memory east stairs → pass F3 gate in Present. Both staircases are walkable only in Memory.
- **Bridge trench:** F2 west edge `x=16560` to east edge `x=17130`, clear width 570 px (widened from 510 px on 2026-11-15 by moving the near edge, west stairs, F2 west platform and associated positions 60 px west. East edge, power, terminal, entry and room bounds `x=15104..18176` stayed fixed). Raised to F2, the bridge connects both banks. Broken slabs and beams in Present are unwalkable ruins.
- **Retry:** First arrival at F2 west sets a checkpoint. Death preserves all three machine states. An uncleared Arc goes dormant and wakes into C4 only when the gate is powered and Elias reaches F2 east.
- For **P4 details** see "Puzzle design".

### R8 Outer overlook · Empty ruined city (about 3 minutes, 1 screen)

- **Requirement:** §19.7 items 6 and 7, see the larger ruined city and signs of a settlement, establish that nobody entered the outer-core ruins, then clearly leave.
- **Visuals:**
  - **Opening:** Both layers share a continuous 960 px frame with 900 px clear between columns, without central mullions. Floor is continuous and collision still closes off the exterior.
  - **Ruined city:** Layers of city ruins in fog under a pale, cold, sunless sky (art bible §2.2).
  - **Settlement:** Use existing city tower and settlement assets. A few warm lights glow in the distance. They are still faint in the panorama. Further art awaits the lead.
  - **Footprints:** Foreground dust shows only the single trail left by Elias.
- **Ending:** A wall-mounted ARGUS camera slowly turns toward Elias. Its lens is dark, without magenta, since ARGUS is observing without hostility. At the right-side end trigger `x=19330`, Elias stops. Only after a roughly 0.5-second fade does the demo end screen show actionable buttons. `Replay` has default focus. Choose Replay/Quit with up/down, Enter or mouse. Replay reloads the slice and Quit closes the game.

## Combat design

Use locked stats and timings from `assets/characters/enemies/hound/godot/manifest.json`:

- Windup tell lasts 28 ticks.
- Pounce is active from takeoff through landing. A hit pins Elias, K throws the dog off.
- Whiff opens a 52-tick weakness window, extended with the slower combo to let the first two hits land without hurt or knockback. The third hit kills outside the window for 2 damage. Gun hound reload follows the same rule.
- Death starts a 3-second overload, then an explosion.

**Onscreen rule:** Only one dog may wind up or pounce at a time. Others circle, growl and wait. This keeps groups readable and supports the premise "without a handler there is no coordination".

| ID | Location | Enemy | Difficulty | Arena |
|---|---|---|---|---|
| C1 | Mid-R2 | 1 patrol hound | 2/10 | Flat ground, 4 EH of room on either side, overhead vent, no fall risk |
| C2 | First half of R6 | 2 patrol hounds | 4/10 | Two-screen corridor, electrified puddle in middle, 1 EH high platform at one end |
| C3 | Second half of R6 | 1 bulwark | 4/10 | H-01 service hatch at one end and wall lever. Corresponding Memory passage is intact |

### C1 · Vent ambush

1. Elias reaches the middle of the corridor. The vent grate falls from overhead with sparks and a patrol hound lands. Camera shakes lightly. Elias cannot move yet.
2. Normal hound windup: faceplate and battery light up, flashing at tick 18. On the first windup, briefly show the dodge key. No prompt from the second windup onward.
3. A missed pounce exposes the flank battery: the weakness window. The first successful hit in it produces 0.25 seconds of slow motion and a pause signaling "right here".
4. If pinned, prompt K to escape, following the patrol hound rule.
5. A defeated hound overloads and explodes. On the first one prompt "keep your distance". Staying close causes damage.

### C2 · Lights on

1. Completing P3 supplies power. Corridor lights turn on from near to far, 0.3 seconds apart.
2. Halfway through the lighting sequence, the faceplates of two patrol hounds light up one after another and they rise.
3. Under the onscreen rule, the dogs take turns attacking.
4. **Environmental use:** Shoving a hound into the electrified puddle shocks it, staggering it for 1.5 seconds and exposing its weakness. This rewards shoving. Elias is also shocked if he stands in the puddle, for low damage.
5. When the rear dog is on the platform it pounces down from it, with a full tell even from elevation.

### C3 · Shield wall

The bulwark exists only in Present. **All frontal attacks are ineffective**: melee, shove and pulse fail and shove cannot displace it. Only the rear cooling box takes damage. It attacks with a knockback shield bash and turns slowly.

1. After C2 heavy footsteps sound at the end of the passage and the bulwark appears, blocking it completely.
2. **Solution A: switch layers to flank.**
   1. Switch to Memory, where the same passage is intact and the bulwark absent.
   2. Walk past its position.
   3. Switch back to Present at valid coordinates behind it.
   4. Attack the cooling box as it slowly turns.

   After a fixed number of hits it overloads and explodes. The enemy GDD specifies the count.
3. **Solution B: level trap.** Lure it onto service cover H-01 and pull the wall lever. The cover opens and it falls into the lower pipework, overloads and explodes. Flames rise from the opening.
4. **Clues:**
   - A human-written sign on the Memory passage wall reads "Maintenance hatch · 400 kg load capacity", allowed by the art bible.
   - On the first deflected frontal hit, the cooler flashes to hint at a rear weakness.
5. **Failure:** Return only to the start of C3, retaining C2 progress.

### Combat feel (engine team)

- **Impact:** White-hot flash and pause. Normal attacks stop for 3–4 frames, longer on third hits and weak hits.
- **Feedback:** Light camera shake, amber sparks and metal fragments from the machine.
- **Death:** Accelerating overload flashes, camera shake on explosion and a short wave of light.
- **Exclude:** Red damage numbers and inflated health bars (art bible §4 rules out red).

## Puzzle design

Teach each mechanic in the same order: **safe introduction → normal application → application under pressure** (design §10).

| ID | Location | Type | Task | Cue |
|---|---|---|---|---|
| P1 | R3 | First switch + valid exit | Bypass collapsed exit | Intact Memory doorway, dashed amber outline on refused exit |
| P2 | R4 | Spatial comparison + momentum | Combine floors in both layers to build a route | Shared landmark columns, midair switch |
| P3 | R5 | Procedure observation | Power Present in the order demonstrated by Memory staff | Staff actions and handwritten numbers on panel |
| P4 | R7 | Procedure observation + three-level machinery | Power → raise bridge → secure bridge → divert to gate | Engineer actions, moving circuit lights, diverter signs and bridgehead pin |

### P1 · First switch

1. **Safe introduction:** A collapsed ceiling fully blocks the far lab exit. The Echo Anchor on the bench glows faint cyan to signal interaction. Show a hint on pickup. The player presses the first switch manually.
2. **After switching:** The same doorway is intact in Memory. Walk through.
3. **Refused exit:** Fallen slabs fill the Present corridor beyond the door. Trying to return while standing inside their footprint is refused. Show a dashed amber outline and two muted thuds without damage or displacement. A few more steps reach a clear return point.
4. **Completion:** Return to Present beyond the collapse.

### P2 · Fracture

1. **Safe introduction:** A 1.2 EH gap in the Present floor opens over a shallow pit. Falling resets only this segment. Memory has intact floor for a direct crossing.
2. **Normal application:** A 4.75 EH (570 px, `x=7400..7970`) gap exceeds even a running double jump with coyote time. Widened from 510 px on 2026-11-15, moving the far edge through the final gate (`FAR_GATE_X=9360`) 60 px east. Near edge, points west and room bounds `x=6400..9472` stay fixed. Memory has a closed security gate here, a passive boundary without pursuit. About 190 px beyond the far bank remains for switching back before the gate. Jump in Present → switch midair to Memory with momentum intact and land on its floor → return before the gate to reach the opposite Present platform.
3. **Under pressure:** Entry onto the Present transfer platform starts a 2-second warning, then it fully collapses. Switch to the intact Memory platform at the same height, cross the east Present obstruction (`x=8960–9040`), then switch back before the final Memory gate (`x=9360`). A Memory gate before the platform requires entering from Present, preventing a Memory-only bypass. Respawning after a fall restores the collapse and warning.
4. **Readability:** Each key position has the same structural column as a landmark in both worlds (art bible §3.3). HUD shows switch cooldown.

### P3 · Shift handover

1. **Memory:** Three staff behavior models repeat a 20-second handover: swipe card → breaker A → breaker C → lever. They do not see Elias and cannot be interrupted.
2. **Present:** The same power panel is half broken, but handwritten breaker numbers remain legible as human labels. Apply power in the observed sequence using v0.28's local-circuit mechanic.
3. **Wrong order:** Sparks and panel reset without damage.
4. **Watch again:** Switch to Memory whenever needed, with 1-second cooldown.
5. **Color-independent:** Each breaker has a distinct shape mark, reinforced by the worker's hand position.

### P4 · Pressure bridge

1. **Three states:** Power, routing (bridge/gate), non-removable locking pin. Remove valves A/B. Diverter initially points to the gate, whose circuit is interlocked until pinning.
2. **Sequence and protection:** With power on, route to bridge at F2 west. Insert pin only at upper stop. Attempting gate routing before pinning is refused with bridge position and state preserved. Divert to gate after pinning: bridge holds, gate opens.
3. **Power loss and respawn:** An unlocked bridge descends without power. Pause descent if Present Elias occupies the bridge's next-step area and resume once clear. A locked bridge holds without power. An unpowered gate closes with anti-crush protection and reopens when power returns. Death preserves all machine progress.
4. **Visible feedback:** Power lever with steady light, cyan wall circuits with traveling lights. Diverter up for bridge, down for gate. Light only the effectively powered branch. Pin slides in over 0.2 seconds. Bridge art settles then rebounds without collision changes. First gate opening cues camera for 1.4 seconds, skipped in reduced motion or testing mode.
5. **Memory demonstration:** Engineer loops in about 20 seconds: power on at F1 → west stairs → raise bridge at F2 west → insert pin → divert to gate → return to F1 and reset. A non-colliding demonstration bridge, circuit and pin move together. Restart on room entry and first switch to Memory in the room. Replay anytime from the F1 terminal. Demo does not change Present state or Memory gate collision.
6. **Combat and acceptance:** Arc remains dormant until machinery completion. Enter C4 only with gate power and Elias at F2 east. An uncleared hound returns to dormancy after respawn. This phase adds no sound. Use circuit lights, sparks and small screen shake. The lead's playtest will judge first-time readability and feel.

## Pacing chart

```
Intensity
10 |                                          ●C3
 8 |                     ●Collapse      ●C2    ●     ●P4
 6 |         ●C1   ●P1 first switch                       ●
 4 |     ●         ●       ●P2        ●P3
 2 | ●Pod             ●            ●                           ●R8
 0 |S----R1----R2----R3----R4-----R5------R6-------R7--------R8-E
```

Quiet intervals separate the peaks: after entering Memory in R3, while watching the procedure in R5 and at the end in R8. This emphasizes the peaks and gives players time to understand both worlds.

## Time budget

| Room | Budget | Content |
|---|---|---|
| R1 | 4 minutes | Awakening, tutorial |
| R2 | 5 minutes | C1 |
| R3 | 5 minutes | P1 |
| R4 | 6 minutes | P2 + collapse |
| R5 | 6 minutes | P3 |
| R6 | 7 minutes | C2 + C3 |
| R7 | 6 minutes | P4 |
| R8 | 3 minutes | Overlook, ending |
| **Total** | **About 42 minutes** | Revise after blind playtests |

## Audio direction (brief, detailed sound design to follow)

| Section | Music | Ambience | Key effects |
|---|---|---|---|
| R1 awakening | None, only low-frequency hum | Drips and electrical noise from failed lights | Pod depressurization |
| First switch | Same theme, Memory arrangement | Memory: steady air conditioning and low human chatter | Short directional sound as seam sweeps outward |
| Combat | Percussion layer over exploration music | Lower ambience | Servo whine as windup tell, hydraulic bite, metallic clang |
| R8 | Quiet, expansive | Wind and distant city | Camera motor turning |

## Visual direction

- **Present:** Follow target frame a:
  - **Lighting:** Failing amber emergency lights plus cold gray daylight from breaches.
  - **Set dressing:** Encroaching vegetation, standing water, rust and sagging structures.
  - **Foreground:** Softly blurred black silhouettes give depth.
- **Memory:** Same landmarks, intact and clean:
  - **Light color:** Even steel-blue light.
  - **Cyan:** Only on operable equipment.
  - **Branding:** Muted orchid-purple Continuance marks.
  - **Lighting:** No amber and no flicker.
  - Art team produces the Memory target frame first for lead confirmation.
- **Landmarks:** One per room, present in both layers:
  - **R1:** Treatment pod.
  - **R3:** Prototype bench.
  - **R4:** Transfer hoist.
  - **R5:** Power panel.
  - **R6:** Service hatch.
  - **R7:** Pressure bridge tower.
  - **R8:** Observation window.
- **Sight lines:**
  - **R3:** The bench's cyan light is visible from the doorway.
  - **R8:** The ruined city fills half the screen on entry.

## Deliverables by team

| Team | Content |
|---|---|
| Art (asset kit) | Wall sections, floors, platforms, ceilings and stairs in both layers. Props: treatment pod, Echo Anchor, power panel, service cover, wall lever, cable bundle, puddle, broken lamps, cabinet, cart, plants. Far and middle scenery, new R7 pressure bridge tower art, R8 observation window and ARGUS camera. Every asset needs a Memory version |
| Character (120 px) | All Elias actions and all patrol hound clips |
| **Unassigned** | Bulwark animations for walk, slow turn, shield bash, frontal deflection, rear hurt and death. Currently only idle frames exist. Memory staff and engineer behavior models: 3–4 body templates with fixed animation loops for each |
| Engine | Rescale graybox room layouts per "Scale conventions". Switching, one dog attacking at a time, puddle shock, service hatch trap, sequences (lights fading/coming on in order, collapse, seam), camera, hitstop, lighting, particles and checkpoints |

## Acceptance criteria

- Play continuously from start to finish. Extract-and-play Windows package without blockers, hangs or corrupt saves.
- At least 5 people outside development play blind. Median duration 30–45 minutes.
- At least 4 explain the two worlds without oral hints: one place, two states, without travel into the past.
- At least 4 independently read the patrol hound windup and score at least one hit in the whiff window.
- At least 4 independently find one bulwark solution.
- Every key P1–P4 clue remains legible with colors removed (grayscale capture).
- Save a screenshot of each room under `production/qa/evidence/`. Instructions in `.claude/docs/run-and-observe.md`.

## Technical notes

- **Level segmentation:**
  - Each room is a scene or region. Save a checkpoint on entering/leaving.
  - Divide checkpoints by room entry and puzzle stage, per design §15.
- **Layers:** Use one coordinate system. Engine team may place two sets of layers in one scene or use two child scenes.
- **Performance considerations:**
  - R7's three floors of mechanisms plus two layers of art.
  - R6 lighting: no more than 12 2D point lights.

## Open items

1. Bulwark animation and Memory staff art have no assigned team.
2. Values such as weak hits to kill and electrified puddle damage belong to `design/gdd/enemies.md`.
3. Sound design has neither started nor been assigned.
4. "Mara calls Elias by name" and "Haven Junction" in the eight-week plan conflict with the design and are omitted from this slice. The lead decides whether to revise that plan.
