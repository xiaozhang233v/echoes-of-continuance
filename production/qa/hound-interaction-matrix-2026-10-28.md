# Hound interaction matrix (2026-10-28)

- **Scope:** Every attack between Elias and the five mechanical hounds (patrol, scout, arc, cannon and armored), in both directions.
- **Method:** Read the code, then measured with two rounds of headless probes (`--headless --path game`), recording both sides' animations, flashes, sparks, hitstop, camera shake and knockback.
- **Page version:** https://claude.ai/artifact/FG4q2ZYz9vmwrqx4uhXP4V (three images: paralysis frame, running backward after a hit, air-slash hitbox).
- **Lead decision (2026-10-28):** Implement both P1 and P2, follow the recommendation for P3. G1 requires new Elias `shocked` art. Changes allowed in player.gd, elias_visual.gd, hound.gd, hound_variant.gd, bulwark.gd and core/feel/.
- The "Cannon-shot hit animation and interaction (Elias)" session owns cannon shots against Elias. Only results are recorded here.

## Counts (at audit time)

56 cells: 15 complete, 25 partial, 11 missing, 3 pending, 1 by design, 1 owned by another session. Two more moves (downward slash and pulse) are not in the game.

## Matrix A: hound attacks Elias (19 cells)

| # | Attack | Elias reaction | Effects · hitstop · shake · knockback | Hound follow-up | Status | Code | Gap |
|---|---|---|---|---|---|---|---|
| A1 | Patrol: pounce hits | pinned loops; white flash on impact | Spark 0.8, shake 0.24; no hitstop | pin, stands on him at 37 px | Partial | `hound.gd:417` | G3 |
| A2 | Patrol: one bite per second while pinning | Still pinned, flashes white | White flash only; nothing handles pin_bite | pin loops | Partial | `player.gd:463` | G3 |
| A3 | Patrol: shaken off with K | pin_break + air gust | No hitstop on escape; push hitbox hits hound again at tick 7 (only 2 ticks of hitstop) | stagger replays; arc vy −200 → −65 | Partial | `player.gd:615`, `slice_world.gd:477` | G3 |
| A4 | Patrol: pounces into invincibility or slide | None (by design) | Landing dust | Lands in front of him and enters whiff for 40 ticks, battery exposed | Complete | `hound.gd:423` | — |
| A5 | Patrol: death explosion | Normal hurt 14 ticks, knockback 180 | Explosion strip, amber flash, spark 1.8, debris, hitstop 4, shake 0.75 | Disappears | Partial | `slice_world.gd:589` | G6 |
| A6 | Scout: quick bite | hurt 14 ticks, knockback 180 | Spark 0.4, shake 0.12; no hitstop | retreat, then chase | Partial | `hound_variant.gd:369` | G4 |
| A7 | Scout: bite during damage invincibility | None | Still produces sparks and shake (false hit) | retreat | Partial | `hound_variant.gd:371` | G4 |
| A8 | Scout: smoke canister | None; harmless | Landing dust, smoke for 3 s | Returns to chase after throwing | By design | `hound_variant.gd:437` | — |
| A9 | Scout: after bite | — | — | retreat 16 ticks, then chase | Complete | `hound_variant.gd:513` | — |
| A10 | Arc: discharge | hurt 14 ticks, then idle during 21 ticks of paralysis | Spark 0.9 at hound's feet, one arc to Elias; no hitstop or shake | recover 12 | Missing | `hound_variant.gd:390`, `elias_visual.gd:115` | G1 |
| A11 | Arc: electrical field after death | As above; hits every 0.8 s (probe lost 3 health in 2 s) | No body sparks, shake or hitstop | — | Missing | `arc_field.gd:48` | G1 |
| A12 | Arc: after discharge | — | — | recover 12 | Complete | `hound_variant.gd:513` | — |
| A13 | Cannon: shell | shot_hit / shot_hit_air | Impact burst, hitstop 6/3, shake 0.45 | — | Other session | `hound_variant.gd:670` | — |
| A14 | Cannon: after burst | — | — | reload 40 ticks, weakpoint 36 ticks | Complete | `hound_variant.gd:513` | — |
| A15 | Armored: shield bash | knockdown 48 ticks, invincible throughout | Spark 0.7, shake 0.21; no hitstop | Pushes against target on hit → recover 46 | Partial | `bulwark.gd:180` | G4 |
| A16 | Armored: bash during damage invincibility | None | Still produces sparks and shake (false hit) | recover | Partial | `bulwark.gd:182` | G4 |
| A17 | Armored: bash misses | — | — | Hits wall or player slides away → recover 46 | Complete | `bulwark.gd:187` | — |
| A18 | Armored: death explosion | Normal hurt | Same as A5 | Disappears | Partial | `slice_world.gd:589` | G6 |
| A19 | End of all ordinary hurt reactions (A5 A6 A10 A11 A18) | At the end of the 11-tick lock, residual knockback is about −100 px/s: slides backward facing the enemy while visuals play run then run_stop | — | — | Partial | `elias_visual.gd:187` | G5 |

