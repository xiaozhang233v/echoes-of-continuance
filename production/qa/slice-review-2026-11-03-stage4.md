# Stage 4: scene structure and art logic

Work followed `CODEX_TASK_slice-review-stage4-2026-11-04.md` in the repository root and covered only stage 4. There was no commit, push or branch switch. The branch remains `fix/slice-review-2026-11-03`.

## Scope and piece counts

Under the task's counting rules, repeated placements of a piece count once. Replacements and moves do not count as additions. All pieces reuse `kit_v1`. No assets were generated and no systems, classes or configuration files were added. The art changes add no collision. R4 only splits the roof texture, retaining the original collision rectangle and layer.

| Room | Changes this stage | Additions |
|---|---|---:|
| R1 | Three gurney stations with existing overhead rails, wall terminals and stools. Moved the cart and tinted decorative terminals warm gray. The cable keeps its hazard sign and floor hatching and now emits intermittent small sparks. The prompt now uses `Shift  slide through` through the translation table. | 4 |
| R2 | Confirmed the sequence of watching the tell, dodging, waiting for the miss and counterattacking. K is prompted only when pinned. Prompts use the translation table. The death warning begins on frame one. The original 192 ticks from death to explosion, damage, radius and blast timing are unchanged. | 0 |
| R3 | A refused Present switch displays `Blocked here — walk a few steps to open floor` with the existing outline and HUD pulse for that refusal. At `TRIAL_X=5120` to the right of the bench, a cyan Q indicator appears after taking the Anchor and disappears on the first successful switch. Removed two decorative cyan-screen machines and replaced the decorative door bay with a plain wall bay. | 1 |
| R4 | Present gains a roof break, hanging broken beam, large fallen slab, exposed broken beam on the east side, debris at the pit bottom and a highlight on the last standable edge. Existing slab pieces finish the roof cut. After collapse, the platform shows wreckage and emits dust. Respawn ends the old collapse Tween, restores the platform and hides the wreckage. `FAR_BURIED` textures stack to the roof. Removed roots and an obscuring foreground beam, and moved rubble into the pit. The Memory floor and roof remain intact. | 8 (6 for the fracture sequence, 1 platform wreck and 1 blockage patch) |
| R5 | Stage 3 work retained without changes. | 0 |
| R6 | The existing puddle texture spans the full 220 px, with a broken junction box, hanging cable and hazard hatching at the end. Segmented amber arcs appear on the water with unchanged hit detection. The original implementation lacked C2/C3 gating. Bulwark is now dormant and invulnerable until C2 is cleared. The first actual rear hit and first actual fall into the trap each show a prompt once. The hatch already has a rim, bolts and hinges, so no more pieces were added there. | 3 |
| R7 | Tower frames and vertical hydraulic pipes flank the bridge slot. Steep fallen slabs and broken beams replace two shallow ramp textures. The Memory stairs are intact. A warm gray tint neutralizes static cyan points on the center and side towers. Working control indicators and wiring stay cyan. Mechanism rules, wiring and collision are unchanged. | 4 (including 2 types of bridge-slot support) |
| R8 | Three small windows became a continuous observation opening with a 960 px frame span and 900 px clear between columns. The assembly reuses wall bands, observation window crops, structural columns, city towers and settlement art. The floor and outer boundary collision are unchanged. | 6 (conservative count including the structural assembly, with 2 new distant placements) |

The four R1 pieces are the repeated gurney, rail, wall terminal and stool. The cart only moved. Four short R4 edge highlights, one on either side of CRACK and FAULT, count as one piece. None project into the void. The four R7 pieces are the tower level, vertical pipe, fallen slab and broken beam, counting repeated instances once. All counts fall within the task limits.

The ending card gained `Replay` (replay) and `Quit` (quit). Both stay hidden and disabled until the fade completes. Replay then receives default focus. Up/Down, Enter and the mouse are supported. Text comes from `tr()` and actions accept injected callbacks. Independent review found that `current_scene` was empty after PixelDisplay moved the scene into a SubViewport, so a direct reload failed. Replay now restores the root scene before calling `reload_current_scene()`, and the existing PixelDisplay reuses its viewport to take over the new scene after `scene_changed`. Two consecutive actual replays were verified without introducing a new display system.

## Visual language review

