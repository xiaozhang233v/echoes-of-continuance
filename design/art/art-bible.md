# Art Bible: Echoes of Continuance

> **Status**: Draft
> **Owned By**: art-director
> **Last Updated**: 2026-10-03
> **Art Director Sign-Off (AD-ART-BIBLE)**: SKIPPED 2026-10-02 — solo mode
> **Scope this run**: Sections 1–5 and 8 (user choice; `workflow: minimal` requires none). Sections 6, 7 and 9 not authored.

`/art-bible` writes these nine sections in this order and replaces each
section's `[To be designed]` line as that section is approved. A section still
holding its placeholder is incomplete; a later run fills only those.

## 1. Visual Identity Statement

**One-line visual rule**

> Elias is the constant and the layer is the variable: light and surface change, the outlined silhouette never does.

- Tiebreaker: if a choice changes how Elias looks between layers, reject it. If it changes how the world looks between layers, it must be finish, not form, unless a puzzle needs the form.

**Locked anchor and references**
- Elias's design is fixed: painterly, outlined, semi-realistic, about 7.3 heads (7–7.5), with the existing costume and Arc Cutter. No flat vector, pixel art or chibi.
- **Character rendering truth** (user decision, 2026-10-02): the clean cel-shaded, outlined rendering of `art/character_2d/elias/frames_v3/` is the standard. The gritty concept sheet (`assets/characters/elias_final/design/concepts/elias_original_concept_sheet.jpg`, formerly `444b4a8e1d547752b0cec11dc03934ac.jpg` at the repo root) is a mood and weathering reference for environments only.
- **From Dead Cells:** animation priority (snappy anticipation, a clear hit frame, short recovery) and emissive accents against muted ground.
- **From Hollow Knight:** a hard-edged hero over value-compressed background planes, and one dominant hue family per zone with a constant hero.
- **Not taken:** Dead Cells' 3D-to-pixel rendering and Hollow Knight's near-flat, low-detail hero. The locked Elias design rules both out.

**1. The silhouette is the contract.**
- Elias must identify as a flat black fill at gameplay scale. Load-bearing shapes: the messy hair mass, scarf tail, white shoulder pad and Arc Cutter (round hub plus slotted head).
- Proportions are locked at 7–7.5 heads. Measure the Arc Cutter's overall length once, in head-heights, from `art/character_2d/elias/keyframes_v2/00_body_model.png`, and check every frame against it. Pad and bracer placement stay fixed.
- The clean dark outline goes only on things in the playable plane: Elias, enemies, interactables, collision geometry. Background planes are painted with no hard outline. The refused-exit outline (spec §5.1, §13) reuses this vocabulary.
- Evidence of the failure this prevents: `art/character_2d/elias/frames_v3/revision_v6/walk_a.png` reads about 5–5.5 heads, with short legs and thickened arms. A silhouette overlay on the body model would have caught it.
- **Design test:** when a frame or asset is torn between richer interior detail and a cleaner silhouette, choose the silhouette. Straps, buckles and stitching are the first things to simplify.
- Takes from Hollow Knight: figure and ground separated by value and edge, not hue.
- Serves: brief "Elias … must read in both"; spec Pillar 2.1.

**2. Poses are verbs, drawn as keys first.**
- Every action must be recognisable from its extreme-pose silhouette alone. Attack keys: wind-up, drive, contact, follow-through, recovery (zh-CN production spec).
- Prefer fewer, stronger frames with a quick wind-up and short recovery. Fewer frames also means fewer chances for head size, leg length or the weapon to drift.
- No in-betweens until the keys are reviewed (zh-CN production spec, step 4).
- **Design test:** for timing-critical actions (attacks, hurt, dodge, push, pulse), when motion is torn between smoother (more in-betweens) and clearer (stronger key pose, fewer frames), choose clearer. For locomotion and idle, natural comes first: continuous weight, overlap and follow-through. Locomotion cycles play at 12 or more drawings per second; idle loops are exempt where the largest per-drawing step is 0.5 px or less at the display tier; transitions shorter than 0.35 s need only be eased (no 12/s floor). Keys are still reviewed before in-betweens. *(Amended 2026-10-03 by the lead after the walk v1 / idle v1 review; see `design/art/elias-motion-design.md`. Floor reworded 2026-10-03 by the lead during `/asset-spec character:elias`.)*
- Takes from Dead Cells: responsiveness over fluidity — snappy anticipation, an unmistakable hit frame, short recovery.
- Serves: spec Pillar 2.5 (difficulty comes from timing and execution, so timing must be legible); the brief's ~20% combat.

**3. Same landmark, different finish. The layer reads as a system running, not a past remembered.**
- Present and Memory pairs share landmark forms so matched coordinates stay readable. Finish carries the layer:
  - Present: erosion, rust, standing water, invasive growth, failing industrial light.
  - Memory: intact, polished, cool cyan, controlled magenta, slightly too clean and too evenly lit.