## Matrix B: Elias attacks hounds (37 cells)

Downward slash and pulse are omitted: the manifest lists animations, but the game has neither move (G14). "Shake off" applies only to patrol hounds.

| Hound · state | Combo hits 1–3 | Air slash | Push K | Break pin |
|---|---|---|---|---|
| Patrol: guard, chase, wait for slot, telegraph, pounce, recovery | Complete: hurt 12 ticks, knockback 150, white flash, spark 1.0, hitstop 3/4/7, shake 0.22/0.22/0.45; kill: falls, overloads for 3 s, explodes, hitstop 8, debris | Missing: out of reach (G2) | Complete: stagger 18 ticks, pushed 240 with small hop, hitstop 2, dust, shake 0.15 | Partial: hit twice (G3) |
| Patrol: weakpoint window (whiff 36 ticks, shock 1.5 s) | Complete: no hurt or retreat; white flash, spark 1.4, +2 hitstop, 0.25 s slow motion the first time | Missing (G2) | Partial: no hound reaction, Elias still gets 2 hitstop and dust (G10) | — |
| Patrol: dormant | Missing: blade passes through solid body with no reaction (G12) | Missing (G2, G12) | Missing: only Elias's air gust (G12) | — |
| Patrol: death overload for 3 s | Pending → lead chose to retain pass-through (G13) | Pending → same as left | Pending → same as left | — |
| Scout: any state | Complete: shatter 36 ticks, hitstop 8, sparks and debris | Missing (G2) | Partial: shattering by push has only push feedback (G11) | — |
| Arc: normal, charging, discharging | Complete: hurt, knockback 160, discharge interrupted; on kill: death 72 ticks + 5 s arc field | Missing (G2) | Partial: after 12 hurt ticks slides upright in idle for 6 ticks (G9) | — |
| Cannon: normal, stationary, firing burst | Complete: hurt, knockback, burst interrupted; on kill: death 60 ticks | Missing (G2) | Partial: same as arc hound (G9) | — |
| Cannon: reload weakpoint, 36 ticks | Complete: no hurt; white flash, spark 1.4, hitstop +2 | Missing (G2) | Partial: no hound reaction (G10) | — |
| Armored front: guarding, approaching, recovering | Complete: block, cooling light flashes; Elias deflects with retreat 150; white spark 0.6, hitstop 2 | Partial: only within 36 px of ground (G2) | Partial: hound blocks but Elias is not repelled (G7) | — |
| Armored front: telegraph, bash, turn, search, stagger | Partial: Elias deflects, shield does not react (G7) | Partial (G2, G7) | Partial: shield does not react, Elias is not repelled (G7) | — |
| Armored rear: guarding, approaching, recovering | Complete: vent_hurt 12 ticks, weakpoint feedback; on kill: explodes after 3 s overload | Partial (G2) | Partial: stagger pushes 200, but after vent_hurt it turns for 5 ticks then restarts the turn (G8) | — |
| Armored rear: turning, telegraph, bash | Partial: only white flash and weakpoint sparks, with no cooling-box cue (G8) | Partial (G2) | Complete: stagger, interruption, push 200 | — |

## Gaps and fixes (lead approved the recommendations)