| Cue | Review and action |
|---|---|
| Standable | R4 places short highlights only at the ends of actual floor. Damage sits on the sides and down in the pit. The original glint had center alpha of only 40/255 and looked too faint in the window. A fixed center crop and increased node opacity multiplier make short pale edges visible on both banks in the final detail shot. |
| Interactive | Removed cyan from decorative R1 terminals and static R7 tower connections. Removed decorative cyan screens in R3. The Anchor, switch indicator, R5 terminal/wiring, R7 control indicators and active wires retain cyan. No decorative cyan lamps were added in R2, R4 or R8. |
| Hazard | The R1 cable pairs sparks with hatching. The R6 puddle pairs amber arcs with hatching at the end, and the maintenance hatch keeps its hazard sign. Hazard hatching is reserved for hazards. |

The R5 source has no changes in this stage. The cyan wiring visible in its comparison comes from stage 3.

## Check results

Wrote `game/tests/room_readability_checks.gd` first and recorded **14/40 failures** against unmodified production code at `.scratch/stage4-red.txt`. A real replay regression was then added: `.scratch/stage4-replay-red.txt` records **2/68 failures** caused by empty `current_scene`. After the fix the full readability suite **passed 69 checks**.

Only the eight specified suites ran in final verification. Combined output is at `.scratch/stage4-green.txt`. Every suite exited 0:

| Check | Final result |
|---|---|
| `room_readability_checks` | 69 passed: texture rectangle unions, collapse visibility/respawn, column positions, bidirectional switching at the practice point, continuous warning, C2/C3 gating, two one-time hints, R8 floor, button fade gating and keyboard/mouse input, and two actual replays |
| `slice_collision_checks` | 35 passed |
| `layer_state_checks` | 2836 passed |
| `puzzle_feedback_checks` | 78 passed |
| `background_seam_checks` | 0 unaccepted observations, 9 existing or design-required differences |
| `vertical_slice_checks` | 74 passed |
| `slice_route_playthrough` | 52 passed after the complete run to R8, 4 health remaining, 0 deaths |
| `reachability_checks --fixed-fps 60` | 2818 passed in 561 attempts. R4 forward route passed. Sweep took about 30.6 seconds. |

The only newly accepted seam difference is the intact roof at `Rect(7470,116,400,53)` in R4 Memory, corresponding to the required Present opening. The other 8 are existing R7 bridge-slot differences. The unfinished edges of the actual break were fixed and received no exemption. The dual-layer art check allows narrow exceptions only at the specified R4/R7 coordinates for Present broken beams and cut faces. The R2 text assertion was updated to the new lesson. Two standalone C3 tests now establish that C2 has cleared, preserving the original combat assertions.

`git diff --check` passed. Comparing protected files, `exports/` and `production/session-logs/` with the starting SHA256 snapshot found **0 changes**. Pre-existing user changes were preserved. The root `project.godot` was unchanged.

Environment messages remain: Godot could not read the system certificate store inside the sandbox, the windowed renderer could not write some shader caches, and several existing suites still reported unreleased RID/ObjectDB/resources at exit. Translation import also reported editor cache/settings write failures in the user directory. `text.csv` imported successfully and assertions verified the actual prompts. Final required checks had no script parse/runtime errors. The engine messages were retained and the sandbox was not bypassed. The task assigns full regression to Claude outside the sandbox.

## Windowed evidence and observations

Directory: [stage-4](evidence/slice-review-2026-11-03/stage-4/). The same `game/tests/capture_stage4.gd` ran on `game/` and `.scratch/stage2-old/game` in real Windows / OpenGL windows rendering at 1280×720. Both final capture runs exited 0.

- `old/01…16`: old R1–R8 panoramas in both layers.
- `new/01…16`: new R1–R8 panoramas in both layers.
- `compare-01…16`: 2560×720 side-by-side images, **old on the left and new on the right**, at the source capture's original pixel scale.
- `new/17-r4-fault-chain.png`: the complete fracture sequence from roof to pit bottom, with highlights on both edges.
- `new/18-r4-platform-collapsed.png` and `new/19-r4-far-buried.png`: platform wreckage and the blockage reaching the roof.
- `new/20-r6-puddle-powered.png`: source of the electrical leak, amber arcs and end hatching.
- `new/21-r8-overlook.png` and `new/22-ending-card.png`: observation opening and ending buttons.
- `new/23-replay-restored.png`: return to R1 after reloading with the actual Replay button.

There are 16 comparisons and 39 original captures. Every comparison and detail shot was opened. These observations await art sign-off:

