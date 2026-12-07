# Quick Design Spec: Vertical slice review fixes

**Type**: Tweak
**System**: Outer lab vertical slice (R1–R8): layer state, hitstop, collision, Elias's movement feel, puzzle communication, scene structure and art
**GDD Reference**: `design/levels/vertical-slice-outer-core.md`, `production/qa/known-issues-2026-11-02.md` and task brief `CODEX_TASK_slice-review-2026-11-03.md`
**Date**: 2026-11-03
**Status**: Lead confirmed D1–D8 defaults on 2026-11-03. Compiled in phase 0.

## Change Summary

Fix slice stability, movement feel, puzzle communication, scene structure and art logic in phases, then address the remaining known issues. R7 becomes a three-machine puzzle with power, a bridge/gate diverter and a bridge locking pin. Each phase retains its tests, screenshots and regressions. Execute only the assigned phase per run and stop on completion.

## Motivation

> **Source:** Lead feedback in the 2026-11-02 and 11-03 Codex conversation and the corresponding Codex review. Claude verified each item against `demo` (77e83c6). Root causes below cite files and line numbers from 77e83c6. Search by function name after edits shift the lines.

## Design Delta

### Decisions (lead confirmed all defaults on 2026-11-03)

| # | Question | Default |
|---|---|---|
| D1 | Extra apex hang time | About 4 ticks (≈66 ms): halve gravity as upward speed approaches 0, retaining jump height |
| D2 | Slide distance | Reduce from about 136 px to about 105 px. The R1 cable must still be passable in one slide |
| D3 | R7 machinery | Use the lead's three devices: **power, bridge/gate diverter and bridge locking pin**. Remove valves A/B |
| D4 | Should R7 stairs work in both layers? | **Keep at least one staircase walkable only in Memory**, preserving the switch requirement. Decline the 11-03 review suggestion to open both layers |
| D5 | R7 arc hound position | Move to platform reached after completing all machinery, so first-time puzzle learning has no combat |
| D6 | R8 end screen | Add "Replay" and "Quit" |
| D7 | 7–20 px texture overlap (known issue #3) | Widen enemy `body_ratio`. Keep Elias's unchanged |
| D8 | Which states count as "knocked down and passable"? | **Defer this round**. Keep current behavior until the lead decides |

## New Rules / Values

### Phase 1: Stability (highest priority)

#### 1-A Layer visibility mixed with machine state (root cause of R5 lever jumping)

**Symptom (lead, 11-03):** The R5 Present lever changes without input. Pressing Q loses the Present main lever's previous state.

**Verified causes:**

- `apply_layer()` in `game/slice/slice_world.gd` sets **all** nodes in `present_only` to `visible = true` when switching into the layer.
- Both raised/lowered images of R5 levers and breakers in `game/slice/rooms/r5_staff.gd` are in `present_only`. `_operate()` and `_reset_panel_art()` use `visible` directly for switch state. Switching shows both images.
- The Memory staff loop modifies `memory_only` images in `_memory_action()`, setting `visible` directly to `true` even with the player in Present. Memory switch art thus appears in Present, explaining "it switches by itself without input".
- `game/slice/rooms/r2_corridor.gd` uses the same pattern: both vent images `vent_intact` / `vent_burst` belong to the `PRESENT` group, and lines 63–64 use `visible` for state.
- The outer holder created by `SliceBuilder.BOTH` is outside the group, so the R1 pod and R3 bench should be unaffected, but still need review.

**General fix (avoid an R5-only patch):**

- Separate layer membership from object state. Prefer placing the layer group only on a parent and letting child state images control their own visibility. Alternatively add a "state art" helper to SliceBuilder that changes `frame` / texture instead of `visible`.
- Audit the repository and replace all code changing `visible` on layer-grouped nodes. Include at least the R2 vent, R5 breakers/levers/Memory panel, R6 cover (open/closed art in `hatch_trap.gd`, verify group) and R7 gate.
- Derive logic, art, indicator lights, door collision and interaction prompts from one machine state.

**Acceptance:**

- New `layer_state_checks.gd` switches 20 times at each R5 stage (0, A, A+C, powered). After every switch check all four against logic:
  - Exactly one state image is visible for each mechanism.
  - No Memory art is visible in Present.
  - Door collision layer is correct.
  - Interaction prompt text is correct.
- Run the same checks on the R2 vent.
- Screenshots: R5 before/after power and before/after switching.

#### 1-B NaN and teleportation during hitstop on a moving platform (known issue #1)

**Root cause:** `_apply_time_scale()` in `game/core/feel/feel_fx.gd` sets `Engine.time_scale` to `0.0` during hitstop, producing a zero physics step. The R7 bridge is an `AnimatableBody2D` (`sync_to_physics = true`). Character movement derived from platform velocity divides by zero and produces NaN.

**Fix:**

- First reproduce in a regression: place Elias on the moving R7 bridge, trigger hitstop and assert finite coordinates without jumps.
- Preferred: avoid zero global `time_scale`. Freeze gameplay nodes through a SliceWorld flag. Elias, enemies and moving mechanisms skip the frame while frozen, but FX, camera and HUD keep running. Avoid conflicts with Esc pause and `paused_by_card`.
- If that is too costly, clamp `time_scale` to 0.001 and document the reason in code.

**Acceptance:** Regression passes. Trigger 20 hits in succession on the moving bridge with no NaN or teleportation. Use comparison captures or footage to confirm hitstop remains perceptible.

#### 1-C Collision and visuals disagree

1. **R7 stairs:** `_stairs()` in `game/slice/rooms/r7_hydraulics.gd` uses a 435 px wide, 300 px high collision ramp (`WEST_STAIRS` / `EAST_STAIRS`). Memory draws three `stairs_concrete_a.png` sections (174×144 each, horizontal spacing 174, vertical spacing 120), totaling about 522 px wide by 360 px high, with the last section overlapping the upper platform. Match art to collision by adjusting segment count or spacing, or fit the ramp to the art.
2. **Invisible Memory gate collision:** `memory_barrier()` in `game/slice/slice_builder.gd` draws a bottom-aligned 304 px gate but creates collision for the full rectangle supplied.
   - R7 mid-bridge barrier (about line 107): roof to F1, roughly 1032 px high.
   - Four R4 barriers (lines 54–66): full 432 px room height, 128 px taller than their art.
   - Fix: match collision height to art. Where a taller barrier is essential, draw the additional doorframe or upper partition so players see the obstruction.
3. **All rooms:** Add a debug toggle or overlay collision boxes in a capture script. Capture R1–R8 in both layers and report every apparent passage/foothold that does not work and every inverse case.

#### 1-D Stale text and state

- R2 hint (`r2_corridor.gd` line 88) `"Shift  slide through the pounce"` conflicts with solid bodies. Use localized English meaning "slide back or jump clear, then wait for it to miss". Teach evasion first and show K only when pinned.
- Death/respawn in R7 stops the pump and requires returning to the bottom. Redefine with the three mechanisms in 3-B: losing power must preserve a locked bridge, and respawn should preserve power or clearly explain its state.

**Phase 1 delivery:** New passing tests, screenshots, collision audit checklist and a short Chinese report describing changes and remaining work.

---

### Phase 2: Movement feel

**Goal (lead, 11-03):** "Responsive input, restrained displacement and some weight, with just a little more airtime on jumps." Reference Dead Cells for input forgiveness and free turning, and Celeste for reduced gravity at the apex.

**Verified issues (`game/player/elias_visual.gd`):**

| Action | Current behavior (code location) | Change |
|---|---|---|
| Run start | Line 142: `run_start` speed scales with current velocity (minimum 0.35). Velocity is already increasing, slowing startup twice | Play `run_start` at a fixed pace. Only the `run` loop follows velocity |
| Turning | Lines 209–213: initial turn locks target in `_turn_to`. Reversed input mid-turn is ignored (`if _turn_to != 0: return`) and the art chases the old direction. `turn` lasts 8 ticks and cannot cancel | Facing follows latest input immediately. Shorten transition to 4–6 ticks, restarting if reversed mid-turn. Attack always follows actual facing |
| Braking | `run_stop` lasts 14 ticks and can cancel from tick 6. Codex estimated another 30–36 px after release | Target about 5–6 ticks and 10–16 px. Tune starting and braking separately |
| Normal landing | Lines 201–206: any movement input immediately plays `run`, skipping `jump_land` | Unify transitions: when moving, play 2–3 ticks of light landing then run. While stationary, play full landing |
| Heavy landing | Lines 214–215: `heavy_land` blocks running animation until cancelable while the body already moves, so "the sprite stops and the character slides" | Hold a weight-bearing pose for 6–8 ticks while stationary. When input arrives, resume running on the first cancelable frame |
| Jump | `game/player/player.gd` has one gravity value (line 415) and no apex treatment | Reduce apex gravity: when `\|velocity.y\|` is under a threshold, multiply gravity by an exported factor (default 0.5). See D1 for default target |
| Slide | Manifest `slide` travels about 136 px | Shorten per D2, first through a game-side multiplier. Evaluate the feel before deciding whether to re-export art |

**Notes:**

- Extra airtime increases horizontal reach. Recheck the R4 gap, platform edges and double-jump routes. **Players must not jump across a route that originally required switching layers.**
- Add a reachability test at key R4/R7 gaps. Verify that with new parameters "one jump cannot cross, a layer switch allows passage".

**Acceptance:**

- Under repeated alternating left/right input, sprite, movement and attack directions always agree (test tick by tick).
- No lingering landing pose.
- Record one comparison GIF (old | new) for each of run start, braking, turning, light landing, heavy landing and jumping. Put them in evidence for the lead.
- Completion requires lead confirmation of feel.

---

### Phase 3: Puzzle communication

#### 3-A R5 shift handover

After fixing state in phase 1, implement the feedback sequence:

- **Demonstration timing:** The staff loop starts when the whole map loads, so players may arrive halfway through. Restart from the beginning when Elias enters R5 (existing `BehaviorModel.restart()`), then loop normally. Add a "watch again" control next to the panel, such as the Memory workstation terminal.
- **Operation feedback:** E responds immediately. Sequence the lever motion, contact-closing sound and current along the line. Contacts A then C light up, current reaches the main lever, lights come on and door opens (R6 lights already listen to `powered`).
- **Wrong input:** Identify the tripped contact and show the reset process.

#### 3-B Three R7 mechanisms (D3)

**New sequence:** Power on → divert to "bridge", raising it → insert locking pin → divert to "gate", opening it → pass through.

| Mechanism | Purpose | Required feedback |
|---|---|---|
| Power | Supplies all equipment | Motor startup sound, steady indicator, one current pulse along the line |
| Diverter | Selects "raise bridge / open gate" | Handle points to selected icon. Selected circuit lights and the other goes dark |
| Bridge locking pin | Holds the raised bridge so power can be diverted | Pin visibly enters bridge frame. Bridge settles slightly with a distinct mechanical locking sound |

**Rules:**

- Before pinning, a mechanical interlock blocks switching to "gate" and prompts "secure the bridge first". The bridge cannot fall and crush the player.
- On power loss, a locked bridge stays put and the unpowered gate closes. Restore power to continue.
- Death/respawn preserves completed steps.

**Layout:**

- Put pin and diverter together at bridgehead, removing repeated stair climbs and crossings.
- Connect each control to its machine with continuous cables, pipes, pistons or wire rope.
- If the controlled object is offscreen, briefly point the camera at it and then return control.
- Stairs follow D4 and arc hound follows D5.
- Rework the Memory engineer demo so the complete "operation → transmission → result" is visible. Start timing per 3-A.

**Update together:** Level document P4, `game/README.md` and slice tests covering old R7 rules: `vertical_slice_checks.gd`, `slice_route_playthrough.gd` and related capture scripts. Adapt assertions to new rules without dropping coverage. `pressure_checks.gd` checks the v0.28 opening pressure bridge (`opening/pressure_bridge.gd`). Leave it alone if the opening does not change.

**Acceptance:**

- Headless tests cover normal sequence, opening before pinning, power loss after pinning and state after respawn.
- Capture each state.
- Later recruit 5 first-time testers. At least 4 should explain all three mechanisms. Record in `production/qa/`. The lead may arrange this later.

---

### Phase 4: Scene structure and art logic

#### 4-A Give pits a visible cause of damage (lead, 11-03)

**Symptom:** Pits in R4 and elsewhere look like neat slices cut out of a flat floor. The scene calls for a deep hole punched by a collapsing ceiling.

**Root cause:** `game/slice/rooms/r4_transfer.gd` lays a complete floor (`floor_run`), cuts out a rectangle and adds broken edge art. The underlying form still reads as a regular shaft.

**Changes:**

- Show the sequence: missing ceiling slab/broken beam above → heavy fallen floor slab → cracked and displaced ground → exposed rebar and rubble at bottom.
- Make a corresponding ceiling gap, with fracture direction matching the fallen slab.
- Use asymmetric pit rims and slabs with thickness, cracks, raised edges and exposed breaks.
- Establish weight with one or two large slabs at the bottom, then add a little rubble.
- A dynamic collapse (R4 transfer platform) leaves debris and dust.
- **The last standable edge must stay clear.** Concentrate damage on broken faces, sidewalls and below so players can judge landings.
- R6 service hatch and R7 mechanical trench are built facilities. Regular edges are valid if supported by hinges, bolts or rails.
- Prefer recombining existing broken beams, rebar and slab fragments from `assets/environment/kit_v1`. List genuinely needed new assets for the lead before generating any.

#### 4-B Room-by-room revisions

| Room | Change |
|---|---|
| R1 | Distinguish exposed wires from decoration (amber and hazard stripes). Use an accurate "slide through" prompt. Add beds, rails and partitions so the medical area reads clearly |
| R2 | Teach "read the tell → evade → counter on whiff" first, then prompt K when pinned. Give the hound's overload explosion a stable, readable warning |
| R3 | Connect obstruction outline, failure sound and "move a few steps into clear space" guidance when switching is refused. Provide safe space to try switching after Anchor pickup |
| R4 | Rebuild collapse per 4-A, remove obstructions without a facility rationale and clarify corresponding structures at shared coordinates |
| R5 | See 3-A |
| R6 | Show the energized puddle's leak source, water extent and discharge (currently resembles a thin floor line). Introduce gun hound and bulwark separately. Recognize flanking and trap solutions explicitly |
| R7 | See 3-B. Establish the room's identity through large hydraulic equipment |
| R8 | Replace the three small windows with a broad overlook revealing city depth and settlement lights, giving relief after the indoor route. End screen per D6 |

**Unify three visual conventions across the slice:** Where to stand (bright edge), what to operate (machine light), where danger lies (sparks/stripes). Each has one meaning. Match prompt text to actual rules.

**Acceptance:** Capture each revised room in both layers and compare side by side with old images under `production/qa/evidence/slice-seam-sweep/`.

---

### Phase 5: Remaining known issues (11-02)

| # | Issue | Handling |
|---|---|---|
| 3 | Texture overlap 7–20 px | Widen enemy `body_ratio` per D7 and recapture `enemy-body-blocking` evidence |
| 4 | Missing shell reaction screenshots | Run `tests/capture_shot_reaction.gd` and complete `production/qa/evidence/elias-shot-reaction/` |
| 5 | Asset overviews still show old pod cover | Regenerate both overviews in `assets/environment/kit_v1/previews/` |
| 6, 7 | Two v0.28 opening suites fail/hang | Diagnose and report only. If the opening prototype is unmaintained, ask the lead whether to isolate the suites. **Never delete or skip them unilaterally** |

Afterward update `production/qa/known-issues-2026-11-02.md` (or create an 11-0X version) with explicit status for each item.

## Affected Systems

| System | Impact | Work required |
|---|---|---|
| `game/slice/slice_world.gd`, `slice_builder.gd` and room machines | Layer visibility mixed with state, collision/visual mismatch | General phase 1 fix and check both layers in R1–R8 |
| `game/core/feel/feel_fx.gd`, SliceWorld, Elias, enemies and moving machines | NaN and teleportation on moving platforms during hitstop | Reproduce in phase 1, then fix per 1-B |
| `game/player/` and Elias art export pipeline | Start, turn, brake, land, jump and slide | Tune in phase 2. Re-export frame durations through pipeline without hand-editing manifest |
| R5, R7 and Memory behavior models | Handover feedback, three-machine sequence and demo timing | Phase 3 revises communication, layout and state rules |
| R1–R8 and `assets/environment/kit_v1` | Scene structure, facility rationale, three visual cues and R8 ending actions | Revise each room in phase 4, preferring reuse of existing assets |
| Enemy `body_ratio`, hurt evidence and asset overviews | Texture overlap, missing captures, old overview | Phase 5 per D7 and known issues |
| `game/tests/`, `game/README.md`, level document P4, known issues and QA evidence | Old rule tests, walkthrough, status, screenshots and GIFs | Update at each phase. Only diagnose/report the two known v0.28 failures/hangs, without deleting or skipping |

## Acceptance Criteria

- [ ] All headless suites at least match baseline (27/29, with the other two unchanged or fixed). All new tests pass.
- [ ] After 20 consecutive switches at any R5 stage, machine state, art and door collision remain consistent.
- [ ] Repeated hitstop on moving bridge causes no teleportation or NaN coordinates.
- [ ] Under repeated reversals sprite, movement and attack directions agree. No lingering landing pose.
- [ ] New jump parameters preserve R4 and R7 switch requirements.
- [ ] Main structures that look standable or blocking match their collision outlines.
- [ ] Evidence directory contains every phase's screenshots and GIFs.
- [ ] Walkthrough in `game/README.md`, level document P4 and known issues stay in sync.
- [ ] Measure frame times and input-to-action latency. Determine whether remaining "stutter" is frame drops, input lag or animation timing before selecting another optimization.

## Non-Goals

- Keep plot, character, enemy stats and GDD rules unchanged (D8 excepted, but also deferred this round).
- No new moves or redrawn Elias frames. Duration changes may be re-exported through the pipeline.
- No commits, pushes, merges or test deletions.

## GDD Update Required?

No. This pass changes no GDD rules and defers D8. Update level document P4, `game/README.md` and known issues by phase as above.

## Working agreement (mandatory)

> **For Codex:** This is your task brief. Read the whole document first, but **run only the single phase Claude specifies each time** (the `codex exec` invocation specifies "execute phase N"). Stop after completing it and report in Chinese: files changed, tests, screenshot locations and unfinished work. Claude reviews and the lead confirms before another run starts the next phase.

1. **Branch:** Work on the `fix/slice-review-2026-11-03` feature branch already selected by Claude (based on `demo`). **Codex must not commit, push or switch branches** and edits only the worktree. Claude commits after lead confirmation, using Conventional Commits and `Spec: design/quick-specs/slice-review-2026-11-03.md` in the body.
2. **Read first:** `CLAUDE.md`, `.claude/docs/coding-standards.md`, `docs/engine-reference/godot/VERSION.md` (Godot 4.7.2, authoritative for API changes after 4.4), `game/README.md`, `production/qa/known-issues-2026-11-02.md` and `design/levels/vertical-slice-outer-core.md`.
3. **The game project is in `game/`.** Root `project.godot` is a template shell. Leave it alone.
4. **Store values in exported variables or data files** without hard-coding. Elias action timings come from the sprite manifest:
   - For frame timing, use the art pipeline `assets/characters/elias_final/source/actions_final.py` → `export_godot.py` and re-export. **Never hand-edit** `game/assets/characters/elias/manifest.json`.
   - Make logic-only changes (acceleration, gravity, cancel windows, state changes) in `game/player/`.
5. **Test before fixing.** Write a failing headless test on the old code for each logic defect and make it pass. Put tests under `game/tests/` using the existing `*_checks.gd` style. Run `godot --headless --path game -s res://tests/<name>.gd`.
6. **Capture visible changes**, saving evidence to `production/qa/evidence/slice-review-2026-11-03/<phase>/`. See existing `tests/capture_*.gd`. A parse-only pass is insufficient.
7. **Regression:** Run all headless suites at the end of every phase. Baseline is 27/29 passing. `foreground_freight_checks` and `foreground_motion_checks` already fail. Results must not worsen.
8. **The lead confirmed default decisions D1–D8.** No need to ask again. Stop and ask about design questions outside this spec.
9. Phase 0 (first run): only organize this plan into `design/quick-specs/slice-review-2026-11-03.md`, with no code changes.
10. Never use options that bypass sandbox or approval. Work only within `workspace-write`.