| Gap | Cells | Fix | Type |
|---|---|---|---|
| G1 Arc paralysis has no animation | A10 A11 | Draw new Elias `shocked` (shock flinch, rigid tremor ×2, release); tremble for the duration of paralysis. Amber arcs on the body, hitstop 4, shake 0.3. First produce 1 sample image. | Code + effects + new animation (2–3 Codex runs) |
| G2 Air slash cannot reach | B air-slash column | Air attacks use the air_slash hit window (7 ticks from tick 4) and hit point (50.4, −49); one slash per press, damage 1 | Code |
| G3 Patrol pin sequence | A1 A2 A3 | Pounce impact hitstop 5. Each bite (pin_bite) gets a small spark, shake 0.15 and hitstop 2. A dislodged hound is excluded from that push's hitbox. Escape hitstop 4, hound flashes white with sparks. | Code + effects |
| G4 Heavy hitstop and false hits | A6 A7 A15 A16 | Shield bash hitstop 8, quick bite 3. Hits during damage invincibility show a small "blocked" spark 0.35 and no shake | Code |
| G5 Runs backward after taking damage | A19 | Play hurt fully. When residual velocity opposes facing, skip run and return directly to idle | Code |
| G6 Death explosion feels too light | A5 A18 | Use existing knockdown | Code |
| G7 Armored hound front | B front rows, both | While busy, stay uninterrupted; white shield spark and flashing shield light. A frontal push is blocked like a frontal strike: Elias deflects and is repelled without successful-push hitstop or dust | Code + effects |
| G8 Armored hound rear | B rear rows, both | While busy, stay uninterrupted; vent sparks, gray-white steam and cooling light. During rear-push stagger hold the final vent_hurt frame | Code + effects |
| G9 Arc and cannon hounds when pushed | B push K | Hold the final hurt frame during stagger | Code |
| G10 Push during weakpoint window | B weakpoint-window push K | Keep the hound in place; flash white at 0.4 with a small puff of dust. Remove Elias's hitstop | Code |
| G11 Scout shattered by push | B scout push K | Use kill feedback: hitstop 8, shake +0.25, debris | Code |
| G12 Attacking a dormant hound | B dormant row | Show "ineffective": blunt white spark, Elias deflects backward, hound flashes white without waking or losing health | Code + effects |
| G13 Attacking an overloading corpse | B overload row | Continue passing through (GDD: corpses have no hitbox) | No change |
| G14 Downward slash and pulse are still unavailable | — | Outside this task; separate work recommended | — |

## Notes

- Elias's hurt, knockdown, death, shot_hit and shot_hit_air all have a pure white silhouette baked into frame 0 at export, plus a `flash_white` event. Hound sprites do not. Newly drawn `shocked` uses the same Elias export method.
- Probe scripts stayed in the session temp directory outside the repository. Checks for this task will go into `game/tests/hound_interaction_checks.gd`.

## Implementation results (evening of 2026-10-28)

- **Matrix:** 51 of 56 cells complete. The lead chose to retain 3 as-is (G13, attacks still pass through corpses). One is by design (smoke canister), and one belongs to the cannon-shot session. Downward slash and pulse are outside this task (G14).
- **Spec:** `design/quick-specs/hound-interaction-pass-2026-10-28.md`. GDD `design/gdd/enemies.md` changed in three places: C1-3 dormancy, C2 patrol hound death and C2 arc hound attack.
- **Code:** player.gd, elias_visual.gd, hound.gd, hound_variant.gd (Slug and shot_hit untouched), arc_field.gd, bulwark.gd, slice_world.gd, core/feel/feel_fx.gd (added `steam()` and `crackle()`).
- **New animation `shocked`:** 42 ticks, `cancel_from` 36.
  - Assets are in `assets/characters/elias_final/source/final_shock/`, using 3 Codex runs. c1 and c2 used cyan backgrounds and were discarded but retained for the record. c3 uses a magenta background and c1's poses.
  - Both tremor drawings share the same legs (`lock_legs.py`).
  - The 120 version adds only this clip and all other files are byte-identical. All 424 files in the 88 version are byte-identical.
- **Tests:**
  - New `game/tests/hound_interaction_checks.gd` has 43 checks. On pre-change code all 26 checks covering changed cells failed. After changes 43/43 passed.
  - The paralysis check in `variant_and_feel_checks` now recognizes the `shocked` lock with the same requirement, 52/52.
  - Others: enemy_body 39, vertical_slice 71, slice_foundation 38, slice_route_playthrough 44, shot_reaction 38, combat 45, defense 51, all passed.