| Room/view | Observed |
|---|---|
| R1 | Three bed groups and wall terminals now read as repeating workstations. Rails, stools and the cart are easy to identify in Memory. Present is still dark overall. |
| R2 | Arena and enemy positions look essentially the same. One panorama cannot establish lesson order or warning duration. Runtime checks cover both. |
| R3 | The two decorative cyan screen locations are clear. The Anchor bench still glows cyan. The overview stages the room before pickup, so it does not show the post-pickup Q indicator. Tests verify visibility and switching in both directions. |
| R4 | The roof break, angled hanging steel beam, large fallen slab and pit debris fit together in frame. Highlights mark the actual floor ends. Wreckage is visible in the pit after collapse. Memory has an intact roof and floor. The blockage reaches the roof but vertically repeated slab patterns remain visible. |
| R5 | Furnishings in both layers are preserved and the stage 3 distribution wiring is visible in Present. |
| R6 | The water base color is dark, but the continuous amber arcs, leaking junction box and hanging cable are clear. Hatching is visible at the right end. Memory has no electrified water effect. |
| R7 | The center tower and hydraulic columns on either side form a mechanical assembly. The static tower appears warm gray. Small broken fallen slabs and beams replace the original shallow Present ramps. The Memory stairs remain intact. |
| R8 | Three small windows now form one wide opening without a center mullion. The city has depth and tiny cream-colored lights mark the settlement on the right. The floor is continuous. The warm lights remain weak in the thumbnail and the opening reads as a low horizontal viewing band. |
| Ending/replay | Both buttons are fully visible. Replay has the default cyan focus border. Replaying visibly returns to Elias, the treatment pod and HUD in R1. |

The older project is `98c5274` and predates the stage 3 commit. Differences in R7 bridge width, stairs, controls and wiring include earlier stages, as does R5 wiring feedback. Use the worktree diff to identify changes specific to stage 4. The comparison images span multiple stages.

## Missing pieces and lead programmer review

- The existing kit had no medical curtain or dedicated divider piece. This stage used existing `girder_beam_a` for the rail above the beds. No replacement asset was generated.
- No missing pieces blocked implementation. R8 uses the existing city and settlement with few pixels of warm light. The evidence also retains the R4 blockage's repeating slab texture for the lead programmer to judge whether further art is needed.
- Implementation, specified suites and windowed evidence for this stage are complete. Other stages and the full regression were not run. Art quality, what first-time players understand without guidance, and final readability remain for the lead programmer to review.

Run result: OBSERVED — Inspected panoramas in both layers, the complete R4 fracture and wreckage, the powered R6 puddle, the R8 viewing opening, the ending card and the real replay returning to R1. See the evidence directory above.

## 2026-11-04 Rework verification

Following `CODEX_TASK_slice-review-stage4-fix-2026-11-04.md`, only three items were fixed. In R4, two existing angled fallen slabs replaced the flat-topped `collapse_block_a` and were lowered with the broken beam, debris and rubble. The top edges of the five pit textures are at `ground + 100/165/100/200/385`, and all bottom edges fall below the normal ground-level camera view. The roof cut now also opens the dark Present backing, revealing the original sky directly, with existing broken beams breaking up both ends. A conservative count including the end caps, highlights and dark fill gives 11 pieces (repeated pieces count once), within the limit of 14. The R1 wall terminals and R7 center/side towers use warm Present colors and the original Memory colors, with Memory-specific textures. Collision, gameplay and other stages' code were unchanged. No new assets.

The new debris-top assertion first recorded **2/74 failures** before rework (tops at y=621, 618, required minimum 690). After the fix, only the three required suites ran: `room_readability_checks` **75 passed**, `layer_state_checks` **2836 passed**, `background_seam_checks` **0 unaccepted observations, 9 previously accepted items**, all exit 0. Logs are at `.scratch/stage4-fix/`. `git diff --check` passed. Certificate store reads, windowed shader cache writes and seam-check exit cleanup still produced messages. No script parse/runtime errors occurred. Full regression was not run.

Recaptured `new/01, 02, 07, 08, 13, 14, 17, 19` in a window and updated the eight corresponding `compare-*` images. All were opened. The six panoramas keep original `old/` on the left. The added `compare-17/19` shows this round's saved `before-fix/` on the left. The right-hand image always shows the rework. Also saved [24-r4-fault-gameplay-view.png](evidence/slice-review-2026-11-03/stage-4/new/24-r4-fault-gameplay-view.png): Elias is at west edge `(7350,546)`, landed at `grounded=true`, follow camera center `(7460,360)`, zoom 1, viewport 1280×720. The floor edge is clear, the pit has no flat top near floor level and the bottom edges of the debris fall outside normal view. The roof shows the same sky as the breach. R1/R7 Memory is free of rust color while Present retains it. `capture_stage4.gd -- --fix-only` can recapture these nine images and update the comparisons. The original branch was retained without commit, push or branch switch.
