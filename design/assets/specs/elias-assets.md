# Asset Specs — Character: Elias

> **Source**: `docs/superpowers/specs/2026-09-21-echoes-of-continuance-design.md` §4, §7.1, §11; `docs/superpowers/specs/2026-09-28-elias-2d-production-design.zh-CN.md` (motion scope); `design/art/art-bible.md` §5 (locked model rules); `design/art/elias-motion-design.md` (v2 motion numbers, 2026-10-03). User chose existing docs as the profile source — there is no `design/narrative/characters/elias.md`.
> **Art Bible**: design/art/art-bible.md
> **Generated**: 2026-10-02 · **Updated**: 2026-10-03 (`/asset-spec character:elias --review full`: ASSET-002–011, 013 and 014 respecced for v2; ASSET-020–024 added)
> **Status**: 24 assets specced / 24 approved / 0 in production / 4 done (001, 017, 018, 019)
> **Review**: art-director and technical-artist, --review full, 2026-10-03. Covers ASSET-002–011, 013, 014 and 020–024. ASSET-012, 015 and 016 keep their 2026-10-02 Solo-mode text (not specialist-reviewed); only the production-method note was added to them.

## Production method (2026-10-03)

- **Puppet first.** Every clip is generated from the approved idle key A (`art/character_2d/elias/clips/idle/src/idle_keyA_fixed.png`, cut into parts under `clips/idle/cut/`) by the cutout puppet in `tools/asset-pipeline/elias_puppet/`, with the single pivot table `art/character_2d/elias/puppet/rig.json`. Locomotion is sampled from continuous gait curves with the planted foot locked. Tool, head, scarf and bracer fist follow on damped springs. Non-looping clips interpolate their keys with Hermite splines and stagger the joints. Method and numbers: `design/art/elias-motion-design.md` §2–§6.
- **What the puppet cannot do** (art-director): it rotates rigid parts in the picture plane only. It cannot turn a part about the vertical axis, foreshorten, open a hand, or change a brow or mouth. Expressions use HEAD-V (below). A key it cannot reach goes to the fallback.
- **Fallback only:** ChatGPT key generation (`art/character_2d/elias/clips/PROMPT-PACK.md`) with the base prompt and Avoid below, for HEAD-V and for keys the puppet cannot reach. A generated key passes the step 2 gate before it is cut into parts or used.
- The production order below still applies: keys are posed and gated before any in-between. Each asset's **Production** line names its path.
- **Pipeline prerequisites** (technical-artist). These are not art work, but no v2 clip ships until they land:
  1. `write_manifest()` in `tools/asset-pipeline/elias_sprites.py` purges every frame whose key starts with `<clip>_`. Rebuilding `idle`, `walk` or `run` would delete `idle_fidget_*`, `walk_start_*`, `walk_stop_*` and `run_stop_*`. Purge by exact source_id list, or by `^<clip>_\d{2}$`.
  2. The manifest writer carries none of the motion-design §7 data, and one `clip.json` makes one clip. Jump and heavy need a `sequences` list, and `preview_gif` must resolve drawings that belong to another clip.
  3. `EliasSprite` has no §7 API (`advance_distance`, `play_synced`, `foot_lock`, `anim_event`, `marker_passed`, `exit` chaining, `hold_last`). Owners: gameplay-programmer and godot-gdscript-specialist.
  4. 1:1 acceptance stays blocked while the base viewport is 1100×680, because every px threshold is then seen about 1.59× larger.
  5. Set `physics/common/physics_ticks_per_second` to 60 explicitly (the 60 Hz default is unverified for 4.7.2). Drive `EliasSprite` from `_physics_process` (`autoplay = false`) and keep the node on whole pixels.

## Shared standards (every Elias sprite)

| Field | Value |
|---|---|
| Master canvas | 640×576 px; Elias ≈ 440 px tall (H ≈ 60 px); foot pivot (320, 552) on the ground line **and** the body centre line (art bible §8) |
| 1080p export | 320×288 canvas, pivot (160, 276); Elias ≈ 216–220 px (H ≈ 30); trimmed, ≥ 2 px padding, offset stored in the manifest |
| Margin | Every pose keeps ≥ 8 px inside the canvas. If a pose does not fit, change the pose — never shrink the figure. |
| Format | PNG RGBA 8-bit sRGB, straight alpha; body interior alpha 255; alpha < 8 → 0 |
| Naming | `char_elias_[clip]_[nn].png`, 01-based in playback order; each unique drawing exported once (`source_id` = `[clip]_[nn]`). Variant suffixes are `_a`/`_b`, never `_l`/`_r` or support-leg tokens; the support leg goes in the manifest `enter` (art bible §8) |
| Timing | In physics ticks at 60 Hz (16.7 ms); set the tick explicitly in `project.godot` (art bible §8, NOT SOURCEABLE item 15). Every drawing is a whole number of ticks, at least 2. Even holds are a preference only. |
| Ungrounded drawings | Run flight (09–10, 19–20) and jump air drawings (02–07) render with no sole on the ground. The lift is baked into the pixels and the pivot stays on the clip-level ground line. The registration gate reads that line, not the lowest sole row, on these drawings. There is no `root_y` field. |
| Manifest | Per clip: motion-design §7 fields, plus `authored_distance`, `hold_last`, `resume_at`, `enter` and `sequences` (technical-artist). Marker and event ticks are at the authored rate, from clip start. `stride_px`, `authored_speed` and `authored_distance` are derived by the pipeline from the foot lock and `root_x`, never typed. All x data is stored right-facing and multiplied by facing at runtime. |
| Import | As art bible §8 (`compress/mode=0`, no mipmaps, `fix_alpha_border`, linear filter). Run `godot --headless --import` after export and commit the `.import` files. |
| Texture Res | T1 — 1.0 texel per screen pixel at the display tier (art bible §8) |
| Facing | Right-facing masters only; left-facing = mirror, screen-relative (art bible §5) |

**Production order for every clip**
1. **Keys first.** Pose each key on the puppet (see Production method). Fallback only: generate the key with three reference images: ① the locked model sheet (ASSET-001, the clean `art/character_2d/elias/model_sheet/char_elias_modelsheet_01.png`), ② a pose reference (`art/animation/2d_pose_reference_v1/` or a quick team sketch on the master canvas), ③ the previous approved key of the same clip.
2. **Gate each key** before anything else: silhouette overlay on the model sheet; H landmarks within ±0.15 H; Arc Cutter two-number check (≈ 2.7 H **and** ≈ 0.37 of standing height, ±10%); Tier A checklist; at most three cyan lights, never a fourth, and a missing light must be hidden by his own body (art bible §5).
3. **In-betweens only after the keys pass.** Puppet clips interpolate them (gait curves, springs, Hermite keys). For a fallback key, make in-betweens by editing neighbouring keys in Krita (move or rotate limbs, adjust the scarf), and regenerate only when an edit cannot reach the pose. This is what prevents idle and walk jitter.
4. **Export** per art bible §8: strip background, baked glow halos and shadows; register on the pivot; frame durations in whole ticks.

**Base prompt** (fallback generation only) — prepend to every generated Elias key:

