# Quick Design Spec: Elias's reaction to gun hound missiles

**Type**: Addition
**System**: Elias hit reactions / gun hound fire
**GDD Reference**: `design/gdd/enemies.md` C2 gun hound. `design/quick-specs/elias-motion-feel-tweak-2026-10-14.md` (hurt lasts 14 ticks, `cancel_from` 11).
**Date**: 2026-10-28
**Status**:
- Approved by the lead programmer on 2026-10-28.
- Revised the same day: missiles in a volley hit consecutively and each deals damage. Leave 2.5 s between volleys (replaces the initial "graze and pass through").
- Front/back: turn first and always show a frontal impact.
- Art: ground candidate 2, air candidate 2.

## Change Summary

When a gun hound's missile (bullet) hits Elias, replace generic hurt with a dedicated ground or air reaction, an impact burst, hitstop, knockback away from the incoming projectile and screen shake. Later missiles in the volley hit in succession and each deals damage instead of passing through. Allow at least 2.5 s between volleys for player reaction.

## Motivation

Currently a bullet hit plays only 14 ticks of generic hurt and a white flash before the bullet vanishes. Further bullets during invulnerability also disappear silently. Players cannot tell what hit them or from where.

The lead's requirement: once a missile hits, subsequent missiles must also make contact. In exchange, leave a few seconds between volleys, but keep the gap reasonably short. (MDA: Sensation, Challenge)

Keep generic hurt and all other damage sources as they are.

## Design Delta

Current rule (`design/gdd/enemies.md`, C2 gun hound, "Firing"):

> It stands still first as its warning, then fires a visible volley of physical rounds from its back launcher. Walls block them. Dodge invulnerability lets the player pass through them, or the player can jump to evade them.

Append:

> On hitting Elias, play his shot reaction (`design/quick-specs/elias-shot-reaction-2026-10-28.md`). Later missiles in the same volley also hit consecutively and each deals damage. Leave at least 2.5 s between volleys.

## New Rules / Values

### 1. Resolve hits in this order

When a missile enters Elias's hurtbox, check in sequence:

1. **Pass through:** Inside slide invulnerability (slide ticks 4–15). No effect, as before. Sliding is the only way to pass through a missile.
2. **Block:** Protected by invulnerability from **another source**, including the entire knockdown, respawn protection or the 0.8 s after a patrol hound, arc or similar attack.
   - The missile bursts on contact with a small spark of intensity 0.35 and a small amber light for 0.05 s.
   - No damage, animation, hitstop, shake or white flash.
