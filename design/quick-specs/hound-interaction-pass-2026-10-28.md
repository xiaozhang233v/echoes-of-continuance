# Quick Design Spec: Completing hound interactions

**Type**: Addition
**System**: Enemy combat interactions (five mechanical hounds ↔ Elias)
**GDD Reference**: `design/gdd/enemies.md` C1 rules 3, 6–9 and 12. C2 patrol hound, arc hound and bulwark.
**Audit basis**: `production/qa/hound-interaction-matrix-2026-10-28.md` (page version https://claude.ai/artifact/FG4q2ZYz9vmwrqx4uhXP4V)
**Date**: 2026-10-28
**Status**: Approved by the lead on 2026-10-28 (implement P1 + P2, follow recommendation for P3, draw new `shocked` for G1).

> **2026-11-04 slice update**: Aerial slash and plunge are disabled in the slice. G2 aerial slash rules remain for regressions with `air_moves_enabled` enabled. The current slice does not require them as controls or for completion.

## Change Summary

- **Addition:** Elias's arc paralysis reaction `shocked` replaces "play hurt, then stand idle".
- **Aerial slash:** Use air_slash's own hit definition so it can strike hounds.
- **Readability:** Fill in the "hit" and "ineffective hit" responses and missing hitstop from audit G2–G12.
- **Retained:** No shell changes (`design/quick-specs/elias-shot-reaction-2026-10-28.md`). Stats and rules stay the same except for the new dormant-target rule (G12).

## Motivation

- Of 56 audited cells, 25 were partial and 11 missing.
- If players cannot tell what hit them, from where, or why their attack failed, the game misses the GDD's aim: "short, precise and weighty: I understood it, then took it apart" (MDA: Sensation, Challenge).

## Design Delta

- **Current GDD C2 arc hound:**

  > A hit damages and paralyzes Elias. He cannot act while paralyzed.

  Append: "During paralysis he plays the `shocked` reaction with arcs crawling across his body."
- **Current GDD C1 rule 3:**

  > Dormant hounds must be awakened first and then stand guard.

  Append: "Dormant hounds resist hits: attacks and shoves deflect without damage or waking them."
- **Current GDD C2 patrol hound death:**

  > Elias and other enemies within the radius take damage.

  Replace with "Elias is knocked down (knockdown), and other enemies take damage." Handle bulwark self-destruction the same way.

## New Rules / Values

### G1 Arc paralysis `shocked` (new animation)

- **Trigger:** Arc hound discharge or an arc field hits. Lose 1 health and enter `shocked`.
- **Exceptions:**
  - While pinned by a patrol hound, deal damage with white flash and arc effects only. Skip this animation.
  - If shocked in midair, use the same clip and continue falling normally. Landing does not interrupt it.
- **Clip:** 42 ticks, 3 new drawings, 120 px, produced via sprite-gen.

  | Phase | Drawing | Ticks | Root motion |
  |---|---|---|---|
  | S0 impact | Body arches rigidly, arms stretch apart and stiffen, scarf bristles | 0–5 | Back about 20 px (−300 → −100 canvas px/s) |
  | S1 / S2 tremor | Two small variations of the same rigid pose (shoulders, fingers, scarf), alternating every 3 ticks | 6–35 | 0 |
  | Release | Reuse the hurt ending drawing, then add one in-between back to idle | 36–41 | 0 |

- **Lock:** `cancel_from` 36, matching the current 0.6 s paralysis. To change paralysis duration, change the clip, the data source. `paralyse_seconds` serves only as a fallback when the clip is absent.
- **Facing:** Turn to face the electrical source first, as with hurt.
- **Effects:**
  - During tremors redraw 2–3 short amber ArcBolt arcs on the body every 3 ticks.
  - Hitstop and shake on impact: discharge 4 ticks, shake 0.3. Arc field 3 ticks, shake 0.2.
  - Use Elias's current export convention for the white silhouette on frame 0, as in hurt and knockdown.

### G2 Aerial slash

- **Input:** Press attack off the ground for one aerial slash.
- **Hit:** Use the air_slash manifest hit, active for 7 ticks from tick 4. Hit point (50.4, −49), damage 1 (`air_strike_damage`).
- **Follow-up:**
  - Input another slash after this one reaches `cancel_from` (tick 11).
  - Does not chain into the ground combo.
  - Landing does not interrupt the slash.
- **Hound response:** Reuse ground hurt, vulnerability, kill and shield-block responses. Use hit 1 hitstop and shake.

### G3 Patrol hound pin

- **Pounce contact:** Hitstop 5. Keep existing sparks 0.8 and shake 0.24.
- **Each bite:** Hook the dog's `pin_bite` event at Elias's damage tick. Spark 0.5 at the mouth, shake 0.15 and hitstop 2.
- **K escape:**
  - Exclude the thrown dog from this shove's hit test.
  - The escape itself gives hitstop 4, dog white flash 0.5 and contact spark 0.6. Retain existing airflow.

### G4 Heavy-hit hitstop and false hits

- **Hitstop:** Shield bash hit 8 ticks, quick bite hit 3 ticks.
- **False hit:** If quick bite or shield bash contacts Elias during post-hit invulnerability:
  - Only a small "blocked" spark 0.35 at contact. No shake or hitstop.
  - A dodge via slide invulnerability still has no effect at all.

### G5 Hurt ending

- **Rule:** Once the hurt lock ends (11 ticks), if the body is still sliding with knockback and there is no direction input:
  - Let hurt finish visually, then return to idle. Skip run and run_stop.
  - With input, start running as usual.

### G6 Self-destruction

- **Rule:** A patrol hound or bulwark explosion hitting Elias uses existing `knockdown` (1 damage, 48 ticks, invulnerable throughout) away from the center.
- **Retain:** Explosion effect, hitstop 4 and shake 0.75.

### G7 Bulwark front

- **Frontal strike:**
  - Calm (guard, advance, recovery): play block as before.
  - Busy (tell, bash, turn, search, stagger): continue the current action. Give the shield a white spark 0.8 and brighten its light to 1.4 for 0.15 s.
- **Frontal shove:** As for a frontal strike, Elias plays deflect and recoils at 150.
  - White spark 0.6, hitstop 2, shake 0.12.
  - Omit the hitstop and dust for a successful shove.

### G8 Bulwark rear

- **All rear hits:**
  - Emit vent sparks 1.0 and a small puff of pale gray steam (scene-lit, non-emissive, about 0.4 s, dispersing up and back).
  - Vent light on for 0.3 s.
- **Busy (turn, tell, bash):** Keep the current clip.
- **Calm:** Play vent_hurt as before.
- **Rear shove:** Hold the last vent_hurt frame throughout stagger without automatically chaining into turn first.

### G9 Arc and gun hound stagger

- **Rule:** Play hurt, then hold its last frame until the 0.3 s stagger ends.

### G10 Shove during a weakness window

- **Applies to:** Patrol hound during whiff or shock, gun hound during reload.
- **Rules:**
  - Still no displacement (rule 8).
  - Dog flashes white at 0.4 and a small dust puff 0.4 appears at contact.
  - No Elias hitstop or shake. Read as "failed to move it".

### G11 Shattering a scout with shove

- **Rule:** Use kill feedback on shatter: hitstop 8, shake 0.4, fragments 1.2.

### G12 Dormant hounds

- **Rule:** Both strikes and shoves deflect, using the existing shield-impact response:
  - Elias plays deflect and recoils at 150.
  - White spark 0.6, hitstop 2, shake 0.12.
  - Dog flashes white at 0.3.
  - No damage, no waking.
- **Other damage sources:** Explosions and arc fields still cannot damage a dormant dog.

### G13 Corpses

- **Rule:** No change. Overloading corpses remain passable (GDD: corpses have no hit detection).

### New tuning parameters (all exported with defaults)

| Location | Values |
|---|---|
| hound | `pin_hit_stop_ticks` 5, `bite_hit_stop_ticks` 2, `bite_spark` 0.5, `bite_trauma` 0.15 |
| variant | `bite_hit_stop_ticks` 3, `paralyse_hit_stop_ticks` 4, `paralyse_trauma` 0.3, `blocked_spark` 0.35 |
| arc_field | `hit_stop_ticks` 3, `trauma` 0.2 |
| bulwark | `bash_hit_stop_ticks` 8, `blocked_spark` 0.35 |
| world | `pin_break_hit_stop_ticks` 4. Shatter feedback reuses `kill_hit_stop_ticks` |
| player | `air_strike_damage` 1 |

## Affected Systems

| System | Impact | Action Required |
|---|---|---|
| Elias (player.gd, elias_visual.gd) | shocked reaction, aerial slash hit and hurt ending | Change code |
| Elias sprites (elias_final) | Add shocked clip | Generate with sprite-gen, retime, export and sync with sync_art |
| Patrol hound hound.gd | Pounce contact, bite, dormant deflect | Change code |
| Variants hound_variant.gd, arc_field.gd | Paralysis, quick bite, stagger frame hold | Change code, leave Slug and shot_hit alone |
| Bulwark bulwark.gd | Bash hitstop, front/rear feedback, rear-shove frame hold | Change code |
| SliceWorld | Escape exclusion, shove branches, explosion knockdown | Change code |
| FeelFx | Body arcs, vent steam, shield sparks | Add functions only |
| GDD enemies.md | C1 rule 3, C2 arc hound, C2 patrol hound and bulwark deaths | Update, request separate approval |

## Acceptance Criteria

- [ ] **G1 discharge:** From impact until control returns, Elias plays `shocked` on every tick, never idle. Lock 36 ticks, record hitstop 4 and shake 0.3.
- [ ] **G1 arc field:** Same rule, hitstop 3 and shake 0.2.
- [ ] **G1 shock while pinned:** Shock deals damage only, remaining pinned.
- [ ] **G2 hit height:** At 40 px above ground, aerial slash hits patrol, scout, arc and gun hounds. At 60 px it misses.
- [ ] **G2 hit timing:** Active at air_slash ticks 4–10.
- [ ] **G3 pounce contact:** Hitstop 5.
- [ ] **G3 each bite:** Each has sparks, shake 0.15 and hitstop 2.
- [ ] **G3 escape:** The dog's stagger plays once and its parabola stays intact (upward speed stays near −200). Escape has hitstop 4.
- [ ] **G4 hitstop:** Shield bash hit 8, quick bite hit 3.
- [ ] **G4 false hit:** During post-hit invulnerability a bite or bash has only a 0.35 spark with no shake.
- [ ] **G5:** No run or run_stop after ordinary hurt without directional input.
- [ ] **G6:** Explosion hits play knockdown.
- [ ] **G7 frontal strike:** Hitting a busy bulwark leaves its clip unchanged and sparks its shield.
- [ ] **G7 frontal shove:** Elias plays deflect and recoils.
- [ ] **G8 rear strike:** Every rear hit sparks and steams at the vent. A busy bulwark retains its clip.
- [ ] **G8 rear shove:** Holds the final vent_hurt frame throughout stagger.
- [ ] **G9:** Arc and gun hounds hold the last hurt frame throughout stagger.
- [ ] **G10:** Shoving during a weakness window flashes the dog white without displacement or Elias hitstop.
- [ ] **G11:** Shattering a scout with shove gives hitstop 8.
- [ ] **G12:** Striking or shoving a dormant hound plays Elias's deflect, preserves hound health and leaves it dormant.
- [ ] **New Elias art:** 120 px, same palette. 88 px and 48 px sets remain byte-identical. No hound art changes.
- [ ] **No regression:**
  - Shell shot_hit unchanged.
  - All three combo hits can still land during a weakness window.
  - Sliding still dodges pounce, quick bite and shield bash.
  - All existing test suites pass.

## GDD Update Required?

Required. Update `design/gdd/enemies.md` C1 rule 3, C2 arc hound "Attack" and C2 patrol hound "Death" (including bulwark self-destruction) with the Design Delta wording above.