> 2D game character sprite of Elias Venn, the same character as reference image 1. Lean middle-aged man, about 7.3 heads tall. Short messy dark-brown hair with a grey streak at the temple, stubble, tired focused eyes. Charcoal industrial work suit. Short beige scarf wrapped at the neck with one tail. Worn off-white shoulder pad on the near shoulder; off-white knee pads on both knees. Brown belt with one back-hip pouch and one diagonal harness strap. Dark worn work boots. Right hand holds the Arc Cutter: short handle, round metal hub in front of the grip, slotted C-shaped cutting head opening back toward the hand, one cyan light strip on the lower jaw; total tool length about 2.7 head-heights, identical in size to reference image 1. Right forearm bare with the sleeve rolled to the elbow. Left forearm wears a mechanical bracer with one cyan light strip. Small cyan chest module on the front of the chest. Three small cyan lights only: the bracer strip, the chest module and the Arc Cutter strip, never a fourth; if his own body covers one of them in this pose, leave it hidden. Strict side view facing right, full body, feet on a flat ground line. Clean dark outline, cel shading with one shadow step and a small highlight, neutral top-front light, semi-realistic proportions, same rendering as reference image 1. Plain flat light-grey background (#D9D9D9), no floor, no cast shadow, no glow, no text.

**Avoid** — append to every generated Elias key:

> Avoid: extra limbs or fingers; a second character; the tool in the left hand; a fourth cyan light, or a light added or moved into view so that all three show; glow halos; motion blur or speed lines; background scenery; 3/4 view or camera tilt; cropped head or feet; text or labels; waist rag, thigh pouch or extra straps; squash and stretch; any change of head size.

**HEAD-V — expression head swap** (ASSET-009 strain, ASSET-013 pain, ASSET-014 eyes closed). First try a Krita edit of the neutral head cutout: interior brow, eye or mouth lines only, at most 3 px at 1080p. Tier A's "face profile" is read as the outer contour (hair mass, brow ridge, nose, jaw), so the contour never changes; pain is a closed-teeth grimace, never an open mouth. Only if the edit fails, generate:

> Head and neck only, strict right profile, same character and rendering as reference image 1, identical hair mass, brow-ridge, nose and jaw outline, scarf wrap unchanged. Expression: [focused: brow lowered, eyes narrowed | strain: brow knitted, jaw clenched, teeth closed | pain: eye squeezed shut, brow up and in, teeth closed in a grimace | eyes closed, slack]. Plain flat #D9D9D9 background, no glow, no text, same scale as reference.

---

## ASSET-001 — Elias model sheet (locked reference)

| Field | Value |
|-------|-------|
| Category | Sprite / 2D Art (reference) |
| Dimensions | 1920×1080 sheet; two figures at master scale (≈ 440 px) plus an Arc Cutter callout at the same scale |
| Format | PNG |
| Naming | `char_elias_modelsheet_01.png` |
| Texture Res | Master (T1 source) |

**Visual Description:** Two right-facing poses in `frames_v3` rendering at `keyframes_v2/00_body_model.png` proportions. **Neutral:** standing, weight even, Arc Cutter carried low with the head forward and the hub at ≈ 4.2 H. **Ready:** knees bent, weight on the back leg, tool arm forward, bracer forearm raised as a guard. H grid lines (0–7.5) and labels are added by hand in Krita afterwards, never through the prompt.

**Fixes against current art:** Arc Cutter lengthened to ≈ 0.35–0.37 of standing height (`frames_v3/model.png` shows ≈ 0.28); near knee pad at ≈ 5.0 H with no extra plate below it; waist rag, thigh pouch and extra straps removed. (Values corrected 2026-10-02 after measuring the first candidate — see art bible §5.)

**Locked 2026-10-02:** `art/character_2d/elias/model_sheet/char_elias_modelsheet_01.png` (H-grid review copy: `char_elias_modelsheet_01_grid.png`). Generated by ChatGPT (candidate 1), then fixed by `fix_candidate_01.py`: white shin plate removed; neutral left forearm bent 10° so the hand clears the cutter by 16.5 px. Boot straps kept at three. Evidence: `production/qa/evidence/asset-001-modelsheet-candidate-2026-10-02.md`.

**Use the clean sheet (`char_elias_modelsheet_01.png`) as reference image ① for every generation — never the grid version, whose lines and text leak into AI output.** Measured gate values (H = 124 px, height 910 px = 7.3 H, Arc Cutter 317–327 px = 0.35 of height) are in art bible §5.

**Art Bible Anchors:**
- §5 Locked model rules and detail tiers (this sheet is §5's "next deliverable").
- §1 Principle 1: the silhouette is the contract.
- §5 Three cyan lights, no more (amended 2026-10-03): at most three, never a fourth; a missing light must be hidden by his own body.

**Generation Prompt:** Base prompt + "Model sheet with two poses side by side, same scale. Left: neutral standing, arms hanging, Arc Cutter low in the right hand, head of the tool forward. Right: ready stance, knees bent, weight on the back leg, Arc Cutter forward at waist height, left bracer forearm raised in front of the chest. Proportions exactly as reference image 2 (`keyframes_v2/00_body_model.png`), rendering exactly as reference image 1 (`frames_v3/model.png`)." + Avoid.

**Acceptance:** every H landmark in art bible §5 within ±0.15 H; Arc Cutter two-number check; Tier A complete; at most three cyan lights, never a fourth, and a missing light must be hidden by his own body. Generate this first — every other asset depends on it.

**Status:** Done — locked 2026-10-02 (awaiting user visual approval)

---

## ASSET-002 — Exploration idle (loop)

| Field | Value |
|-------|-------|
| Category | Sprite / 2D Art (animation) |
| Dimensions | Shared canvas; 24 drawings × 18 ticks = 432 ticks = 7.2 s loop (table) |
| Format | PNG |
| Naming | `char_elias_idle_01..24.png`; source_id `idle_01..24` (new pixels replace v1's `idle_01..03`; re-export) |
| Texture Res | T1 |
| Memory | ≈ 2.4 MiB (24 × 0.1 MiB) |

| Drawing | Ticks | Span | Note |
|---|---|---|---|
| idle_01 | 18 | 0–18 | the only phase where breath, sway and scarf align; fidget entry (tick 0) |
| idle_02 – idle_24 | 18 each | 18–432 | sampled from the four layers below; idle_04 (54–72) holds the fidget resume tick 60 |

**Visual Description:** Idle key A unchanged: weight settled, head slightly forward, Arc Cutter low like a tool. Both boots are pixel-identical in all 24 drawings. Four rigid layers with unequal periods keep any two peaks apart:
- **Breath, 2 per loop** (inhale 86, exhale 97, pause 33 ticks). The shoulders lead, rising at most 1.8 px (the 0.06 H near-still cap). The head follows one drawing later at +1.3 px; arms and tool follow 6 ticks later at +1.1 px. The chest opens 0.5–0.8°.
- **Sway, 1 per loop:** ±0.4° about the ankles, pelvis ±1 px, sine-phased so it is zero at tick 0.
- **Scarf, 3 per loop:** ±2°, trailing the breath by 10 ticks.
- **Tool head:** dips 1° nose-down 8 ticks after each inhale peak.

Nothing is warped. The feel is slow and uneven, with no moment where all layers rest at once. The idle_24 → idle_01 seam must not exceed the loop's largest internal step.

**Manifest data:** loop; drive time; no stride. Markers `fidget_in` 0, `breath_rest` 0 and 216, `inhale_peak` 86 and 302. Events none. Exit none. cancel_from 0. The same drawings play in the Present and the Memory Layer; no dust.

**Engine:** per-drawing steps are about 0.6 px (technical-artist estimate), so the node must sit on whole pixels or the baked sub-pixel motion is lost.

**Floor check (art bible §1 Principle 2):** the idle is exempt from the 12/s floor only while its largest per-drawing step is 0.5 px or less at the display tier. The ≈ 0.6 px estimate does not meet that yet. Measure at export (open item, Decisions 2026-10-03).

**Art Bible Anchors:**
- §1 Principle 2 (amended): natural first; idle-loop exemption from the 12/s floor.
- §5 Pose and expression style: near-still at most 0.06 H, layered and continuous; breathing moves parts rigidly; exploration idle carries the tool low.
- §2 Present exploration: low energy, patient.
- §1 Principle 1 and §5 Tier A: feet, hair mass, scarf.
- §8 Texture memory budget.

**Production:** Puppet only: 24 drawings posed from key A. No fallback.

**Key A (done 2026-10-03; the puppet source for every clip):** generated by ChatGPT with Base prompt + "Relaxed standing idle, weight settled on the back (left) leg, front knee soft, head slightly forward, Arc Cutter hanging low in the right hand with its head pointing forward and down, left bracer arm hanging slightly forward of the hip." + Avoid. Fixed by `art/character_2d/elias/clips/idle/fix_keyA.py` (far hand lifted off the cutter head, 7° at the elbow; front boot planted 12 px down). Accepted deviation: head ≈ 3% small (7.6 H tuft-to-sole, ≈ 1 px at 1080p).

**v1 (done 2026-10-03, replaced):** 3 drawings played A(36) → B(30) → A(18) → C(36) = 120 ticks. B and C edited from A by `clips/idle/inbetweens.py`, exported by `tools/asset-pipeline/elias_sprites.py` to `assets/characters/elias/` and played by `src/characters/elias/elias_sprite.gd`. The lead rejected it: no living rhythm, and 1.5 px pops between holds (motion design §1). Evidence: `production/qa/evidence/asset-002-idle-2026-10-03.md`.

**Status:** Needed — v2 (24-drawing layered idle) replaces the 2026-10-03 v1

---

## ASSET-003 — Walk (loop)

| Field | Value |
|-------|-------|
| Category | Sprite / 2D Art (animation) |
| Dimensions | Shared canvas; 24 drawings × 3 ticks = 72 ticks = 1.2 s per cycle (100 steps/min, 20 drawings/s); ≈ 130 px/s (table) |
| Format | PNG |
| Naming | `char_elias_walk_01..24.png`; source_id `walk_01..24` (replaces v1's `walk_01..08`) |
| Texture Res | T1 |
| Memory | ≈ 2.4 MiB |

Drawings sample the motion-design §4 curves at phase = (n − 1)/24. Keys are never hand-typed. Right leg = near leg.

| Drawing | Ticks | Span | Pose |
|---|---|---|---|
| 01 | 3 | 0–3 | near heel contact: thigh +22°, knee 3°, toe up 14° |
| 04 | 3 | 9–12 | pelvis lowest after near contact |
| 08 | 3 | 21–24 | near passing: pelvis highest, far foot lifted at most 0.3 H |
| 13 | 3 | 36–39 | far heel contact |
| 16 | 3 | 45–48 | pelvis lowest after far contact |
| 20 | 3 | 57–60 | far passing |
| 22–24 | 3 each | 63–72 | near swing-out |
| all others | 3 each | — | curve samples between these keys |

**Visual Description:** A deliberate investigator's walk. The planted foot is locked, and the pelvis comes out of the lock with a 5–7 px bob. Lead > follow: legs > bracer shoulder (4 ticks behind the near thigh) > bracer elbow (3 ticks more) > tool wrist (counters half the shoulder angle, 2 drawings late, 1–2° overshoot) > head (level ±1°, rides the bob at 0.8×, one drawing late) > scarf (trails 10–12°, ±4° per step, 2 drawings behind the bob; lower segment ±6° one drawing later). The tool arm swings ±10° and the bracer arm about −20° to +15°. The tool-side down is 1 px deeper, but timing never differs between sides. Check that the C-head slot is not buried under the leading knee in 20–24 (silhouette review item, Decisions 2026-10-03).

**Manifest data:** loop; drive distance. `stride_px` 156 and `authored_speed` 130 px/s (2.167 px/tick, 6.5 px per drawing), both derived by the pipeline from the foot lock. `rate_range` [0.7, 1.5] (proposal; the low end covers prologue weakness). Markers `contact_r` 0, `pass_r` 18, `contact_l` 36, `pass_l` 54 (the art-director's visible passing pose is walk_08, tick 21; settle the pass markers from the curves at first export). Events footstep 0 and 36. Per step: `root_x`; `stance` near ticks 0–44, far 36–80 (wrapping; double support 0–8 and 36–44); `foot` heel 0–7%, flat to 40%, ball to 62%. Exit none. cancel_from 0.

**Engine:** distance-driven, so it cannot moonwalk. Foot lock re-anchors the planted foot on entry. Round the root to integer px; the slide error is then at most 0.5 px against the 3 px limit. The controller reads `authored_speed` and never types the walk speed.

**Art Bible Anchors:**
- §1 Principle 2 (amended): natural first; locomotion cycles at 12 or more drawings/s (20/s here).
- §5 Motion rules (all five): gait curves, foot lock and bob, overlap, asymmetry in amplitude only, rigid parts.
- §1 Principle 1: Arc Cutter silhouette.
- §5 Three cyan lights, no more: the bracer may pass behind the body.
- §8 Frame timing (whole ticks, at least 2) and texture memory.

**Production:** Puppet (gait curves and foot lock). Fallback: none; the art-director rates this puppet only. A key that fails review is re-posed on the puppet.

**Status:** Needed — v2 (v1 rejected 2026-10-03)

---

## ASSET-004 — Run (loop)

| Field | Value |
|-------|-------|
| Category | Sprite / 2D Art (animation) |
| Dimensions | Shared canvas; 20 drawings × 2 ticks = 40 ticks ≈ 0.67 s per cycle (30 drawings/s); ≈ 386 px/s (table) |
| Format | PNG |
| Naming | `char_elias_run_01..20.png`; source_id `run_01..20` |
| Texture Res | T1 |
| Memory | ≈ 2.0 MiB (run drawings are wider, ≈ 0.13 MiB each) |

10 drawings per step. Stance is 38% of the cycle per foot, quantised to 8 of 20 drawings (40%).

| Drawing | Ticks | Span | Pose |
|---|---|---|---|
| 01 | 2 | 0–2 | near contact: foot under the knee, 0.3 H ahead of the hips |
| 03 | 2 | 4–6 | pelvis lowest, knee loaded to ≈ 45° |
| 05 | 2 | 8–10 | passing: the swing foot folds under the hips |
| 07–08 | 2 each | 12–16 | push-off: rear thigh ≈ −25°, toe-off |
| 09–10 | 2 each | 16–20 | flight (ungrounded): pelvis 0.25 H (7.5 px) above the stance line, both soles off; rear shin kicks up, lead knee drives forward-up |
| 11–20 | 2 each | 20–40 | the same with the far leg: far contact 11, flight 19–20 |

**Visual Description:** Lean 10–12°, with the head countered −6° so it looks ahead at about 5° nose-down. The bracer arm swings ±35° at the shoulder, elbow 85 ± 10°, lagging the opposite thigh by 6% of the cycle. The tool arm pumps about 40% of that range (proposal) and holds the tool low and back, pointing forward-down, clear of the legs. The scarf streams back at most 1.2 H, with ±6° flutter. Bob 8–12 px. Lead > follow: legs > pelvis > chest > arms > wrist > scarf. Effort shows; no sprint-hero poses. Check the C-head against the leading knee (silhouette review item).

**Manifest data:** loop; drive distance. `stride_px` ≈ 257 and `authored_speed` 386 px/s (6.43 px/tick, 12.9 px per drawing), derived from the foot lock. `rate_range` [0.8, 1.0]: above 1.0 the 2-tick holds would drop to 1 tick, so the authored speed is the maximum run speed. Markers `contact_r` 0, `pass_r` 8, `contact_l` 20, `pass_l` 28. Events footstep + dust (`vfx_dust_step_01..03`, Present only) at 0 and 20. Per step `stance` near / none / far / none; foot lock off in flight. Exit none. cancel_from 0.

**Engine:** flight drawings render with puppet `ground=False` and a raised root; registration uses the clip-level ground line, so a `sole_row` reading above 552 on 09–10 and 19–20 is expected, not an error. The lift is about 0.25 H over a physics body that stays on the floor; anchor the contact shadow to the pivot.

**Art Bible Anchors:**
- §5 Elias's state: effort shows, no hero poses; §5 Scarf limit (1.2 H).
- §5 Motion rules (overlap, foot lock in stance).
- §1 Principle 1: Arc Cutter silhouette clear of the legs.
- §1 Principle 2 (amended): locomotion cycle at 30 drawings/s.
- §8 Pivot on the ground line; frame timing at least 2 ticks.

**Production:** Puppet (`ground=False` on flight). Fallback: none; the art-director rates this puppet only.

**Status:** Needed

---

## ASSET-005 — Jump set

| Field | Value |
|-------|-------|
| Category | Sprite / 2D Art (animation) |
| Dimensions | Shared canvas; 10 drawings played as six manifest sequences (tables). Hold times are proposals: there is no movement GDD. |
| Format | PNG |
| Naming | `char_elias_jump_01..10.png`; source_id `jump_01..10` (land and recover renumbered from 07/08 to 08–10) |
| Texture Res | T1 |
| Memory | ≈ 1.0 MiB |

| Drawing | Ticks | Pose |
|---|---|---|
| 01 takeoff | 2 | shown on the jump frame itself, no ground anticipation; legs fully extended, bracer arm swung to ≈ +60°, tool arm back |
| 02, 03 rise (loop) | 6 / 6 | knees tuck from 02, one drawing after takeoff (bend ≈ 40° then 60°); scarf and bracer arm drag behind the velocity |
| 04 tuck peak | 4 | thigh ≈ +55°, shin folded |
| 05 apex hang (new) | 8 (proposal) | pelvis highest, knees beginning to unfold (≈ 45°), arms at their widest (bracer +50°, tool −25°), scarf passing through horizontal; scarf and bracer arm lag one drawing behind the velocity change |
| 06, 07 fall (loop) | 6 / 6 | legs reaching (thigh +15°, knee 20°), arms out, scarf lifting; also covers dropping through platforms (spec §11 "downward traversal") |
| 08 land contact | 4 soft / 2 hard | knees ≈ 35°, pelvis 0.15 H lower |
| 09 landing compression (new, hard only) | 4 | knees 70–80°, pelvis 0.35 H lower, trunk forward 20°, tool arm out, scarf overshoots downward; knee flexion only, never a vertical scale |
| 10 recover | 6 | rising back to the idle_01 pose |

| Sequence | Drawings | Ticks |
|---|---|---|
| `jump_takeoff` | 01 | 2 |
| `jump_rise` | 02, 03 (loop) | 6 + 6 per cycle |
| `jump_apex` | 04, 05 (`hold_last`) | 4 + 8, then 05 held |
| `jump_fall` | 06, 07 (loop) | 6 + 6 per cycle |
| `jump_land_soft` | 08, 10 | 4 + 6 = 10 |
| `jump_land_hard` | 08, 09, 10 | 2 + 4 + 6 = 12 |

**Visual Description:** Bent-knee landings; no flips, spins or hero landing; no squash and stretch. The overlap (scarf and bracer arm dragging behind the velocity) carries the arc. Treated as locomotion (natural first). Dust from ASSET-019 on landing.

**Manifest data:** drive time; gameplay picks the sequence by vertical velocity (physics-driven). Events `jump_start` at `jump_takeoff` tick 0; `land` at tick 0 of each land sequence (hard: `vfx_dust_land`, soft: `vfx_dust_step`; Present only). Land sequences exit to idle. cancel_from: the start of jump_10, soft 4, hard 6 (placeholder; the landing-lock numbers belong to game-designer).

**Engine:** needs `sequences` support (Production method, prerequisite 2). Air drawings 02–07 are ungrounded (Shared standards).

**Art Bible Anchors:**
- §5 Elias's state: bent-knee landings; no flips, spins or hero landings. §5 Pose style: no squash and stretch.
- §5 Motion rules: overlap (scarf and bracer arm trail).
- §1 Principle 2 (amended; the floor's reading for the rise and fall loops is an open item, Decisions 2026-10-03).
- §8 Texture memory budget.

**Production:** Puppet. Fallback (only for a key the puppet cannot reach): Base prompt + "Jumping, [pose from the table]." + Avoid.

**Status:** Needed

---

## ASSET-006 — Dodge (short low evasive step)

| Field | Value |
|-------|-------|
| Category | Sprite / 2D Art (animation) |
| Dimensions | Shared canvas; 6 drawings = 24 ticks = 400 ms (table; the spec's boundaries are kept: push at 2, glide at 5, brake at 13, recover at 18) |
| Format | PNG |
| Naming | `char_elias_dodge_01..06.png`; source_id `dodge_01..06` |
| Texture Res | T1 |
| Memory | ≈ 0.6 MiB |

| Drawing | Ticks | Span | Pose |
|---|---|---|---|
| 01 dip | 2 | 0–2 | pelvis −0.2 H, weight onto the front foot |
| 02 push | 3 | 2–5 | the back leg drives; trunk leans 30°, head counter-rotated −15° against it (world pitch ≈ +15°, gaze stays ahead); bracer forearm guards the face, tool arm tucked back |
| 03 glide A | 4 | 5–9 | pelvis lowest, 0.4 H (12 px) down: a low crouch with the back shin trailing (at this drop the back knee stays well above the ground) |
| 04 glide B | 4 | 9–13 | the arc rises ≈ 0.1 H; scarf trailing near-horizontal |
| 05 brake | 5 | 13–18 | the front foot plants and the knee absorbs; lean eases to ≈ 12° |
| 06 recover | 6 | 18–24 | rising back; ends on the exploration idle_01 pose (no encounter idle) |

**Visual Description:** Lead > follow: pelvis > trunk > head counter > bracer arm (one drawing late) > tool > scarf. Clearer first: no eased in-betweens beyond the second glide drawing. Keep the tucked tool clear of the back leg. The i-frame window is game-design data, not art.

**Manifest data:** drive time; `root_x` per step and `authored_distance`. Gameplay dodge distance must match `authored_distance`, or the brake plant slides. Markers `push_off` 2, `brake` 13. Events dust 2 and 13, footstep 13. Exit idle. cancel_from 18 (placeholder).

**Engine:** the 0.4 H pelvis arc and the head counter-lean are baked into the drawings; no `root_y`.

**Art Bible Anchors:**
- §1 Principle 2: dodge is clearer first.
- §5 Elias's state: effort shows, no spins; §5 Pose style: no squash and stretch.
- §5 Motion rules: the head counters the trunk.
- §1 Principle 1: the tucked tool stays readable.
- zh-CN production spec: dodge shows push-off and cushioning.

**Production:** Puppet. Fallback (only for a key the puppet cannot reach): Base prompt + "Low evasive step, [pose from the table]." Pose reference: `05_dodge_low_step.png`. + Avoid.

**Status:** Needed

---

## ASSET-007 — Basic slash (horizontal, hit 1)

| Field | Value |
|-------|-------|
| Category | Sprite / 2D Art (animation) |
| Dimensions | Shared canvas; 7 drawings = 24 ticks = 400 ms (table; drive 6, hit 8 and follow 12 unchanged from the spec) |
| Format | PNG |
| Naming | `char_elias_slash_01..07.png`; source_id `slash_01..07` |
| Texture Res | T1 |
| Memory | ≈ 0.7 MiB |

| Drawing | Ticks | Span | Pose |
|---|---|---|---|
| 01 wind-up ease (new) | 2 | 0–2 | leaving idle_01: the pelvis starts turning back |
| 02 wind-up | 4 | 2–6 | pelvis turned back (tilt −6°), chest lags and leans −10°; tool drawn back at hip height (shoulder ≈ −50°, elbow 35°); bracer arm forward (+35°) as counterbalance; weight on the back leg; head level, eyes on the target |
| 03 drive (smear frame) | 2 | 6–8 | the front foot has stepped 0.5 H; pelvis already forward and chest still behind, so the rotation reads through the stagger; the tool lags the hand |
| 04 contact (held) | 4 | 8–12 | arm extended, elbow bent 10–15° (never locked); tool horizontal at waist-to-chest height, hub leading; a clean hold, no overshoot |
| 05 follow-through | 5 | 12–17 | the tool carries 25° past forward and overshoots 4–6°; chest 4° past; scarf whips forward; weight on the front leg |
| 06 recover ease (new) | 3 | 17–20 | the chest recovers first |
| 07 recover | 4 | 20–24 | then the arm, then the tool; ends on the exploration idle_01 pose (no encounter idle) |

**Visual Description:** Lead > follow in three tiers (hips plus chest, shoulder plus elbow, tool), one drawing apart. The wind-up stays at most 2 drawings and the hit tick does not move. Hip and chest rotation must be clearly visible; the swing is never driven by a sudden wrist snap. The swing stays in the picture plane and the smear (ASSET-016) carries the arc.

**Manifest data:** drive time. Markers `drive` 6, `contact` 8, `follow` 12. Events `swing` 6 (spawns the ASSET-016 smear 01–03 over drive, contact and follow-through), `hit` 8. Exit idle. cancel_from 12: the cancel window into hit 2 sits on drawings 05–07 (gameplay data).

**Art Bible Anchors:**
- §1 Principle 2: the five attack keys; clearer first.
- §5 Pose style: Dead Cells 1–2 frame anticipation, held contact, short recovery; no limb or tool stretching, the smear carries the arc.
- §3 Principle 1 (organic asymmetry) and §1 Principle 1: the contact silhouette.

**Production:** Puppet. Fallback (only for a key the puppet cannot reach): Base prompt + "Horizontal slash, [pose from the table]." Pose reference: `02_combo_review.png` (horizontal-swing panel). + Avoid.

**Status:** Needed

---

## ASSET-008 — Combo hits 2–3 (uppercut, overhead slam) · drop first if scope tightens

| Field | Value |
|-------|-------|
| Category | Sprite / 2D Art (animation) |
| Dimensions | Shared canvas. Hit 2 (uppercut): 7 drawings = 20 ticks. Hit 3 (slam): 7 drawings = 32 ticks (tables; drive, hit and follow ticks unchanged from the spec) |
| Format | PNG |
| Naming | `char_elias_uppercut_01..07.png`, `char_elias_slam_01..07.png`; source_id `uppercut_01..07`, `slam_01..07` |
| Texture Res | T1 |
| Memory | ≈ 1.4 MiB (14 drawings) |

**Uppercut**

| Drawing | Ticks | Span | Pose |
|---|---|---|---|
| 01 load ease (new) | 2 | 0–2 | leaving idle_01: the dip begins |
| 02 load | 2 | 2–4 | dipped low, tool low beside the front knee, pelvis tilted back |
| 03 drive | 2 | 4–6 | legs extend first, then the chest rises, then the arm |
| 04 contact (held) | 4 | 6–10 | the tool has swept up in front and reaches head height |
| 05 follow-through | 5 | 10–15 | overshoots 15–20° upward; chest leans back ≈ 6°; scarf whips up |
| 06 recover ease (new) | 2 | 15–17 | the chest recovers first |
| 07 recover | 3 | 17–20 | ends on the exploration idle_01 pose |

**Slam**

| Drawing | Ticks | Span | Pose |
|---|---|---|---|
| 01 raise ease (new) | 3 | 0–3 | leaving idle_01: the tool starts up toward the near shoulder |
| 02 raise | 5 | 3–8 | the tool over the near shoulder and behind the head, not straight up (keeps it inside the canvas); shoulder angle capped at ≈ 150°; at least 0.15 H gap between forearm and hair mass, or the silhouette fuses; chest leans back 8°; bracer arm forward |
| 03 drive | 2 | 8–10 | steps in 0.5 H, hips forward, chest folds, tool whips down |
| 04 impact (held) | 6 | 10–16 | tool head at ground level in front; knees bent ≈ 60°, trunk bent ≈ 35°, head level |
| 05 settle | 6 | 16–22 | chest overshoots 5°, the tool drags |
| 06 recover ease (new) | 4 | 22–26 | the chest recovers first |
| 07 recover | 6 | 26–32 | ends on the exploration idle_01 pose |

**Visual Description:** Same three-tier stagger as the slash (hips plus chest, shoulder plus elbow, tool). No stretch; bent knees; every pose keeps the 8 px canvas margin.

**Source note:** from the 8-week demo plan (W3). The master spec names only one short-range basic attack (§11). These are the first motions to cut if scope tightens.

**Manifest data:** both drive time, exit idle. Uppercut: markers `drive` 4, `contact` 6, `follow` 10; events `swing` 4, `hit` 6; cancel_from 10. Slam: markers `drive` 8, `impact` 10, `settle` 16; events `swing` 8, `hit` 10, ground dust 10 (Present only); cancel_from 22 (placeholder).

**Art Bible Anchors:**
- §1 Principle 2: attack keys, clearer first.
- §5 Pose style: no stretch, bent knees; canvas margin rule.
- §1 Principle 1: the slam raise keeps the forearm clear of the hair mass (silhouette review item).

**Production:** Puppet. Fallback: if the slam-raise gap cannot be held on the puppet, regenerate that key alone: Base prompt + "Overhead slam, [pose from the table]." Pose reference: `02_combo_review.png`. + Avoid.

**Status:** Needed

---

## ASSET-009 — Charged heavy slash (guard break) · drop first if scope tightens

| Field | Value |
|-------|-------|
| Category | Sprite / 2D Art (animation) |
| Dimensions | Shared canvas; 8 drawings in three manifest sequences (tables) |
| Format | PNG |
| Naming | `char_elias_heavy_01..08.png`; source_id `heavy_01..08` |
| Texture Res | T1 |
| Memory | ≈ 0.8 MiB |

| Drawing | Ticks | Pose |
|---|---|---|
| 01 load ease (new) | 2 | leaving idle_01 toward the load |
| 02 load | 4 | tool far back and low (shoulder ≈ −60°, elbow 30°, the tool head down near the rear knee); bracer hand braced forward (+50°); weight on the back leg, knees ≈ 40° and 55°, chest leaning back 8° |
| 03, 04 charge hold (loop) | 6 / 6, held by gameplay | 03 and 04 differ by 1 px at the tool and 1° at the chest: a tremor, not a vibration blur |
| 05 release | 2 | hips > chest > shoulder > elbow > tool |
| 06 contact (held) | 6 | the slash contact principle, stance 20% lower |
| 07 recover ease (new) | 5 | the chest recovers first |
| 08 recover | 7 | ends on the exploration idle_01 pose |

| Sequence | Drawings | Ticks |
|---|---|---|
| `heavy_load` | 01, 02 | 2 + 4 = 6 |
| `heavy_charge` | 03, 04 (loop, open-ended) | 6 + 6 per cycle |
| `heavy_release` | 05–08 | 2 + 6 + 5 + 7 = 20 |

**Visual Description:** Strain shows through the head (HEAD-V strain) from the load through the release. The cyan strip brightening is done by the shader, driven by charge level (art bible §8 emissive standard); no glow is painted into the frames.

**Source note:** from the 8-week demo plan (W3), not the master spec.

**Manifest data:** drive time. Event `hit` at `heavy_release` tick 2. cancel_from `heavy_release` tick 8 (placeholder). Exit idle. Needs `sequences` support (Production method, prerequisite 2).

**Art Bible Anchors:**
- §8 Engine-side emissive is the standard.
- §1 Principle 2: attack keys, clearer first.
- §5 Expressions: strain.
- §5 Motion rules: the release fires the joints in sequence.

**Production:** Puppet plus HEAD-V (strain). Fallback (only for a key the puppet cannot reach): Base prompt + "Charged heavy slash, [pose from the table]." + Avoid.

**Status:** Needed

---

## ASSET-010 — Push (left-arm defensive shove)

| Field | Value |
|-------|-------|
| Category | Sprite / 2D Art (animation) |
| Dimensions | Shared canvas; 6 drawings = 18 ticks = 300 ms (table) |
| Format | PNG |
| Naming | `char_elias_push_01..06.png`; source_id `push_01..06` |
| Texture Res | T1 |
| Memory | ≈ 0.6 MiB |

| Drawing | Ticks | Span | Pose |
|---|---|---|---|
| 01 brace ease (new) | 2 | 0–2 | leaving idle_01 toward the brace |
| 02 brace | 2 | 2–4 | back foot planted, knees ≈ 25°; the bracer forearm vertical and held at least 0.4 H forward of the chest contour (not across the chest), so it reads in silhouette and the strip stays visible; tool arm low and back (≈ −25°) |
| 03 shove | 2 | 4–6 | the front foot steps 0.4 H; order hips > chest > shoulder > elbow > bracer |
| 04 contact (held) | 5 | 6–11 | elbow bent ≈ 15°, forearm at chest height, bracer face forward with its cyan strip visible; trunk leaning in ≈ 12°; head level; tool pitch steady (±4°) |
| 05 recover ease (new) | 3 | 11–14 | the chest leads the retreat |
| 06 recover | 4 | 14–18 | ends on the exploration idle_01 pose (no encounter idle) |

**Visual Description:** The tool arm stays low and back throughout. No cyan VFX: the push is physical, and the ASSET-018 burst is bone-white.

**Manifest data:** drive time. Markers `shove` 4, `contact` 6. Event `hit` 6 (spawns `vfx_push_burst_01..03`). The hit is at tick 6, the same tick as the spec's brace 4 + shove 2; the contact hold is 5 ticks. Exit idle. cancel_from 11.

**Art Bible Anchors:**
- §1 Principle 2: clearer first.
- §1 Principle 1 and §5 Tier A: the bracer and its strip read in silhouette.
- §5 Three cyan lights, no more; §4 semantic colours: no cyan on a physical action.
- Spec §11 "defensive push or stagger".

**Production:** Puppet. Fallback (only for a key the puppet cannot reach): Base prompt + "Defensive shove with the left bracer forearm, [pose from the table]." + Avoid.

**Status:** Needed

---

## ASSET-011 — Pulse (bracer ranged pulse)

| Field | Value |
|-------|-------|
| Category | Sprite / 2D Art (animation) |
| Dimensions | Shared canvas; 6 drawings = 20 ticks (table; fire stays at tick 5) |
| Format | PNG |
| Naming | `char_elias_pulse_01..06.png`; source_id `pulse_01..06` |
| Texture Res | T1 |
| Memory | ≈ 0.6 MiB |

| Drawing | Ticks | Span | Pose |
|---|---|---|---|
| 01 raise ease (new) | 2 | 0–2 | leaving idle_01 toward the raise |
| 02 raise | 3 | 2–5 | the bracer arm lifts to aim along its length (shoulder ≈ +85°, elbow 5–10°); the tool arm drops back (≈ −15°) |
| 03 fire | 3 | 5–8 | arm extended with a 10° bend, relaxed fist; recoil begins with the hand kicking up 4°; the ASSET-017 flare registers on the bracer end |
| 04 recoil | 5 | 8–13 | shoulder pushed back ≈ 4°; head flinches back ≈ 6°; the bracer arm climbs 8° and settles; tool arm swings forward 3°; scarf whips |
| 05 lower ease (new) | 3 | 13–16 | the chest leads |
| 06 lower | 4 | 16–20 | then the arm; ends on the exploration idle_01 pose (no encounter idle) |

**Visual Description:** He fires from the relaxed fist; "palm open" is dropped. The fingerless glove is Tier B, so a closed hand at the bracer end is consistent, and the puppet cannot open a hand. The bracer arm is driven from the shoulder.

**Manifest data:** drive time. Event `fire` 5 (spawns the flare and bolt at the bracer fist). Exit idle. cancel_from 13.

**Art Bible Anchors:**
- §4 Signal Cyan = live Continuance technology.
- §1 Principle 2: clearer first.
- §5 Motion rules: the bracer arm swings from the shoulder.
- §5 Tier B: fingerless gloves.
- Spec §11 limited ranged pulse.

**Production:** Puppet only (fist); HAND-V is not needed. Fallback (only for a key the puppet cannot reach): Base prompt + "Firing a pulse from the left bracer, relaxed fist, [pose from the table]." + Avoid.

**Status:** Needed

---

## ASSET-012 — Terminal interact

| Field | Value |
|-------|-------|
| Category | Sprite / 2D Art (animation) |
| Dimensions | Shared canvas; 6 drawings — 01 reach (6) · 02 touch (6) · 03–04 operate loop (alternating every 12 ticks) · 05 release (6) · 06 step back (6) |
| Format | PNG |
| Naming | `char_elias_interact_01..06.png` |
| Texture Res | T1 |

**Visual Description:** The left (bracer) hand operates; the right hand keeps the tool low. At 02 the fingertips touch the panel at chest height and the head angles toward the screen. In 03–04 the fingers press and the head tilts slightly.

**Art Bible Anchors:**
- §5 Investigation reads through head angle, gaze and a hand raised to a terminal.
- Spec §2.3: the credential operates local hardware only.

**Production (2026-10-03):** Puppet, posed from idle key A (the fingertip touch may need a fallback key, since the puppet cannot open a hand). The prompt below is the fallback.

**Generation Prompt (per key):** Base prompt + "Operating a wall terminal with the left hand, [key]." + Avoid.

**Status:** Needed

---

## ASSET-013 — Hurt (light)

| Field | Value |
|-------|-------|
| Category | Sprite / 2D Art (animation) |
| Dimensions | Shared canvas; 4 drawings = 17 ticks (table; the stun length is gameplay data) |
| Format | PNG |
| Naming | `char_elias_hurt_01..04.png`; source_id `hurt_01..04` |
| Texture Res | T1 |
| Memory | ≈ 0.4 MiB |

| Drawing | Ticks | Span | Pose |
|---|---|---|---|
| 01 flinch | 3 | 0–3 | the head snaps back ≈ 12° first (pain head via HEAD-V: closed-teeth grimace, contour unchanged); shoulders rise 2 px; chest arches −4° |
| 02 recoil | 6 | 3–9 | pelvis pushed back 0.3 H, knees ≈ 25° and 35°; bracer arm up protectively (shoulder ≈ +60°, elbow 70°); the tool swings forward and overshoots 5°; scarf whips forward |
| 03 recover ease (new) | 4 | 9–13 | the chest recovers first |
| 04 settle | 4 | 13–17 | the head last; ends on the exploration idle_01 pose (no encounter idle) |

**Visual Description:** No easing before the flinch: the onset is the reaction, and the flinch shows on the hit tick. Lead > follow: head > chest > hips > arms and tool. The white hit flash is a shader effect, not painted into the frames (art bible §4). No red.

**Manifest data:** drive time. `root_x` totals ≈ −15 px (−0.5 H, gameplay data). Event `hit_flash` 0 (a shader uniform, not painted). cancel_from none (uninterruptible stun). Exit idle.

**Art Bible Anchors:**
- §1 Principle 2: hurt is clearer first.
- §4 Damage to Elias: white-hot flash plus a pip break, no red.
- §5 Expressions: pain.
- §5 Motion rules: head leads, scarf and tool follow.

**Production:** Puppet plus HEAD-V (pain). Fallback (only for a key the puppet cannot reach): Base prompt + "Recoiling from a hit, [pose from the table]." + Avoid.

**Status:** Needed

---

## ASSET-014 — Death

| Field | Value |
|-------|-------|
| Category | Sprite / 2D Art (animation) |
| Dimensions | Shared canvas; 7 drawings = 32 ticks to rest, then the rest drawing is held (table) |
| Format | PNG |
| Naming | `char_elias_death_01..07.png`; source_id `death_01..07` |
| Texture Res | T1 |
| Memory | ≈ 0.7 MiB |

| Drawing | Ticks | Span | Pose |
|---|---|---|---|
| 01 stagger | 6 | 0–6 | weight lost, pelvis back 0.3 H, knees give |
| 02 buckle | 8 | 6–14 | onto the near (right) knee, matching the pose reference's right-knee scheme: thigh ≈ +80°, shin folded ≈ 120°, far foot flat ahead |
| 03 slump | 5 | 14–19 | trunk slumps forward 35°; the tool still in hand, resting on the ground |
| 04 head drop | 5 | 19–24 | trunk 45°; the head drops last, one drawing behind the trunk |
| 05 fall | 4 | 24–28 | the trunk tips to ≈ 75° over the knee onto the bracer forearm as a prop |
| 06 settle ease (new) | 4 | 28–32 | the head overshoots, then comes to rest |
| 07 rest | 2, then held | 32– | a prone, folded heap that fits the canvas (no full-length sprawl): thighs drawn up, head on the bracer forearm, eyes closed (HEAD-V); the chest module and bracer may sit hidden under the body |

**Visual Description:** No onset easing: the stagger is the reaction. Rotations past 45° on 05–07 rotate the baked shadow step; accepted for these drawings only.

**Manifest data:** drive time; `hold_last` true (the runtime already holds the last drawing after `clip_finished`). Events `knee_down` 14, `body_down` 28. Marker `rest` 32. Exit none (checkpoint restart). cancel_from none. The fade is handled outside the sprite. No red and no text.

**Art Bible Anchors:**
- §2 Death: short, no red, no text.
- §5 Pose style: no hero poses; canvas margin rule.
- §1 Principle 2.
- §5 Three cyan lights, no more: lights hidden under his own body are allowed.

**Production:** Puppet plus HEAD-V (eyes closed). Fallback: the original on-side curled heap is not reachable on the puppet, because side-lying needs a front or back view. If the lead wants it: Base prompt + "Collapsed unconscious, lying curled on the ground, knees drawn up, head on the left bracer forearm, eyes closed, Arc Cutter still in the right hand beside him, compact heap, side view." Pose reference: `04_kneel_pickup.png` (kneel). + Avoid.

**Status:** Needed

---

## ASSET-015 — Prologue one-shots

| Field | Value |
|-------|-------|
| Category | Sprite / 2D Art (animation) |
| Dimensions | Shared canvas; 11 drawings, played at slower timing — pod emergence 6 (sit on the pod edge → swing legs out → feet touch down with hands braced → unsteady stand → stumbling first step → weak upright) · stumble 3 · hand-on-wall loop 2 |
| Format | PNG |
| Naming | `char_elias_podwake_01..06.png`, `char_elias_stumble_01..03.png`, `char_elias_wallrest_01..02.png` |
| Texture Res | T1 |

**Gear state** (user decision 2026-10-02): **empty-handed, no bracer.** Spec §7.1 gives Elias his combat vocabulary at step 6 and the Echo Anchor at step 8, so he leaves the pod without the Arc Cutter, and — **assuming the left bracer is the Echo Anchor** — without the bracer. Everything else is unchanged; only the chest-module light is lit. The bracer-equals-Anchor assumption is not stated in any document; confirm it with narrative design.

**Visual Description:** Weak and disoriented — a body, not a hero. Same model, slower timing; knees soft, head heavy, hands used for support. Pod geometry belongs to the environment; these frames draw Elias's body only.

**Art Bible Anchors:**
- §5 Prologue weakness: slower timing plus one-shot poses; no separate locomotion set.
- §2 Present exploration, awakening beat.

**Production (2026-10-03):** Puppet where it can reach the pose, once gear-free parts exist (an empty right hand and a bare left forearm, made by a Krita edit of key A's cut parts). Otherwise use the prompt below as the fallback.

**Generation Prompt (per key):** Base prompt, **edited for this state** — remove the Arc Cutter sentence and the bracer sentence; replace the three-lights sentence ("Three small cyan lights only: …") with "Only the chest module light is lit"; the right hand and left forearm are empty and bare — + "Weak, disoriented, [key]." + Avoid (drop "the tool in the left hand").

**Status:** Needed

---

## ASSET-016 — Arc Cutter swing smears

| Field | Value |
|-------|-------|
| Category | VFX |
| Dimensions | 2–3 frames per attack (slash; uppercut, slam and heavy if kept), on the shared master canvas, registered to Elias's foot pivot so each overlays its attack's drive, contact and follow-through frames |
| Format | PNG |
| Naming | `vfx_arccutter_slash_01..03.png`, `vfx_arccutter_uppercut_01..03.png`, `vfx_arccutter_slam_01..03.png`, `vfx_arccutter_heavy_01..03.png` |
| Texture Res | T1 |

**Visual Description:** A crescent following the C-head's path: near-white core (#F2F6F7), thin Signal Cyan leading edge (#3FE0F5), fading tail. No hard outline — it is light, not a physical object. Blended additively in-engine (blend-mode specifics not sourceable).

**Art Bible Anchors:**
- §5 The weapon arc is carried by a VFX smear, not by stretching.
- §4 Signal Cyan; §2 the white-hot hit frame.

**Production (2026-10-03):** not a puppet clip. Made like ASSET-017–019 (procedurally, `tools/asset-pipeline/elias_vfx.py`) or hand-drawn in Krita; the prompt below is the fallback. Each attack's `swing` event spawns it over that attack's drive, contact and follow-through drawings.

**Generation Prompt:** "Game VFX sprite, a single crescent slash smear following a horizontal arc, near-white core with a thin cyan leading edge, soft fading tail, flat dark background for keying, no character, no text." Hand-drawing in Krita is equally acceptable.

**Status:** Needed

---

## ASSET-017 — Pulse VFX

| Field | Value |
|-------|-------|
| Category | VFX |
| Dimensions | Muzzle flare 2 frames · projectile 2-frame loop (≈ 0.6 H long, own 64×32 canvas at 1080p) · impact 3 frames (ring burst ≈ 1 H) |
| Format | PNG |
| Naming | `vfx_pulse_flare_01..02.png`, `vfx_pulse_bolt_01..02.png`, `vfx_pulse_impact_01..03.png` |
| Texture Res | T1 |

**Visual Description:** Signal Cyan with a near-white core: a small starburst at the palm, a compact bolt with a short tail, a clean ring on impact.

**Art Bible Anchors:**
- §4 Cyan = live Continuance technology you can use.

**Generation Prompt:** "Game VFX sprite sheet, compact cyan energy bolt with a near-white core and a short tail; separate small starburst flare; separate ring impact; flat dark background, no text."

**Done 2026-10-03:** Made procedurally by `tools/asset-pipeline/elias_vfx.py`; evidence `production/qa/evidence/asset-017-019-vfx-2026-10-03.md`.

**Status:** Done — 2026-10-03 (awaiting user visual approval)

---

## ASSET-018 — Push impact burst

| Field | Value |
|-------|-------|
| Category | VFX |
| Dimensions | 3 frames, ≈ 1.2 H tall |
| Format | PNG |
| Naming | `vfx_push_burst_01..03.png` |
| Texture Res | T1 |

**Visual Description:** A bone-white shock crescent just ahead of the bracer, expanding and fading. No cyan — the push is physical.

**Art Bible Anchors:**
- §4 Cyan only for operable technology and Elias's three lights; Bone = human-made.

**Generation Prompt:** "Game VFX sprite, short vertical shockwave crescent in pale bone-white, 3-frame expansion and fade, flat dark background, no text."

**Done 2026-10-03:** Made procedurally by `tools/asset-pipeline/elias_vfx.py`; evidence `production/qa/evidence/asset-017-019-vfx-2026-10-03.md`.

**Status:** Done — 2026-10-03 (awaiting user visual approval)

---

## ASSET-019 — Landing and footstep dust (Present only)

| Field | Value |
|-------|-------|
| Category | VFX |
| Dimensions | Landing 4 frames (≈ 1.5 H wide) · run footstep 3 frames (≈ 0.5 H) |
| Format | PNG |
| Naming | `vfx_dust_land_01..04.png`, `vfx_dust_step_01..03.png` |
| Texture Res | T1 |

**Visual Description:** Low, soft puffs in Dust Sand tones (#A8977B–#CDBD9F). None in the Memory Layer — it has no dust.

**Art Bible Anchors:**
- §2 Memory Layer: no flicker and no dust motes.
- §4 Dust Sand palette.

**Generation Prompt:** "Game VFX sprite, small low dust puff kicked up from the ground, sandy beige, soft edges, 4-frame expansion and fade, flat dark background, no text."

**Done 2026-10-03:** Made procedurally by `tools/asset-pipeline/elias_vfx.py`; evidence `production/qa/evidence/asset-017-019-vfx-2026-10-03.md`.

**Status:** Done — 2026-10-03 (awaiting user visual approval)

---

## ASSET-020 — Idle fidget (heft the Arc Cutter)

| Field | Value |
|-------|-------|
| Category | Sprite / 2D Art (animation) |
| Dimensions | Shared canvas; 8 drawings, 8 + 8 + 7 + 7 + 8 + 8 + 7 + 7 = 60 ticks = 1.0 s (table) |
| Format | PNG |
| Naming | `char_elias_idle_fidget_01..08.png`; source_id `idle_fidget_01..08` |
| Texture Res | T1 |
| Memory | ≈ 0.8 MiB |

| Drawing | Ticks | Span | Pose |
|---|---|---|---|
| 01 | 8 | 0–8 | the idle pose; the head tips ≈ 4° toward the tool |
| 02 | 8 | 8–16 | the shoulder dips 1 px; the wrist tips the tool nose-down 3° |
| 03 | 7 | 16–23 | low point: shoulder −2 px, tool nose −6°, elbow flexes 8° |
| 04 | 7 | 23–30 | the lift: elbow flexes to ≈ 10°, the tool rises ≈ 2 px, scarf swings forward 3° |
| 05 | 8 | 30–38 | the nose comes back through level with a +2° overshoot; shoulder +0.5 px |
| 06 | 8 | 38–46 | nose −1° under; head returning |
| 07 | 7 | 46–53 | settle |
| 08 | 7 | 53–60 | settle; matches idle tick 60 (inside idle_04) |

**Visual Description:** A gesture, not the Ready pose: the tool never rises more than 0.15 H above its carry height. Lead > follow: head glance > shoulder > forearm > tool > scarf (the last two drawings). Feet pixel-fixed; the bracer arm stays still (±2°). Every fidget drawing also carries the idle's breath, sway and scarf channels for idle ticks 0–60, so both joins are pose-continuous. The 2 px shoulder dip is a gesture and is exempt from the idle's 1.8 px cap.

**When (motion design §5):** first after 10 s idle, then every 15–25 s on a seeded random. Never during encounters (excluded by gameplay). Any input cancels it on the same tick.

**Manifest data:** drive time. `enter`: idle tick 0 only (idle_01, the one phase where breath, sway and scarf align), so after the timer expires it can wait up to 7.2 s. Marker `heft` 23 (the lift, drawing 04). `exit`: idle with `resume_at` 60 (inside idle_04, 12 ticks left). cancel_from 0.

**Art Bible Anchors:**
- §5 Pose and expression style: near-still idle; the exploration idle carries the tool low; the Ready pose is for encounters only.
- §5 Motion rules: overlap.
- §3 Principle 2: behaviour models repeat exactly every loop, so Elias's idle must not.
- §1 Principle 2 (amended): the floor's reading for this one-shot gesture (8 drawings/s) is an open item (Decisions 2026-10-03).

**Production:** Puppet. Fallback: none; the art-director rates this puppet only.

**Status:** Needed

---

## ASSET-021 — Walk start

| Field | Value |
|-------|-------|
| Category | Sprite / 2D Art (animation) |
| Dimensions | Shared canvas; 2 drawings × 4 ticks = 8 ticks ≈ 0.13 s (table) |
| Format | PNG |
| Naming | `char_elias_walk_start_01..02.png`; source_id `walk_start_01..02` |
| Texture Res | T1 |
| Memory | ≈ 0.2 MiB |

| Drawing | Ticks | Span | Pose |
|---|---|---|---|
| 01 | 4 | 0–4 | trunk lean 0 → 3°; weight onto the far (front) foot; near heel lifting ≈ 20°; head forward 1 px; the scarf begins to trail (≈ 4°) |
| 02 | 4 | 4–8 | the near leg swings through (thigh +10°, knee 40°, foot beneath the pelvis); lean ≈ 4–5°; chest counter-pitch begins; bracer shoulder starts forward (+10°), tool arm back (−8°); the arms start last |

**Visual Description:** Idle key A has the near foot back, so the near foot steps first and the clip lands on walk_01 (near contact). One variant only: the start is free to choose its leading foot, the stop is not. Lead > follow: trunk > pelvis > swing leg > arms > head > scarf. The walk_start_02 → walk_01 step must be no larger than the walk's largest in-cycle step.

**Manifest data:** drive time. Per step `root_x`, `stance` far (planted). Marker `contact_r` 8 (= walk tick 0). `authored_distance` ≈ 8.7 px: a linear ramp to 130 px/s in 8 ticks (≈ 975 px/s², a proposal until a movement GDD exists). The controller's acceleration must match the authored `root_x`, or the stance foot slides. Exit `walk` at tick 0. cancel_from 0.

**Art Bible Anchors:**
- §5 Motion rules: planted foot locked, overlap, head.
- §1 Principle 2 (amended): a transition under 0.35 s, eased.
- §8 Pivot and frame timing.

**Production:** Puppet. Fallback: none; the art-director rates this puppet only.

**Status:** Needed

---

## ASSET-022 — Walk stop (`walk_stop_a`, `walk_stop_b`)

| Field | Value |
|-------|-------|
| Category | Sprite / 2D Art (animation) |
| Dimensions | Shared canvas; `walk_stop_a` 2 drawings × 6 ticks = 12 ticks (0.2 s); `walk_stop_b` 3 drawings × 6 ticks = 18 ticks (0.3 s) (tables) |
| Format | PNG |
| Naming | `char_elias_walk_stop_a_01..02.png`, `char_elias_walk_stop_b_01..03.png`; source_id `walk_stop_a_01..02`, `walk_stop_b_01..03`. Variant suffixes are `_a`/`_b`; the support leg is recorded in the manifest `enter`, never in the name. |
| Texture Res | T1 |
| Memory | ≈ 0.5 MiB (5 drawings) |

Both variants end in idle_01's foot arrangement (the far boot ≈ 1.2 H ahead of the near boot), so `exit: idle` has no pose pop and no foot slides.

**`walk_stop_a`**: entered while the near foot is planted and the far foot swings; the far foot's next contact is the stop.

| Drawing | Ticks | Span | Pose |
|---|---|---|---|
| 01 | 6 | 0–6 | the far (planting) foot flat at idle spacing; pelvis at the bottom of the bob (1 px deeper than walk); lean 3 → 0°; the near (trailing) leg draws in toward the hips, heel up; both arms carry 3° past their walk range; the scarf swings forward to rest (trails 6°, not 10–12°) |
| 02 | 6 | 6–12 | the near heel set down (placed, not slid) in idle_01's arrangement; arms settle with a 1.5° overshoot; the scarf overshoots 2–3° past rest, then settles; the head lags 1 px |

**`walk_stop_b`**: entered while the far foot is planted and the near foot swings. The near foot lands first, so an extra lift-and-place drawing brings the far foot forward. No slide.

| Drawing | Ticks | Span | Pose |
|---|---|---|---|
| 01 | 6 | 0–6 | the near (planting) foot flat under the hips, a shortened step; pelvis at the bottom of the bob (1 px deeper than walk); lean 3 → 1°; the far (trailing) foot rises onto its ball; arms carry 3° past their walk range; the scarf swings forward toward rest |
| 02 | 6 | 6–12 | lift: the far foot lifts (at most 0.3 H) and passes the near foot; weight wholly on the near foot; lean → 0°; the pelvis travels forward with the step |
| 03 | 6 | 12–18 | place: the far foot set down (not slid) ≈ 1.2 H ahead of the near boot, idle_01's arrangement; arms settle with a 1.5° overshoot; the scarf overshoots 2–3° past rest, then settles; the head lags 1 px |

**Visual Description:** Lead > follow (both): legs > pelvis > chest > arms > head > scarf.

**Manifest data:** drive time. Per step `stance` and `root_x` for the planted foot. `authored_distance` ≈ 13 px (a) and ≈ 20 px (b): ramps from 130 px/s to 0 over the clip (proposal; the pipeline derives the real values from `root_x`). `enter`: `walk_stop_a` from walk ticks 0–35 (near stance, far foot swinging); `walk_stop_b` from walk ticks 36–71 (far stance, near foot swinging). Events footstep 0 in both (the planting foot is flat on 01), and footstep 12 in b (the far foot placed). Exit idle (tick 0). cancel_from 0.

**Open (gameplay-programmer):** a cut early in an `enter` window can move the free foot more than 1 H in one drawing, which is a QA blocking threshold (motion design §8). The controller design must keep the cut inside that limit.

**Art Bible Anchors:**
- §5 Motion rules: foot lock, overlap.
- §1 Principle 2 (amended): transitions under 0.35 s, eased.
- §8 Naming (variant suffixes `_a`/`_b`), frame timing and pivot.
- §5 Pose style: ends on the exploration idle.

**Production:** Puppet. Fallback: none; the art-director rates this puppet only.

**Status:** Needed

---

## ASSET-023 — Run stop / skid

| Field | Value |
|-------|-------|
| Category | Sprite / 2D Art (animation) |
| Dimensions | Shared canvas; 3 drawings × 6 ticks = 18 ticks = 0.3 s (table) |
| Format | PNG |
| Naming | `char_elias_run_stop_01..03.png`; source_id `run_stop_01..03` |
| Texture Res | T1 |
| Memory | ≈ 0.3 MiB |

| Drawing | Ticks | Span | Pose |
|---|---|---|---|
| 01 brake plant | 6 | 0–6 | the front (far) heel 0.6 H ahead of the hips, knee 25°; trunk flips from +11° to −4°; pelvis 0.25 H below the run line; bracer arm thrown forward (+40°, elbow 60°), tool arm swings forward; the scarf swings forward over the shoulder, no more than 1.2 H from the neck |
| 02 skid | 6 | 6–12 | the front foot slides ≈ 0.8 H (the one deliberate slide); the back leg trails with the toe dragging (knee ≈ 60°); trunk ≈ −2°; ASSET-019 dust registers at the heel, Present layer only |
| 03 settle | 6 | 12–18 | the rear foot steps up into idle_01's arrangement; trunk to 0°; arms settle with a small overshoot |

**Visual Description:** One variant, with the far foot forward throughout, so it lands on idle's foot arrangement. A braking action, not a stunt: no knee slide, no hero pose. Lead > follow: legs > pelvis > trunk > arms > tool > scarf.

**Manifest data:** drive time. Foot lock off (the skid slides on purpose). Slide distance ≈ 58 px (ramp from 386 px/s to 0 over 18 ticks; proposal). `enter`: run ticks where the far leg leads (≈ 8–27, `pass_r` to `pass_l`; the pipeline derives the exact window). Events footstep 0; dust (`vfx_dust_step`, Present only) at 0 and 6. Exit idle. cancel_from 0.

**Art Bible Anchors:**
- §5 Elias's state: effort shows, no hero poses; §5 Scarf limit.
- §5 Motion rules.
- §2 Memory Layer: no dust.
- §1 Principle 2 (amended): a transition under 0.35 s, eased.

**Production:** Puppet. Fallback: none; the art-director rates this puppet only.

**Status:** Needed

---

## ASSET-024 — Turn

| Field | Value |
|-------|-------|
| Category | Sprite / 2D Art (animation) |
| Dimensions | Shared canvas; 2 drawings × 3 ticks = 6 ticks = 0.1 s (table) |
| Format | PNG |
| Naming | `char_elias_turn_01..02.png`; source_id `turn_01..02` |
| Texture Res | T1 |
| Memory | ≈ 0.2 MiB |

| Drawing | Ticks | Span | Pose |
|---|---|---|---|
| 01 | 3 | 0–3 | the body still carries the old direction: trunk pitched −4° (behind the new facing); the scarf swung forward over the chest 8–10° past rest; the tool lagging 4° nose-up; front foot flat, back foot on its toe; pelvis −1 px; head level |
| 02 | 3 | 3–6 | trunk 0 → +2°; the scarf swings back across the shoulder to 2° past rest; the tool settles |

**Visual Description:** Authored in the new facing, because facing flips on the input tick (motion design §6). Entered from idle and walk; a reversal from a run plays ASSET-023 first. Lean and scarf carry the turn. Both drawings stay strict profile: a frontal or three-quarter view would expose the hand swap that the screen-relative facing rule exists to avoid. Do not scale the body width.

**Manifest data:** drive time; played in the new facing. Exit idle, walk or run, whichever input is held. cancel_from 0.

**Art Bible Anchors:**
- §5 Facing: mirror, screen-relative; hybrid rejected.
- §5 Pose style: no squash and stretch on the body, only on the scarf.
- §1 Principle 1.
- §1 Principle 2 (amended): a transition under 0.35 s, eased.

**Production:** Puppet. Fallback: none; the art-director rates this puppet only.

**Status:** Needed

---

## Decisions 2026-10-03

**Merge rule** (approved by the user): poses, motion descriptions, lead > follow order and anchors come from the art-director. Tick splits also come from the art-director; they keep the spec's own boundaries. Manifest and engine data come from the technical-artist, re-timed to those splits.

**Art-director items**
1. 12/s floor vs the agreed counts → art bible §1 Principle 2 reworded (user decision): locomotion cycles at 12 or more drawings/s; idle loops exempt where the largest per-drawing step is 0.5 px or less; transitions under 0.35 s need only be eased. No drawings added.
2. Dodge 0.4 H drop vs "back knee near the ground" → keep 0.4 H; dodge_03 is a low crouch with the back shin trailing.
3. "Exactly three cyan lights" → at most three, never a fourth; a missing light must be hidden by his own body (production step 2, base prompt, Avoid, ASSET-001). The base prompt still names the three lights, because generators need a positive count, and it now allows one to stay hidden.
4. Ticks vs hurt and distance-driven clips → hurt and death get no onset easing; run `rate_range` tops out at 1.0.
5. Tier A "face profile" vs the four expressions → the spec reads profile as the outer contour; pain is a closed-teeth grimace (HEAD-V). Art bible wording unchanged.
6. Idle cap → shoulders at most 1.8 px (0.06 H); the fidget's 2 px dip is exempt as a gesture.
7. Pivot on ungrounded drawings → the technical-artist's method: the lift is baked, the pivot stays on the clip ground line, and registration reads that line. The art-director's `root_y` field is not used.
8. Naming → `_a`/`_b` variant suffixes; support leg in `enter` (art bible §8 note added).
9. Walk stop vs idle's foot arrangement (was blocking) → `walk_stop_a` 2 drawings / 12 ticks; `walk_stop_b` adds a lift-and-place drawing, 3 / 18, no slide.
10. Fidget seam → entry at idle tick 0 only; resume at idle tick 60 (inside idle_04, 12 ticks left).
11. Joint stagger vs 1–2 frame anticipation → three tiers (hips plus chest, shoulder plus elbow, tool); wind-up at most 2 drawings; hit ticks unchanged.
12. Baked light on rotations past 45° → accepted on death 05–07 only.
13. Budget → art bible §8 envelope 17–25 MiB (user decision). Nominal: 156 drawings in this run (15.6 MiB); 173 character drawings with ASSET-012 and 015 (17.3 MiB); ≈ 20.2 MiB with VFX; ≈ 25 MiB pessimistic.
14. Silhouette review items (C-head vs the leading knee in walk 20–24 and run; slam raise arm vs hair mass) → decided at key review: raise the carry pitch by up to 8°, or accept the overlap in at most 3 drawings.

**Technical-artist items**
- C1 → as item 1, in the user's wording ("more than 1 px per drawing" not used).
- C2 → `_a`/`_b`, not `_r`/`_l` or `near`/`far`.
- C3 → even holds are a preference only; every step is a whole number of ticks, at least 2. Walk 3, turn 3 + 3 (not 2 + 4), hurt flinch 3.
- C4 → `rate_range` walk [0.7, 1.5], run [0.8, 1.0]; a run-speed buff needs new run drawings or a rule change.
- C5 → 17–25 MiB.
- C6 → no encounter idle; every recovery ends on idle_01 (user decision).
- C7 → the art-director's splits keep the spec's boundaries, so the technical-artist's 1-tick moves are not taken. Dodge glide and brake stay at 5 and 13. Pulse fire stays at 5. Push hit is at tick 6 (as in the spec: brace 4 + shove 2) with a 5-tick contact hold. Jump renumbers to 08 land contact, 09 compression (hard only), 10 recover. Hurt has no ease before the flinch. Re-timed data: dodge `brake`, dust and footstep 14 → 13; pulse `fire` 4 → 5 and cancel 12 → 13; push cancel 12 → 11; death `body_down` 30 → 28; fidget `heft` 20 → 23; walk stop footstep 6 → 0, because the planting foot is flat on drawing 01.

**Still open**
- Idle vs the reworded floor: the technical-artist estimates the idle's largest step at ≈ 0.6 px, above the 0.5 px exemption. Measure at export. If it is over, the lead picks between a flatter inhale ease (peak speed at most 1.33× linear), a lower shoulder rise, or more drawings.
- Reading of the floor: it binds walk (20/s) and run (30/s). This spec reads the jump rise and fall loops (10/s) as airborne holds and the fidget (8/s) as a one-shot gesture, so neither is bound. The lead to confirm.
- Walk pass markers: the technical-artist's 18/54 vs the art-director's visible passing pose on walk_08 (tick 21). Settle from the curves at first export.
- Stop entry windows (ASSET-022, 023): see ASSET-022 Open.

---

## Not in this spec

- **Layer-switch seam and refused-exit outline** — belong to the layer-switching system; spec them with `/asset-spec system:layer-switching`. Art bible §8 keeps them procedural.
- **White hit flash, emissive strips, rim light, Memory tint** — shader work on Elias's material (art bible §8), not drawn assets.
- **Health pips, pulse-charge HUD** — HUD assets (`/ux-design hud`).
- **Encounter idle loop — none** (user decision 2026-10-03). Every recovery (dodge ASSET-006, attacks 007–009, push 010, pulse 011, hurt 013) ends on the exploration idle_01 pose, so `exit: idle` has no pose pop. The Ready stance stays a model reference on ASSET-001 only.
- **Close-up portrait** — deferred until the dialogue/evidence UI defines where portraits appear.
- **Audio** (footsteps, Arc Cutter, pulse, push, vocal efforts) — handed to `/team-audio`.