- **Evidence:** one window launch, `game/tests/capture_hound_interactions.gd`, 31 images in `production/qa/evidence/hound-interactions/`.
- **Tunable details:**
  - Body arcs (`FeelFx.Crackle`, 2–3 redrawn every 3 ticks) and vent steam (`FeelFx.steam`) look thin and faint in the dark. Quantity and thickness can strengthen them. After reviewing evidence on 2026-10-28, the lead chose to retain current intensity.
  - The arc field can hit again every 0.8 s (ordinary damage invincibility still applies). This existing rule was retained.

## G14 downward slash and pulse (evening of 2026-10-28)

- **Spec:** `design/quick-specs/plunge-and-pulse-moves-2026-10-28.md` (lead approved airborne ↓/S + J for plunge; L for auto-aimed pulse, 3 charges, 1 recharged every 2.5 s).
- **GDD:** `design/gdd/enemies.md` changed in two places: C1-12 head contact (plunging onto the head hits and bounces) and C2 armored frontal immunity (includes plunge and defines front/rear calculation).
- **Code:**
  - `game/player/player.gd`: plunge and pulse states, charges and recharge;
  - `game/player/elias_visual.gd`: clip mapping and jump_rise after bouncing off a head;
  - New file `game/player/pulse_bolt.gd`: light projectile;
  - `game/slice/slice_world.gd`: S, ↓ and L bindings, plunge hitbox, auto-aim, point-blank hits and projectile resolution;
  - `game/slice/slice_hud.gd`: 3 charge arcs to the right of the anchor ring.
  - Hound scripts are unchanged. Both attacks use existing `take_hit`.
- **Implementation detail added:** When an awake hound is directly below the gauntlet (between Elias and the spawn point), the projectile cannot travel down to it. On the firing tick, it immediately hits the hound's upper edge. Added to the spec's edge cases.

### Two columns added to Matrix B

| Hound · state | Plunge (damage 2) | Pulse (damage 1) |
|---|---|---|
| Patrol: normal | Complete: hurt, knockback, hitstop 7 | Complete: auto-aim, hurt, hitstop 2 |
| Patrol: weakpoint window | Complete: no hurt, hitstop 9 | Complete (same path) |
| Patrol: head | Complete: loses 2 health, Elias bounces at 0.7 jump speed | — |
| Patrol: dormant | Complete: white spark, no damage or wakeup | Complete: projectile dissipates; excluded from targeting |
| Patrol: death overload | Passes through (G13) | Passes through |
| Scout hound | Complete: shatters, hitstop 8 | Complete: shatters, hitstop 8, debris |
| Arc hound | Complete: hurt, interrupted | Complete: two shots kill from over 300 px away, outside arc field reach |
| Cannon: reload weakpoint | Complete: no hurt | Complete: no hurt, hitstop 4 |
| Armored: rear | Complete: landing on the vent half deals damage and releases steam | Complete: loses 1 health with steam |
| Armored: front | Complete: landing on the shield half is blocked and plays block | Complete: projectile disperses against the shield and plays block |

### Tests and evidence

- **New test:** `game/tests/plunge_pulse_checks.gd`, 56 checks, all passed.
- **Test sensitivity:** Intentionally broke three behaviors (horizontal flight instead of auto-aim, double-width plunge hitbox, no bounce on a head hit). All 17 corresponding checks failed and passed again after restoration.
- **Other tests:**
  - Existing: hound_interaction 43, enemy_body 39, variant_and_feel 52, vertical_slice 71, slice_foundation 38, slice_route_playthrough 44, shot_reaction 38, combat 45, defense 51;
  - Prologue and others: action 38, run 88, traversal 50, pressure 136 and the remaining headless suites.
  - All passed.
- **Two window-only suites (unrelated to these changes):**
  - `foreground_freight_checks`: checks the foreground freight vehicle at 1/60 s per frame. Headless frames vary in duration, failing 2/9.
  - `foreground_motion_checks`: waits for rendered frames that do not arrive in headless mode and times out.
  - Both test the prologue foreground without interacting with Elias.
- **Evidence:** one window launch, `game/tests/capture_plunge_pulse.gd`, 26 images in `production/qa/evidence/plunge-pulse/`.
  - The screenshots of plunging onto the armored hound were staged by moving it onto the high ground in C2. The C3 corridor ceiling is only 186 px high and Elias cannot get above the hound, so a plunge onto it cannot actually be performed in R6.