3. **Hit while pinned:** A patrol hound is pinning Elias. See section 6.
4. **Hit:** None of the above. Lose 1 health (the gun hound's `damage`) and enter the shot reaction.
   - If this removes the last health point, play death directly, retaining impact burst, hitstop and shake.
- Apart from rule 2, missiles that make contact with Elias always stop and explode at contact without passing through.

### 2. Shared ground and air behavior

| Item | Value | Reason |
|---|---|---|
| Hitstop | First hit of a volley: 6 ticks (0.10 s). Later hits: 3 ticks each | Elias's own combo uses 3/4/7 ticks and 8 on a kill. Being hit should feel slightly heavier than attacking. Halve subsequent stops so three hits do not freeze play for 0.3 s |
| Screen shake | Trauma 0.45 per hit, accumulates up to 1 | Initial displacement about 1.8×1.2 px on hit 1, matching Elias's third combo hit |
| White flash | `flash_white` event at clip ticks 0–1 | Keep it out of the sprite drawings |
| Invulnerability | 0.8 s (48 ticks) from impact. **Blocks other enemies only, never missiles** | Missiles must be able to hit consecutively |
| Facing | Turn to face the incoming missile | Frontal impact art, see section 5 |
| Knockback direction | Use the horizontal component of missile velocity rather than the difference between two positions | Firing diagonally down from a platform cannot reverse the push. If the horizontal component is 0, move opposite the current facing |
| Burst | At contact point, see section 8 | — |

### 3. Ground clip `shot_hit`: 3 new drawings (candidate 2)

| Frame | Drawing | Ticks | Root motion (canvas px/s) |
|---|---|---|---|
| S0 impact | Shot in the chest. Torso snaps back, head whips back, arms fling apart, knees buckle, scarf flicks forward | 6 (0–5) | 300 → 200 |
| S1 stagger | Half step backward, back hunched, bracer hand guards chest, other hand hangs low | 8 (6–13) | 200 → 0 |
| S2 steady | Regains balance in half crouch, bracer hand at chest, head raised to watch shooter | 8 (14–21) | 0 |

- 22 ticks total (0.37 s), `cancel_from` 16 (0.27 s lock). Finish into idle.
- Knockback per hit about 38 px (S0 25 px + S1 13 px), a little over one body width. Existing hurt moves about 15 px.
- Comparison: hurt 14 ticks, locked 11. Knockdown 48 ticks, locked 40.

### 4. Air clip `shot_hit_air`: 3 new drawings (candidate 2)

| Frame | Drawing | Ticks |
|---|---|---|
| A0 impact | Torso bends back in midair, legs swing forward, arms spread, scarf snaps forward | 6 |
| A1 backward tumble | Lean back, tuck knees, protect head and chest with bracer hand | 8 |
| A2 straighten | Return to upright falling posture, arms spread for balance, looking at shooter | 6 |

- 20 ticks total, `cancel_from` 14. Finish into jump_fall.
- **Airborne condition:** `is_on_floor()` is false at the moment of impact.
- **Horizontal knockback:** Velocity is the away direction × 260 px/s, decaying at 900 per second under existing aerial reaction rules, for about 37 px of displacement.
- **Vertical velocity:** Use min(vy, −160) for a small upward bump, then apply normal gravity.
- Double-jump count stays unchanged.
- **Landing:**
  - During lock (first 14 ticks): continue at tick 6 of ground `shot_hit` (S1 stagger) and remain locked until ground clip tick 16.
  - After lock: normal landing animation.

### 5. Front and back

Always turn toward the shooter first and use a frontal reaction. This matches existing slice hurt and knockdown (`face_attacker_on_hurt` is enabled).

### 6. Shot interrupts

| Action when hit | Result |
|---|---|
| Three-hit combo | Shot takes priority. Cancel combo and discard buffered next hit |
| Sliding inside invulnerability (ticks 4–15) | Missile passes through with no effect |
| Sliding outside invulnerability (ticks 0–3, 16 onward) | Cancel slide and play `shot_hit`. Stay low under an obstruction that prevents standing, as in existing hurt |
| Pinned by patrol hound | Damage, flash, burst, hitstop and shake, **without shot animation or knockback**. Remain pinned. Keep the pin damage cadence |
| pin_break, deflect, shove (K) | Replace with shot reaction |
| Already in a shot reaction (next missile in volley) | Restart at S0 and reapply knockback, section 7 |
| Knockdown or other-source invulnerability | Block (section 1, rule 2) |

### 7. Later missiles in the same volley (consecutive hits)

- The gun hound fires 3 missiles per volley, 8 ticks apart at 520 px/s, separated by about 70 px. After hit 1, hits 2 and 3 arrive at about +10 and +20 ticks.
- **Each missile hits and removes 1 health.** A full volley costs 3 health (Elias has 5).
- Each restarts the reaction at S0 and reapplies knockback. A full volley pushes about 110 px.
- Hitstop per section 2: 6 ticks on the first, then 3 ticks each. Shake accumulates per missile.
- In midair, every missile bumps Elias up again (vy becomes min(vy, −160)).
- At impact the missile stops and explodes at contact. It cannot pass through Elias.

### 8. Impact burst (on hit)

- **Effect strips:** Procedural pixel effects, 6 frames over 12 ticks, `assets/characters/elias_final/source/shot_fx.py`. The lead confirmed the appearance on 2026-10-28.
  - Unlit `shot_impact`: irregular white-hot star with uneven spikes. No disk or ring. It fractures into amber-edged fragments, ending as rust-colored embers.
  - Scene-lit `shot_impact_smoke`: charcoal smoke puffs (density field stretched along ejection), scattering toward the incoming missile and jittering as they fade.
  - Flip horizontally only, without rotation. Start on frame 2 so hitstop freezes a complete starburst.
- **Simultaneously trigger:** FeelFx sparks (intensity 1.0, angled upward toward incoming fire), debris (intensity 0.5) and a white-hot point light.
- **Colors:** #fff3d0, #e8a23a, #8a5638, #36373d and Scout smoke gray. No red.
- White flash is entirely the `flash_white` event. Never paint it into a sprite.

### 9. Gap between volleys (new)

- At least 2.5 s from the last missile of one volley to the first of the next. Currently about 1.2 s (reload 0.67 s + stationary warning 0.4 s).
- After reloading, the gun hound waits and aims in place within range, then gives its 0.4 s stationary warning and fires. Keep spacing and retreat rules.
- The first volley is unaffected. On detecting Elias, the dog immediately stands still as usual.
- The reload vulnerability window stays unchanged. A hit while waiting enters hurt as usual.

## Tuning Knobs

| Parameter | Default | Range | Location |
|---|---|---|---|
| `shell_hit_stop_ticks` | 6 | 4–10 | `HoundVariant` Tuning (first hit in volley) |
| `shell_follow_hit_stop_ticks` | 3 | 0–6 | `HoundVariant` Tuning (each subsequent hit in same volley) |
| `shell_trauma` | 0.45 | 0.3–0.6 | `HoundVariant` Tuning |
| `shell_blocked_spark` | 0.35 | 0.2–0.5 | `HoundVariant` Tuning (sparks on block) |
| `gun_volley_gap` | 2.5 s | 2.0–3.0 | `HoundVariant` Tuning |
| `shot_air_knockback` | 260 px/s | 180–340 | `EchoPlayer` export |
| `shot_air_lift` | 160 px/s | 0–240 | `EchoPlayer` export |
| Frame timing, ground knockback, `cancel_from` | See sections 3 and 4 | — | Elias manifest (`retime_final.py`) |

## Affected Systems

| System | Impact | Handling |
|---|---|---|
| `game/player/player.gd` | Add `shot_hit()` returning hit, blocked or passed through. Missile-specific invulnerability, replay within volleys, air-to-ground shot landing | Wait for the "solid enemies" session to finish, then make targeted changes only |
| `game/enemies/variants/hound_variant.gd` | Slug calls `shot_hit()`, dispatches effects by result, tracks volley shot index. Add `gun_volley_gap` to gun hound | As above |
| `game/player/elias_visual.gd` | Map `shot_hit` and `shot_hit_air`, replay on another hit in the same state, support air-to-ground | Change in this pass |
| `game/core/feel/feel_fx.gd` | `shot_burst()`, `StripFx` | Change in this pass |
| Elias export (`assets/characters/elias_final/`) | Add 2 clips and 2 effect strips only to the 120 version. Preserve the 88 version byte for byte | Change in this pass |
| `design/gdd/enemies.md` | Append one sentence to C2 gun hound "Firing" | Lead approved |

## Acceptance Criteria

- [ ] Ground hit plays `shot_hit`, airborne hit plays `shot_hit_air` (headless test)
- [ ] Knockback follows the missile's direction even when fired diagonally from a platform (headless test)
- [ ] Second missile of a volley hits during shot invulnerability, deals damage and restarts S0 (headless test)
- [ ] Missile explodes during knockdown invulnerability without damage (headless test)
- [ ] Missile still passes through inside the slide invulnerability window, with no damage or explosion (headless test)
- [ ] Shot while pinned: damage without knockback or interruption of pinned (headless test)
- [ ] Gap between volleys ≥ 2.5 s (headless test)
- [ ] Hitstop 6 ticks for the first and 3 thereafter, shake 0.45 per hit. Save screenshots to `production/qa/evidence/elias-shot-reaction/`
- [ ] No regressions: other damage still uses hurt or knockdown, rebuilt 88 version byte-identical, all existing test suites pass

## Art generation (codex, using the lead's ChatGPT quota)

- Ground row twice and air row twice, 4 generations in total, all complete. Candidate 2 selected for both rows.
- Source rows: `assets/characters/elias_final/source/final_shot/`.
- Samples: `final_shot/sample/`.

## GDD Update Required?

Required and approved: append the sentence from Design Delta to "Firing" for the C2 gun hound in `design/gdd/enemies.md`.