- Memory never reads as nostalgic or rewinding: no sepia, film grain, VHS or rewind cues (spec §13).
- Background planes stay value-compressed and lower-chroma than the playable plane in both layers. The most saturated or emissive element in a frame is what the player must act on (Elias's lights, the valid-exit cue, a hazard). Shape and motion cues back up hue (spec §15).
- **Design test:** when a Present/Memory pair is torn between changing form and changing finish, change the finish. Change form only where the puzzle needs it (blocked versus traversable), and keep one landmark intact so coordinates stay legible.
- Takes from Hollow Knight: each region holds one dominant hue family while the hero stays constant; here the two layers are the two families. Takes from Dead Cells: emissive accents on muted painted ground carry the gameplay-critical information.
- Serves: spec Pillars 2.1 and 2.2; brief "careful investigator", because evidence and valid exits must be findable.

## 2. Mood & Atmosphere

**Mood logic**
- Present is warm, uneven and failing. Memory is cool, even and perfect. ARGUS is precise, rhythmic and magenta.
- In every state, what the player must act on is the brightest or most saturated thing in frame (Section 1, Principle 3).
- ARGUS stays nonverbal in every state (spec §2.4, §13): lenses, shutters, doors, light and sweeps only. No text, voice or face.

**1. Present exploration** (ruin interior, including the pod awakening as its opening beat)
- **Target:** wary solitude, a careful trespass in a place that was left, not destroyed. Unsettled, not scared (brief: "careful investigator"; spec §2.6).
- **Light:** warm-biased, low-key, medium-low contrast. Overcast cold-grey daylight leaks in low through breaches, a late-afternoon feel of light that is leaving. Failing amber lamps flicker irregularly in pools. Shadows are warm brown-black, never blue.
- **Carries the mood:** standing water mirroring a stuttering amber lamp; undisturbed dust with no tracks but Elias's (spec §7.2); vegetation splitting concrete.
- **Energy and descriptors:** low. Stale, damp, dust-furred, intermittent, patient.
- **Opening beat (awakening):** fragile and disoriented, a body rather than a hero. The pod's cold-white glow with cyan indicators is the only key; use value falloff at the edges, not blur. The light warms to amber as he leaves the pod.

**2. Present vista** (outer-core overlook: ruined city, settlement)
- **Target:** the scale of absence. Grief and awe without despair.
- **Light:** the lowest contrast in the game. A pale cold overcast sky over a warm-grey ruin; planes stacked in haze, each lighter and less saturated than the last. No sun disc, no golden hour.
- **Carries the mood:** a few small warm lights from the settlement, the only warm points in a grey city. The un-scavenged outer-core ruin sits in the foreground (spec §7.2, slice item 6).
- **Energy and descriptors:** lowest. Vast, hushed, weathered, distant.

**3. Memory Layer exploration**
- **Target:** uncanny calm, politeness with no one home. Unnerving because nothing is wrong. Explicitly not nostalgia (spec §2.2).
- **Light:** cool-biased, steady, even. Soft top light with no direction, a permanent ordinary mid-morning. Low-to-medium contrast with crisp edges; blue-teal shadows. No flicker and no dust motes.
- **Carries the mood:** behaviour models repeat exact loops on exact timing; polished floors reflect Elias; Continuance branding in low-chroma orchid; Elias is the warmest thing in frame.
- **Energy and descriptors:** low-medium, metronomic. Tidy, hushed, glossy, periodic, weightless.

**4. Layer transition** (a roughly 0.2 s event; success and refused)
- **Success:** a clean hand-off, continuous, slightly uncanny — same place, different truth. A thin near-white seam with a cyan edge sweeps outward from Elias along the matched coordinate; palettes crossfade across it. Elias is unaffected. Motion is strictly outward: no reverse sweep, scanlines, grain or rewind cue (spec §13).
- **Refused:** soft denial — information, not punishment. The seam stalls at Elias; the destination collision outline shows as a dashed amber outline for a brief, provisional ~0.5 s, followed by two short dull pulses. No red, no shake by default, no pose change, no damage (spec §5.1).
- **Energy:** a spike under 0.5 s. The reduced-flash option turns the seam into a static outline fade (spec §15).

**5. Combat and evasion** (pre-breach: damaged maintenance units)
- **Target:** cornered competence. Short, sharp and survivable. An investigator under pressure, not a power fantasy (brief: ~20% combat).
- **Light:** Present baseline with local contrast spikes. Hard amber fault-light and sparks come from damaged units; nearby lamps stutter. Ambient does not change.
- **Carries the mood:** broken, asymmetric machines moving erratically — malfunction, not intent. The white-hot hit frame (Section 1, Principle 2) is the punctuation.
- **Energy and descriptors:** medium-high, brief, erratic. Jittery, sparking, clumsy-dangerous, close.

**6. Forbidden Zone breach and ARGUS response**
- **Target:** being weighed, not hated. Cold, procedural, inevitable pressure. ARGUS is not malicious (spec §4), so no rage.
- **Light:** night-mode. In Present, ambient drops, daylight is shut out, and the key becomes hard, narrow beams — the highest contrast in the game, with hard moving shadows. In Memory, the world stays calm and even and staff keep working in the same light; pursuers are the only magenta. Calm world against precise hostility is the mood.
- **Carries the mood (all nonverbal):** lenses tracking and tightening; shutters and doors closing along the route; magenta sweep lines and target-acquisition marks; turrets settling their aim; lights failing in lanes ahead.
- **Energy and descriptors:** high, rhythmic, mechanical (combat is erratic; this is metronomic). Precise, patient, synchronised, cold, relentless.

**7. Core offline and cold-boot timer**
- **Target:** an urgent hush. The Memory Layer is gone and the finite timer runs. Fragile, taut, solitary.
- **Light:** near-black Present, the lowest value in the game. Sparse amber emergency strips give low, local, pooled light. No ambient cyan or magenta; Elias's three light accents are the only cyan in the world.
- **Carries the mood:** the amber timer in countable segments, diegetic where possible; motionless cameras with unlit lenses; frozen doors.
- **Cold boot (staged):** each reopened switch relights a sector — amber, then neutral white, then Signal Cyan on the last switch. Magenta never returns (spec §7.10, no resumed hostility).
- **Energy and descriptors:** low but taut. Dark, still, urgent, hollow, fragile.

**8. Ending signal**
- **Target:** open awe, unresolved. Wonder with unease, calm and not triumphant (spec §7.11).
- **Light:** pre-dawn blue hour through the opened exit, so day has not arrived. Low contrast, cool-neutral. The external monitor's soft light is the single key on Elias.
- **Carries the mood:** one periodic pulse on an otherwise quiet display; ARGUS cameras follow with unlit lenses and no magenta lock. The signal's colour sits outside the three semantic hues (neutral white) so it has no pre-assigned meaning. Waveform stays open (spec §19.6).
- **Energy and descriptors:** low, still. Expectant, hushed, vast, unresolved.

**9. Menus, evidence log, death restart**
- **Target:** calm control, the investigator's desk. Deliberate and readable, the opposite of the breach.
- **Light:** no world light. Flat Charcoal ground with Bone text; cyan marks only the active item. Pause dims the world to about 50% and desaturates about 30%, keeping Elias's outline. The evidence log looks human-authored (Bone cards), never ARGUS-voiced (spec §15).
- **Death:** a short fade to Charcoal (provisional ~0.5 s), no red and no text, straight to the checkpoint — the "investigator, not hero" tone (brief: fail state).
- **Energy:** the lowest interactive.

**Distinctness at a glance**

| State | Temperature | Light behaviour | Dominant emissive | Tempo |
|---|---|---|---|---|
| Present exploration | warm | flicker | amber | irregular |
| Present vista | cold sky over warm ground | haze | none | still |
| Memory exploration | cool | steady | cyan | metronomic |
| Breach | hard neutral | sweeping beams | magenta | rhythmic |
| Core offline | none | pooled amber | Elias's cyan only | taut |
| Ending | pre-dawn cool | monitor-soft | neutral white | still |

## 3. Shape Language

**Shape law:** organic asymmetry is human, perfect symmetry is the system, broken symmetry is a failing machine. This extends the visual rule (Elias constant, the world's finish varies): the shapes name who owns what.

**1. Symmetry is the code.**
- **Elias:** organic and asymmetric — thick-thin contour, trailing scarf, off-centre mass, hooked weapon. His gear is hand-worn, never system-perfect, so he never looks system-native.
- **System** (Memory architecture, ARGUS processes): perfect bilateral or radial symmetry, orthogonal, one corner radius.
- **Failing machine** (Present): symmetry broken once, with one limb dislocated or one panel hanging.
- **Emotion:** Elias reads as fallible and careful; the system as calm and watching; the failing machines as pitiable and dangerous.
- **Design test:** if a shape's symmetry does not match its owner, redraw the shape.
- Serves: Section 1 Principle 1 (Elias's asymmetry is load-bearing); spec Pillars 2.3 and 2.4; brief "not a chosen saviour".

**2. One trait per archetype, readable as a flat black thumbnail.**
- **Elias:** scarf trail plus the hooked-circle Arc Cutter plus the hair mass (7–7.5 heads).
- **Memory behaviour models:** compact "commuter" form, closed contour, symmetric stance, no protrusions. Tone-on-tone edge, no hard dark outline. Trait: the silhouette repeats identically every loop.
- **Complete archived minds (Kells):** an individual asymmetric silhouette with one personal garment or prop. Hard dark outline and a contact shadow, meaning "physically there" (Section 1 outline rule). Trait: the only Memory figure whose pose breaks the loop and turns toward Elias (spec §10).
- **ARGUS-controlled processes:** faceless monolith or column, perfectly symmetric, no hands. Trait: a single aperture and stepped, synchronised motion. Never paired lenses, a face layout or humanoid limbs (spec §2.4, §13).
- **Damaged maintenance units:** a once-symmetric industrial body with one dislocated or sagging element and hanging cable. Trait: the one broken part, with erratic motion.
- **Lineup test:** line all five up in flat black. No two may share both symmetry type and protrusion type.
- **Emotion:** crowd sameness brings unease; being seen by Kells brings relief; ARGUS's single aperture brings the sense of being observed; damaged units bring pity and threat.
- Serves: Section 1 Principle 1; spec §10 (Complete-Mind Recognition, Cross-Layer Threats) and Pillar 2.1.
- **Open item:** this assumes behaviour models do not collide with Elias. If they are physical, they take the hard outline and are separated by value instead. Confirm with game design.

**3. Environment: same landmark, ordered or eroded.**
- **Memory:** perfect orthogonals, one corner radius, repeated modules, symmetric layouts. Diagonals only for ramps and stairs.
- **Present:** the same bays, broken — sagging horizontals, 20–40° collapsed slabs, long vertical seep stains, curved invasive growth breaking the grid, heavy low masses.
- **Decay shapes:** sag, seep and overgrowth. No blast-radial craters (spec §13: years, not one explosion).
- **Landmarks:** one landmark silhouette per room (column bay, lift shaft, skylight frame) persists in both layers. Blocked versus traversable is a missing or present mass — a collapsed slab versus an intact floor — not new forms.
- **Platform grammar:** standable surfaces get a straight horizontal edge, a lighter top lip and the hard outline. Decoration never makes a false horizontal in the playable plane. Background planes carry no hard outline.
- **Emotion:** Present is the melancholy of neglect; Memory is comfort that is slightly too much.
- Serves: Section 1 Principle 3; spec Pillars 2.1 and 2.6.

**4. UI shape grammar: shape carries the meaning, colour backs it up.**
- Circle or arc: system state (cooldown, pulse charge, interlock count).
- Rounded rectangle: human-authored records and labels (evidence cards).
- Solid versus dashed outline: valid versus refused exit.
- Diagonal stripes or triangle: Present malfunction hazard.
- Discrete, countable pips or segments for health and timer, not gradient bars.
- Evidence tiers: observed = open outline, correlated = half-filled, confirmed = filled (spec §15).
- ARGUS has no UI shapes. Its shapes are diegetic only: apertures, shutters, sweeps (spec §2.4, §15).
- **Emotion:** precise and calm. Countable segments make timer tension legible without panic.
- Serves: spec §15 and §17 (shape and motion supplement colour); Section 1 Principle 3.

**5. Hero versus supporting: the squint order.**
- At about 5% blur the read order is Elias → operables → threats → terrain → background.
- Elias is the only organic, asymmetric, outlined figure. Operables are clean primitives with one cyan line. Threats are sharp diagonals (malfunction) or an aperture on a monolith (ARGUS). Terrain is large orthogonal masses. Background is soft, unoutlined and value-compressed.
- **Design test:** if the squint order inverts, simplify the louder supporting shape.
- Serves: Section 1 Principles 1 and 3; spec Pillar 2.5 (readable telegraphs).

## 4. Color System

**Colour logic:** colour says who is acting. Amber is the broken old world, cyan is the live system you can use, magenta is the system's attention, and bone is people.

**Primary palette (7)**

Hex values are by-eye proposals. Sample Elias's swatches with an eyedropper from `art/character_2d/elias/frames_v3/model.png` before locking them.

| # | Name | Hex | Role and why |
|---|---|---|---|
| 1 | Charcoal Ink | `#1B1B20` line / `#36373D` suit mass | Neutral anchor and outline. The outline is Elias's identity (Section 1). |
| 2 | Rust Earth | `#8A5638` (shadow `#4A3022`) | Present's dominant mid. Iron oxide and dried clay say years of decay (spec §2.6). Elias's leather browns live here, so he harmonises with Present. No semantic meaning. |
| 3 | Dust Sand → Bone | `#A8977B`–`#CDBD9F`, top step Bone `#E4DCCB` | Present lights and concrete. Bone is reserved for Elias's pads and scarf and for human-authored text: in this world, Bone means a person made this. |
| 4 | Sodium Amber | `#E8A23A` (dim `#A8681F`) | Present's failing industrial light and every cue meaning "limited, failing, blocked". Sodium and warning lamps are the colour of human infrastructure running out of power. |
| 5 | Archive Blue | `#0F2230` / `#2B5B78` / `#8DB4C8` | Memory ambient. Reflected, not emissive. Cold polished clinical and data-centre surfaces. |
| 6 | Signal Cyan | `#3FE0F5` (core `#D8FBFF`) | Live Continuance hardware you can operate: Elias's three lights, terminals, pod indicators, valid-exit cues. Elias is a maintenance operator (spec §4), so his gear speaks the hardware's language. |
| 7 | Argus Magenta | `#E03A93` | ARGUS's attention only — emissive and in motion. The one hue absent from earth, sky, water and foliage, so it reads as artificial will. Magenta rather than red because ARGUS is not malicious (spec §4): attention, not anger. |

- **Brand Orchid** `#7C4F7A`: low-chroma sibling of magenta for decorative Continuance signage. Never emissive, never above ~35% saturation.
- **Verdigris Moss** `#66714F`: non-semantic environment tint for invasive vegetation.

**Semantic assignments**
- **Operable or safe:** Signal Cyan. Pre-breach the system is passive toward Elias, and powered hardware is the thing you can use.
- **Danger from the broken world:** Sodium Amber plus diagonal hazard stripes (malfunction).
- **Danger from system intent:** Argus Magenta plus aperture or sweep motion.
- **Why two dangers:** it separates malfunction from intent — the colour form of spec §2.4, conflict expressed through behaviour.
- **Reward or progress:** Bone card fill when evidence is recovered, then a cyan tick when it is confirmed or the route opens. There is no loot rarity; reward is knowledge and access (spec §9).
- **Damage to Elias:** white-hot hit flash plus a pip break. **No red in the semantic set:** Rust owns the red-orange field, and red-green colourblindness would compromise it.
- **Reserved:** neutral white for the ending signal, so it carries no pre-assigned meaning.

**Per-layer colour temperature**
- **Present:** warm-biased. Ambient neutral-warm grey; shadows warm brown-black `#1E1A17`, never blue. Key light is flickering amber lamps plus cold-grey daylight `#9AA3A6` through breaches. Surface saturation ≤ 45%. Cyan appears only as emissive live hardware, so it stays rare and meaningful.
- **Memory:** cool-biased. Ambient Archive Blue; shadows `#0F2230`. Steady, even light. Surface saturation ≤ 50%. No amber and no flicker. Warmth belongs only to people: Elias and complete minds keep warm skin tones; behaviour models are graded slightly cool so their warmth reads as rendered, not lived (a colour tell for spec §10).
- **Breach:** Present ambient drops 20–30% and the key goes hard-neutral; magenta joins as emissive. Memory ambient is unchanged.
- **Offline:** the Memory palette is absent, Present sits at its lowest value, and amber is the only environment emissive. Cyan returns last, during the cold boot.

**Cyan collision rule** (user decision, 2026-10-02: Elias's colours do not change)

The greybox in `prototypes/combat_review/demo.gd` (`#101e23`, `#608f92`) and the project clear colour `#131C21` already sit at about 184–196°, the same hue family as Elias's strips, so the collision is real. Resolution — three locks plus a tint cap; no change to Elias, so the existing `frames_v3` frames and the prototype frames stay valid:
1. **Hue lock:** Memory ambient is 200–212° (steel blue-cyan). Elias's emissive cyan stays at about 184–190°, an offset of roughly 15–25° toward green. Confirm exact values with an eyedropper.
2. **Value lock:** ambient is reflected and capped at V 60% / S 50% on non-interactive surfaces. Emissive cyan is V ≥ 90%, S ≥ 70%, with a near-white core. Elias's strips are always rendered as emissive.
3. **Form lock:** emissive cyan appears only as thin linear strips or small discs on dark masses (Elias, operable hardware). Never a large plane.
4. **Tint cap:** Memory grading reaches Elias as rim light plus a cool multiply of at most ~15%. His swatches sampled in Memory stay within ~10° of their Present hue: the scarf stays beige, the suit stays charcoal.
- **Test:** with Memory ambient at full intensity, Elias's three strips remain the highest-value cyan pixels on his body, and still read in greyscale and squint views.
- **Cost:** Memory environments lean steel blue-cyan at ambient, with true cyan reserved for emissives — a slight narrowing of Section 1's "cool cyan" for Memory ambient.
- **Engine-side emissive is the standard** (amended 2026-10-02, user decision; was "fallback"): the painted frames meet the value lock on only 0.7% of their cyan pixels, so Elias's own shader keys the three strips and writes them as emissive before the Memory tint applies, with a strip overlay as backup. Never recolour frames to fix the read. Details in Section 8.
- **Retired** (user decision, 2026-10-02): the monochrome blue "echo" Elias (formerly `output/meshy/elias-v2/echo/`, recycled 2026-10-08) is not Elias's Memory Layer look; it contradicts "Elias is the constant". Files are kept for history. The ghost figure on the concept sheet remains a mood reference only.

**UI palette and divergence**
- Panels `#1B1B20` at ~85% opacity; text Bone `#E4DCCB`; cyan for active, selected or confirmed; amber for timer, blocked or refused.

| Pair | Contrast (proposed hex; re-verify after sampling) |
|---|---|
| Bone on Charcoal | ~12.6:1 |
| Amber on Charcoal | ~7.9:1 |
| Cyan on Charcoal | ~10.8:1 |
| Magenta on Charcoal | ~4.3:1 (non-text only, its only use) |

- **No magenta in the UI, ever.** ARGUS does not use the UI as a channel (spec §15); magenta exists only diegetically.
- **No Rust or Moss in the UI.** The UI does not tint per layer — layer identity belongs to the world's finish. A small shape-coded layer glyph covers the HUD.
- Amber is the only warm UI hue.

**Palette per mood state** (ties to Section 2)
- Present exploration: Rust, Dust, amber lamps.
- Present vista: Dust and cold grey, small warm settlement lights.
- Memory exploration: Archive Blue with cyan hardware, orchid signage, Elias as the warm exception.
- Transition: near-white seam with a cyan edge; refused uses a dashed amber outline.
- Combat: Present palette with amber sparks.
- Breach: Present dimmed, hard neutral key, magenta sweeps.
- Offline: Charcoal with amber strips, Elias's cyan alone. Boot: amber → white → cyan.
- Ending: pre-dawn cool-neutral with a neutral white pulse.
- Menus: Charcoal, Bone, cyan.

**Colourblind safety** (colour is never the only cue)
- **Cyan vs Archive Blue:** blue-confusion risk for tritan, reduced chroma for protan/deutan. Carried by value (emissive ≥ 90% vs ambient ≤ 60%) and form (thin strips on a figure).
- **Magenta vs cyan:** both drift toward blue for protan/deutan. Luminance differs ~3:1; magenta is sweeping, pulsing or rotating apertures, cyan is steady linear glow. A sound backup must make ARGUS attention distinct from an operable cue (defer to audio-director).
- **Amber vs Rust and Moss:** similar hues for protan/deutan. Luminance differs ~3.5:1 against Rust; hazard stripes backstop amber. Green and red carry no gameplay meaning; vegetation hazards are never signalled by moss colour.
- **Amber vs magenta (tritan):** stripes versus aperture sweep, plus motion.
- **Valid vs refused exit:** solid vs dashed outline is primary. **Timer and health:** segment counts.
- **Process:** run protan, deutan and tritan simulation passes on each key room greybox in Godot before locking.

## 5. Character Design Direction

**Player-character archetype**
- Elias is a worn maintenance investigator: a lean, middle-aged man carrying a tool, not a soldier carrying a weapon (brief: "careful investigator, not a chosen saviour"; spec §4).
- He is the constant in both layers (Section 1). Organic asymmetry marks him as human (Section 3). Charcoal, Bone and Rust with three cyan lights, no more (Section 4).
- **Proportion authority:** `art/character_2d/elias/keyframes_v2/00_body_model.png` (neutral pose) for measurements and gear placement.
- **Rendering authority:** `art/character_2d/elias/frames_v3/` for line and shading (Section 1). Where the two disagree, the body model wins on measurements and frames_v3 wins on rendering.
- **Next deliverable:** one locked Elias model sheet in frames_v3 rendering at body-model proportions, with H grid lines. Every AI generation gets it as the reference image, and every output is overlaid on it.

**Locked model rules**

H (one head unit) = top of the **solid hair mass** to the chin, in profile. Ignore the spiky tuft tips: they move between generations and change H by about 10% (133 vs 119 px on the body model). All landmark heights below are measured down from the solid hair-mass top. *(Definition corrected 2026-10-02.)*

**Measured reference values** (2026-10-02; pixel bounds on a flat background, chin and hair-mass top read from 4× crops, ±3 px)

| Measure | `keyframes_v2/00_body_model.png` | ASSET-001 locked sheet (`art/character_2d/elias/model_sheet/char_elias_modelsheet_01.png`) |
|---|---|---|
| H (solid hair-mass top → chin) | ≈ 119 px | ≈ 124 px |
| Standing height (tuft tip → sole) | 881 px (7.4 H) | 910 px (7.3 H) |
| Arc Cutter, pommel → farthest point of the head | ≈ 322 px = 0.365 of height = 2.7 H | ≈ 317 px neutral / 327 px ready = 0.35 of height = 2.6 H |
| Head width (back of hair → nose tip) | — | ≈ 149 px neutral / 150 px ready |
| Hub height | ≈ 4.2 H | ≈ 4.3 H |
| Knee-pad centre | ≈ 5.05 H | ≈ 4.95 H |

ASSET-001 was locked on 2026-10-02 (`production/qa/evidence/asset-001-modelsheet-candidate-2026-10-02.md`). Its pixel values above replace the by-eye figures as the gate reference: scale a new frame so its H matches, then compare. On ASSET-001 the neutral pose's left forearm is bent 10° at the elbow, so its wrist sits higher than the hanging-arm wrist landmark; that is the pose, not a proportion change.

| Landmark | From top of hair (by eye) | Quick check |
|---|---|---|
| Chin | 1.0 H | defines H |
| Shoulder top (pad top) | ~1.4 H | |
| Chest-module centre | ~2.0 H | breaks the front contour |
| Elbow | ~2.7–2.8 H | about level with the belt when the arm hangs |
| Belt | ~3.0 H | |
| Wrist (arm hanging) | ~3.6 H | about crotch level |
| Crotch | ~3.9 H | |
| Knee (pad centre) | ~5.0 H (corrected 2026-10-02; was ~5.2 by eye) | thigh and shin within 0.2 H of each other (~1.3 / ~1.5 H) |
| Ankle | ~6.7 H | |
| Sole | ~7.3 H | total 7.0–7.5 H allowed |

- **Tolerances (proposed):** landmarks ±0.15 H; Arc Cutter ±10%.
- **Arc Cutter dimensions:** overall length ≈ 0.35–0.37 of standing height (**primary check**, independent of hair) and ≈ 2.6–2.7 H (secondary). Both must pass within ±10%. Handle ≈ 1.0 H. Head ≈ 1.7 H long × 1.0 H tall, the C-slot opening back toward the hand. Round hub ≈ 0.35 H across, directly in front of the grip. Cyan strip on the lower jaw, ≈ 0.5 H long.
- **Arc Cutter carry:** low, head forward, hub at ≈ 4.2 H (corrected 2026-10-02; was ≈ 4.0 by eye).
- **Sides (on the right-facing masters):** anatomical right = Arc Cutter in hand, bare forearm, sleeve rolled to the elbow. Anatomical left = mechanical bracer from the wrist to ≈ 0.8 H up the forearm, with one cyan strip on the outer face. Chest module on the front chest contour.
- **Pads:** the shoulder pad caps the deltoid, ≈ 1.4–2.3 H. Knee pads on the front of both knees, centred at ≈ 5.0 H, ≈ 0.7 H tall. No other white plate on the leg (the pointed shin plate under the near knee pad in `frames_v3/model.png` and the first ASSET-001 candidate is drift, not design). At gameplay scale they are off-white Bone, with an irregular contour standing in for "worn".
- **Scarf:** the neck wrap runs from the chin to ≈ 1.5 H. At rest the tail tip falls at 2.0–2.6 H, never below the belt. In motion it trails no more than 1.2 H beyond the back contour.
- **Three cyan lights, no more:** bracer, chest module, Arc Cutter strip. Anything else on him is unlit. A light hidden by Elias's own body (the bracer passing behind the torso in an arm swing) is not missing; a fourth light is always wrong. *(Amended 2026-10-03.)*

**Drift in the current assets** (measured by eye, 2026-10-02)
- `prototypes/combat_review/assets/elias/idle/02_idle_i02.png` reads ≈ 4.7 H with a heavy warm outline; `prototypes/combat_review/assets/elias/walk/05_walk_v4k02.png` reads ≈ 6.1 H with a thinner, cooler line. The in-engine set mixes generations and fails Tier A; re-export from reviewed keys.
- `frames_v3/model.png`: the Arc Cutter is ≈ 2.1 H (≈ 0.28 of height); the near knee pad sits high (≈ 4.5 H) with an extra white plate below it.
- *Correction 2026-10-02:* an earlier draft called the cyan glow at the back of the body model's belt a "fourth light" (a belt canister). It is the left-arm bracer of the far arm hanging behind the body, with the fist just below it. There is no canister and no fourth light.

**Detail tiers** (user-approved 2026-10-02)

| Tier | Rule | Elements |
|---|---|---|
| **A** — identical in every frame | checked on every frame (silhouette or landmark) | hair mass; face profile (brow, nose, jaw); scarf wrap and tail; charcoal suit as a dark mass; near shoulder pad; both knee pads; belt line; Arc Cutter (handle, round hub, slotted C-head, cyan strip; size per the two-number check); left-forearm bracer with its cyan strip; bare right forearm; chest module with cyan; boot mass and sole |
| **B** — may simplify or drop at gameplay scale | a state chosen for a clip holds for every frame of that clip | grey temple (simplify to one flat patch, never drop); stubble (tone only); scarf fringe and notches; rolled sleeve cuffs; fingerless gloves (dark hand, skin fingertips); harness straps (keep one diagonal strap, drop the rest); belt pouches (keep the one back-hip pouch); thigh pouch (dropped); garter straps under the knee pads; beige shin wrap; boot straps (simplify to two bands); beige waist rag (dropped by default — the most inconsistent element across sources); pad rivets; seams and stitching |
| **C** — close-ups and portraits only | drawn separately at master resolution | wrinkles and eye detail; stubble texture; pad chips and scratches; Arc Cutter bolts, rust and mechanical sub-detail |

- Rule of thumb: anything under ≈ 0.1 H at gameplay scale is Tier B or C; anything under ≈ 0.05 H is noise to remove before export.

**Facing** (user decision 2026-10-02: mirror, screen-relative)
- Left-facing Elias is the right-facing frame mirrored. The lock is screen-relative: the Arc Cutter is always in the hand nearest the camera, the bracer always on the far forearm, the chest module always on the front contour. Facing left, Elias is anatomically left-handed.
- **This supersedes** the "mirroring is not accepted as left-facing" rule in `docs/superpowers/specs/2026-09-28-elias-2d-production-design.zh-CN.md`. The prototype already mirrors (`prototypes/combat_review/elias.gd:141`).
- Why: no extra frames, half the drift surface, and a mirrored silhouette is pixel-identical, so the identity contract holds better than a separately generated set would. A true left set would hide the Arc Cutter behind his body and invite AI generators to swap sides.
- **Conditions:** no lettering or one-sided logos on his gear; bake only neutral top-front light; Tier C close-ups and cutscenes are framed right-facing or drawn true-sided, never mirrored.
- Naming note: `keyframes_v2/01_walk_left.png` is right-facing; "left" there means left-leg support.
- Rejected: a hybrid (mirror locomotion, true-sided attacks) — the weapon would visibly change hands at clip boundaries.

**Pose and expression style**
- **Register:** realistic anatomy with pushed keys. Exaggerate the line of action and the timing, never the anatomy. No squash and stretch on the body (it breaks the model lock) — only on the scarf, cloth and VFX smears.
- **From Dead Cells:** a 1–2 frame anticipation, a held contact frame, a short recovery. The weapon arc is carried by a VFX smear, not by stretching the arm or the Arc Cutter.
- **From Hollow Knight:** economy in attacks — a few strongly silhouetted poses — and near-still idles so the world carries the ambient motion. Near-still means small (at most 0.06 H), not frozen: the idle is continuous and layered (breath, postural sway, arm and tool follow-through, scarf), with periods that do not line up. *(Amended 2026-10-03.)*
- **Motion rules** (2026-10-03; numbers in `design/art/elias-motion-design.md`):
  - Locomotion is generated from continuous gait curves (human joint-angle data), never typed as linear keys; every channel eases.
  - The planted foot is locked to the ground and the pelvis follows from it: walk bob 5–7 px at 1080p, lowest just after contact, highest at passing.
  - Overlap: the arms swing opposite their own-side leg and lag it; the bracer arm swings from the shoulder; the tool lags the wrist and overshoots slightly at reversals; the head stays level and rides the bob one drawing late; the scarf trails.
  - Asymmetry in amplitude (the heavy tool side), never in timing.
  - Breathing moves parts rigidly; the body is never warped or stretched.
- **Elias's state:**
  - Exploration idle: weight settled, head slightly forward, Arc Cutter carried low like a tool. The Ready pose in `00_body_model.png` is for encounters only.
  - Effort shows: hip-driven, visibly heavy wind-ups and bent-knee landings. No flips, spins, wall-runs or hero landings.
  - Prologue weakness (spec §7.1): slower timing on the same frames plus a few one-shot poses (pod emergence, stumble, hand on the wall). No separate locomotion set; scope is the producer's call.
  - Investigation reads through head angle, gaze toward the evidence, and a hand raised to a terminal.
- **Expressions:** four at gameplay scale — wary neutral, focused, strain, pain — carried by head angle and brow shape. Full facial acting is Tier C only.

**Telling characters apart at a glance** (consistent with Sections 3 and 4)

| Archetype | Silhouette trait | Edge | Colour | Motion | Height vs Elias |
|---|---|---|---|---|---|
| Elias | scarf trail, hooked-circle Arc Cutter, hair mass; organic asymmetry | heaviest dark outline | Charcoal, Bone, Rust; three cyan lights, no more | weighted, keyed | 1.0 |
| Memory behaviour models | compact symmetric "commuter", no protrusions; 3–4 shared body templates | tone-on-tone (pending the Section 3 open item) | graded cool; lights capped below Bone; no emissive | exact loops; never reacts to Elias | 0.9–1.05 |
| Complete minds (Kells) | individual asymmetric silhouette plus one personal garment or prop | full dark outline plus contact shadow | warm skin; no Bone-value whites; no cyan or magenta on the body | breaks the loop; head turns toward Elias | ~1.0 |
| ARGUS processes | faceless symmetric monolith or column, no hands, one aperture | dark outline | Charcoal or Archive Blue body; aperture dark at rest, magenta when attending | stepped, synchronised | 1.2–1.6 |
| Damaged maintenance units | once-symmetric industrial body, one broken element, hanging cable | dark outline | Rust and Charcoal; amber fault light; hazard stripes | erratic stutter | 0.5–1.2 |

- Present fixed defences and sentinel units (spec §11) follow the ARGUS row, because they act on ARGUS's will — an assumption for game design to confirm.
- **Never:** no other figure uses a scarf trail or a hooked weapon shape; no human figure carries cyan emissive (cyan means operable hardware); no character except Elias uses Bone-value whites.

**Legibility against the environment** (Sections 2–4)
- **Outline weight:** character outlines are at least 1.5× the weight of terrain and collision outlines. Outer line ≈ 2 px at display, interior lines about half.
- **Value separation:** keep ≈ 20 L* between his charcoal suit and whatever is directly behind him. In low-key states (breach, core offline), get it from an in-engine rim light or a lighter backing plane, never by recolouring the suit. Rim colour: amber in Present, steel cyan in Memory within the 15% tint cap.
- **Bone** stays the lightest warm value in the Present playable plane (Section 4).
- **Shading:** cel shading — a base tone, one shadow step (plus at most one occlusion step), a small highlight and emissive. No cloth gradients and no texture noise.
- **Composite test:** put every key frame over the busiest and darkest planned backgrounds at gameplay scale — a vegetated Present ruin, the near-black core-offline state, and a Memory crowd. Tier A must read in all three.

**LOD philosophy**
- **Art target** (user decision 2026-10-02): Elias at about one-fifth of screen height, ≈ 216 px at 1080p, so H ≈ 30 px. Acceptable range 180–240 px. The gameplay camera itself is finalised with `/setup-engine` and level design.
- Detail is decided when frames are authored, through the tiers. Runtime LOD is not used to recover detail.
- Close-ups are drawn separately, never upscaled from gameplay frames.

## 6. Environment Design Language

[To be designed] — architectural style and its tie to the world's culture,
texture philosophy (painted, PBR or stylised, and why), prop density rules per
area type, and environmental storytelling guidelines.

## 7. UI/HUD Visual Direction

[To be designed] — diegetic versus screen-space HUD, typography (personality,
weight, size hierarchy, minimum readable size), iconography style, UI animation
feel, and any art-direction versus readability conflict and how it was decided.

## 8. Asset Standards

Merged from the art-director (preferences) and technical-artist (engine constraints), 2026-10-02. Engine facts come only from `docs/engine-reference/godot/**`; gaps are listed under **Not sourceable** below and block `/setup-engine`. Prototype measurements are from `prototypes/combat_review/assets/elias/` (108 unique drawings in 146 frame files).

**Which 2D budgets apply**
- Poly/vertex budgets do not apply: every sprite is a quad.
- What applies: texture memory (the biggest), texel density and canvas size, frames per animation (a memory cost: ≈ 0.25 MiB per trimmed drawing at the prototype export, ≈ 0.1 MiB at the 1080p tier; puppet-made clips are limited by this budget only, since they reuse approved pixels and cannot drift — standard tier 2026-10-03: walk 24, run 20, idle 24 drawings, about 17–25 MiB for the full Elias set *(envelope widened from 17–22 MiB on 2026-10-03: attack drawings with the tool extended trim to ≈ 0.18 MiB, not 0.1)*), draw calls (texture and material switches), parallax overdraw (doubled during a layer transition), and one shader on Elias.

**File formats**
- **Masters:** PNG, RGBA, 8-bit, sRGB, lossless. Every raw AI output is kept unmodified next to its prompt record (as `prompts.json` already does). Layered working files: Krita `.kra` (free) or PSD, one per asset, flattened to PNG for export.
- **No JPEG** anywhere in the game pipeline. The concept-sheet JPG is reference only.
- **Game exports:** PNG RGBA, straight (not premultiplied) alpha, 8-bit sRGB with no ICC or gAMA chunk. Individual frame PNGs are the source of truth; atlases, if ever used, are generated by tooling.
- **Emissive masks** (`_emit`): only if the overlay option (B, below) is triggered.
- **Manifests:** one JSON per character, like `assets/characters/elias/manifest.json`, carrying per frame: drawing id (`source_id`), order and duration, key or in-between role, trim offset, foot pivot, source path, and review status (sketch / to-fix / reviewed / animatable, per the zh-CN production spec).

**Naming**
- Pattern: `[category]_[name]_[variant]_[size].[ext]`. Lowercase ASCII with underscores; no spaces, no Chinese characters, no version tokens.
- **Characters:** `char_elias_[action]_[nn].png`, two-digit, 01-based in playback order. No `_l`/`_r` facing tokens (left-facing is mirrored, Section 5). Never encode support leg in the name — `keyframes_v2/01_walk_left.png` is renamed on export. Variant suffixes are `_a`/`_b` (e.g. `char_elias_walk_stop_a_01.png`), never `_l`/`_r` or support-leg tokens; which leg a variant starts from lives in the manifest (`enter`). *(Added 2026-10-03.)*
- **No generation history in filenames:** `01_run_v5matched_run_v5fixed_run_v4k01.png` becomes `char_elias_run_01.png`. Provenance lives in the manifest.
- **Environment twins:** `env_[area]_[pre|mem]_[element]_[variant].png`, so Present and Memory pairs sort together (supports Section 1, Principle 3).
- **Other:** UI `ui_[element]_[state].png`; VFX `vfx_[effect]_[variant]_[size].png`; masks append `_emit`. A size token (`_1080`, `_1440`, `_2160`) appears only when more than one display tier coexists.

**Resolution and density** (user decision 2026-10-02: 1:1 per display tier)
- **Rule:** at each display tier, everything with the hard outline reaches the screen 1:1 — one texel per screen pixel. That covers Elias, enemies, interactables and playable-plane tiles. In practice: base resolution = display resolution, camera zoom 1, node scale 1. Integer scaling only helps nearest-filtered pixel art, not this linear-filtered painterly art.
- **Why:** the prototype's 1100×680 base (not 16:9) is enlarged ≈ 1.59× at 1080p, and `export.py` already shrinks masters with LANCZOS (median 0.31×), so the outline — Elias's identity (Section 1) — is resampled twice.
- **Primary tier: 1920×1080.** Elias's export at 1080p is ≈ 216 px tall (Section 5), drawn 1:1. 1440p and 2160p tiers are exported later from the same masters, never by enlarging an export.
- **Master headroom:** generate masters with Elias at least ≈ 440 px tall (2× the 1080p tier), so higher tiers export without upscaling. Today 23 of 108 drawings would fail a 1.59× re-export.
- **Density tiers** (texels per screen pixel at the display tier):

| Tier | Applies to | Density |
|---|---|---|
| T1 | Elias, all characters, interactables, collision terrain | 1.0 (one density for everything outlined, so outline weights match) |
| T2 | near and mid background planes | ≥ 0.75 |
| T3 | far planes, sky, vista (unoutlined, value-compressed, so softness is acceptable) | ≥ 0.5 |
| T4 | close-ups and portraits (Tier C art) | AI source resolution, ≥ 1024 px on the long side |

- UI density is Section 7's call (not authored this run); until then UI follows the 1:1 rule.
- **Gameplay link:** hit rects, the 44×240 collision rect, speeds and root motion in `prototypes/combat_review/elias.gd` are in pixels of the current export. Changing the export scale changes them — gameplay-programmer's area.
- **Rejected:** 2× density game frames drawn at 0.5× (art-director's ideal: 4K-ready) — it needs mipmaps (+33%) to avoid shimmer and costs ≈ 70 MiB for Elias versus ≈ 13 MiB at 1:1.

**Character sprite standards**
- **Working canvas:** one fixed canvas per tier for every clip, sized to fit the largest pose (overhead swing, extended follow-through). Current 512×512 is ≈ 74% empty (largest trimmed drawing 382×401, median 223×302).
- **Pivot:** foot pivot on the ground line (lowest sole row) **and on Elias's body centre line**, so the mirror axis runs through his body. Today the torso sits 70–105 px left of the mirror axis, so a turn makes him jump ≈ 140–210 px (worked out from the code). The collision rect must mirror with him (gameplay-programmer).
- **Trim and dedupe (required):** export each unique drawing once, trimmed, with ≥ 2 px transparent padding, its offset stored in the manifest so the pivot is rebuilt exactly. Load by `source_id`, not by per-clip path.
- **Atlas:** not needed for draw calls (Elias is one sprite). Keep the manifest-driven player until SpriteFrames per-frame ms timing and AtlasTexture margin behaviour are confirmed (not sourceable).
- **Frame timing:** animation advances in `_physics_process`, so every frame duration is a whole multiple of the physics tick and at least 2 ticks long. Today 107 of 146 frame entries break this (walk's 40 ms frames show for 33 or 50 ms; dash/04 is 30 ms).
- **Frames per clip:** today idle 5, walk 29, run 16, jump 15, combo 16, dash 11, others 7–9. The real cap is the per-character memory budget ÷ ≈ 0.25 MiB once a budget exists.
- **Alpha:** body interior fully opaque (255; currently ≈ 253). Alpha below 8 becomes 0 (idle has 636 px of haze at alpha 1). Clean 1–2 px anti-aliased edge, no halo fringe.
- **Strip before export:** paper tint and backgrounds, baked glow halos (the `frames_v3` sheets carry orange and blue halos), baked drop shadows. Glow, contact shadows and layer tint are added in-engine.
- **Baked light:** neutral top-front cel only, so frames stay mirror-safe and layer-neutral.
- **Colour:** export normalisation may adjust value and contrast toward the palette. Tier A swatches land within ±5° of their locked Section 4 hue (cyan 184–190°; measured today: 185/190/194° at p10/p50/p90). No export step may re-hue Elias. The current `study_color_normalization` step must be checked against this.

**Import settings** (Godot `.png.import`; current Elias imports already match)
- **Characters and the outlined playable plane:** `compress/mode=0` (lossless), `mipmaps/generate=false` (drawn 1:1), `fix_alpha_border=true`, `premult_alpha=false`, `size_limit=0`. Make tiers at export from the masters, never by shrinking at import.
- **Filtering:** linear for all painterly art; nearest is not allowed.
- **Unoutlined background planes:** candidates for GPU (VRAM) compression, tested against the value steps before adoption. Block compression rings on dark outlines, so never on T1.
- **Mipmaps:** only for assets drawn below ≈ 0.5–0.75 texel per screen pixel (camera pull-backs, vista). Art-director proposes 0.75, technical-artist 0.5; decide per asset. Each mipmapped texture costs +33%.
- APNG/GIF exports are for review only; `export.py` copies only the manifest's PNGs into Godot.

**Texture memory**
- **Formula:** M_char = drawings × average trimmed px × 4 B × tier² × (1.33 if mipmaps). Mirroring means one facing only.
- **Elias today:** 146 MiB as loaded → 108 MiB deduplicated → ≈ 26 MiB trimmed (≈ 27 MiB padded) at the current export. At the 216 px 1080p tier, ≈ 13 MiB.
- **Per room:** Present and Memory sets for a room are both resident — the transition is 0.2 s at matched coordinates, with no time to stream. M_room = Present planes + Memory planes + both tile atlases + characters on screen.
- **Plane width** = (screen_w + (room_w − screen_w) × f) × d, f = scroll factor (1 = playable plane), d = density. Example at 1920×1080, room 3 screens wide: a painted T1 playable plane is 23.7 MiB per layer; a far plane with f = 0.2, d = 0.5 is 1344×540 (2.8 MiB). Double everything for two layers. Unique painted T1 planes are the main memory risk — prefer tiles and props for the playable plane.
- Per-character and per-room ceilings: not sourceable until `/setup-engine` sets the memory ceiling.

**Emissive strips and the Memory tint** (user decision 2026-10-02: engine-side emissive is the standard)
- Measured across all 108 drawings: 13,176 saturated cyan pixels, of which only 93 (0.7%) meet the Section 4 lock (V ≥ 90%, S ≥ 70%). Idle median V 66%, S 60%. A 15% multiply turns V100 into V85, so any Memory multiply above 10% breaks the lock. The painted frames cannot meet the lock alone.
- **Standard — Option A:** a hue key in Elias's own CanvasItem shader (≈ 180–200°, S ≥ 35%) writes the strips as final colour at V ≥ 90 before the tint applies. 0 MiB, no extra draw call, a few ALU ops per fragment. Risk: halos.
- **Backup — Option B:** a strip-only overlay sprite per drawing (`_emit`), auto-extracted with A's key. ≈ +10% memory, +1 draw call, masks kept in sync by the manifest.
- Option C (mask sampled at the same UVs) only if a single draw call becomes mandatory: +25–100% memory.
- **The Memory tint** (≤ 15% cool multiply + rim) lives on Elias's own material through uniforms — never a global grade or a modulate over the whole canvas. The world's Memory look is baked into separate art, so no runtime world grade is needed.
- **Rim light:** alpha-edge rim in the same shader (2–4 extra samples, no new assets). Fix the 253 interior alpha first. Normal maps are out of scope (≥ 108 per facing, no staff artist).
- Glow is optional polish and must never be what meets the lock. Do not tune glow until the engine version is locked: in 4.6, glow runs before tonemapping with screen blending (`docs/engine-reference/godot/modules/rendering.md`), so it looks different on 4.5.

**Environment planes, parallax and tiles**
- **Parallax:** per layer, at most far, mid, near background, playable plane, plus one foreground plane. Each full-screen plane adds a screen of fill, and the transition draws both layer sets at once.
- **Tiles:** `TileMapLayer` (`TileMap` is deprecated since 4.3). Present and Memory TileSets share tile size, grid origin and collision shapes wherever the form is the same. Tile size is a whole number of pixels at T1, chosen with level design. Extend tile edges 1–2 px in the atlas.
- **Procedural outlines** (refused-exit dash, transition seam, ARGUS sweeps) stay procedural (`_draw`), with no texture memory.

**Draw calls and shaders**
- Elias: one sprite, plus 0–1 emissive overlay, plus procedural effects. Environment: one atlas per room layer, shared materials.

**Gate before a frame is marked "reviewed"**
- Silhouette overlay against the model sheet; H landmarks within tolerance; Arc Cutter two-number check (Section 5); outline weight; Tier A checklist; registration on the body centre line; timing on whole physics ticks.

**Not sourceable — blockers for `/setup-engine`**

Engine resolved by `/setup-engine` on 2026-10-03: **Godot 4.7.2**, GDScript, Forward+, Godot Physics 2D; the project moved to the repo root (`project.godot`: feature tag 4.7, `forward_plus`, 1100×680, `canvas_items`). The items below were written against the 4.6 reference and stay open until each is sourced from the 4.7 docs.

1. ~~NOT SOURCEABLE — Godot 4.7.2 is not covered by `docs/engine-reference/godot/**`.~~ Resolved 2026-10-03: the reference is pinned to 4.7.2 (4.6 → 4.7 span added) and 4.7.2 is installed.
2. NOT SOURCEABLE — Compatibility vs Forward+ differences for 2D (HDR 2D, canvas glow, 2D lights and shadows, CanvasItem shader features) — not covered by `modules/rendering.md`.
3. NOT SOURCEABLE — maximum texture dimension for the chosen renderer and target GPUs — not covered by `modules/rendering.md`.
4. NOT SOURCEABLE — GPU upload format for `compress/mode=0`, available compressed formats in the Compatibility renderer, and their look on hard outlines — not covered by `modules/rendering.md`.
5. NOT SOURCEABLE — non-power-of-two texture support (including repeat) in the Compatibility renderer — not covered by `modules/rendering.md`.
6. NOT SOURCEABLE — where canvas texture and mipmap filters are set (project default vs per CanvasItem) — not covered by `docs/engine-reference/godot/**`.
7. NOT SOURCEABLE — stretch aspect default and how `canvas_items` stretch samples textures — not covered by `docs/engine-reference/godot/**`.
8. NOT SOURCEABLE — 2D batching rules and draw-call cost in the Compatibility renderer — not covered by `modules/rendering.md`.
9. NOT SOURCEABLE — SpriteFrames per-frame duration semantics, AtlasTexture region/margin, AnimatedSprite2D — `modules/animation.md` covers 3D only.
10. NOT SOURCEABLE — CanvasItem shader multi-texture sampling, CanvasModulate scope, `light_mask`, PointLight2D and CanvasTexture normal maps — not covered by `modules/rendering.md`.
11. NOT SOURCEABLE — whether the 4.6 glow change applies to 2D canvas rendering — `modules/rendering.md` describes the change but not its 2D scope.
12. NOT SOURCEABLE — single-channel (R8/L8) mask import — not covered by `docs/engine-reference/godot/**`.
13. NOT SOURCEABLE — Parallax2D vs ParallaxBackground/ParallaxLayer — not covered by `deprecated-apis.md` or `breaking-changes.md`.
14. NOT SOURCEABLE — TileSet atlas padding options — not covered by `docs/engine-reference/godot/**`.
15. NOT SOURCEABLE — default physics tick rate and 2D physics interpolation — `modules/physics.md` only mentions 3D interpolation.
16. NOT SOURCEABLE — Shader Baker scope (renderer, canvas shaders) — not covered by `modules/rendering.md`.
17. NOT SOURCEABLE — target framerate, frame budget, draw calls, memory ceiling, overdraw limit, target platforms and resolutions — `[TO BE CONFIGURED]` in `.claude/docs/technical-preferences.md` and absent from `project.yaml` (the demo plan mentions Windows only).

## 9. Reference Direction

[To be designed] — 3–5 references (games, films, art styles or artists). For
each: the specific element to take from it, and what to avoid so the result
does not read as a copy.
