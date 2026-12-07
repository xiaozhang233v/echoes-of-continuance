# Humanoid elites · Handler, Lineman and Isolation Orderly

**Since 2026-10-26 these assets match the 120-pixel Elias** on a 1280×720 world canvas at node scale 1. Appearance, color and relative heights match the 10-15 approval at finer pixel resolution.

Based on concept C2 (`../design/concepts/concept_elites_c2.png`). None has a face: each has a single horizontal amber visor slit. **Each elite currently has one idle drawing. The lead programmer approved appearance and height on 2026-10-15. Animation is pending.**

## Idle drawing

| Elite | Investigation route | File | Height | Appearance |
|---|---|---|---|---|
| Handler (handler) | Security route | `godot/sprites/enemy_handler_idle.png` | 133 px (1.12× Elias) | Tall, upright security chassis with olive gunmetal plating and a ragged armored skirt. A rear antenna carries an amber beacon. The hand holds an amber-tipped signal baton |
| Lineman (lineman) | Power route | `godot/sprites/enemy_lineman_idle.png` | 129 px (1.08×) | Broad and hunched in faded ochre work paint. The small head sits between massive shoulders. An oversized hydraulic pincer hangs low in front. A copper spool on the back trails cable along the ground |
| Isolation Orderly (orderly) | Medical route | `godot/sprites/enemy_orderly_idle.png` | 131 px (1.10×) | Unnervingly thin and bent over, with yellow-stained, cracked gray-beige ceramic plates and hanging rags. Head droops forward, a disinfectant tank sits on its back and a downward nozzle replaces one forearm |

**Height rule** (lead programmer, 2026-10-15): elites should be close to the protagonist in height. They may be slightly taller but must not tower over him. The generated elites were 1.28–1.39×. Using `height_vs_elias` in `source/elite_picks.json`, they are now 1.08–1.13×. The Lineman is close to Elias in height and its broad build conveys weight.

`godot/manifest.json` records frame size, pivot (ground intersection at the midpoint between the feet), relative height, color count, investigation route and the combat rules below for each elite. The fields are `role`, `attack`, `weak_point` and `rules`, with common rules in `shared_rules`. Art faces left on a 1280×720 world canvas at node scale 1 with Nearest filtering.

## Combat rules (approved by the lead programmer 2026-10-15)

The enemy GDD will set exact weak-point hit counts, durations, mist lifetime and cable length.

**Shared rules**
- Each elite appears only on its own investigation route as that route's signature encounter.
- A fixed number of weak-point hits kills the elite, rather than a large health pool.
- Like all moving Present-layer enemies, they appear only before the player enters the middle core.

**Handler (security route): pack command**
- **Appearance:** always accompanied by 2–3 hounds.
- **Direct attack:** a close-range baton blow with an obvious windup.
- **Command:** while the rear beacon is lit, hounds attack in turn. One feints from the front while others flank from either side or from platforms above. Pounces are staggered.
- **Tell:** raising the baton and flashing the beacon signals the next hound to pounce.
- **Weak point:** the rear signal antenna protrudes above the head. Hit it from range with a pulse, circle behind or plunge from above.
- **Optional antenna break:** breaking it removes coordination and the pack acts as independent ordinary Hounds. The Handler itself can always be hit, even with the antenna intact.

**Lineman (power route): heavy hitter**
- **Movement:** very slow, with long, readable tells before every attack.
- **Grab:** the hydraulic pincer grabs the player. Push with K to escape, as with a Hound pin.
- **Ground slam:** a shockwave travels along the ground. Jump over it.
- **Weak point:** the rear cable spool. Move behind it to strike or double-jump and plunge onto its back.
- **Tether:** the rear cable plugs into a wall outlet, limiting its range to the cable length. Cut the circuit in the power-route puzzle to shut it down without a direct fight.

**Isolation Orderly (medical route): area denial**
- **Movement:** follows a fixed routine and blocks routes with disinfectant mist without chasing the player.
- **Disinfectant mist:** lingers for several seconds and damages anyone standing in it.
- **Attack only during gaps in the routine:** at all other times it resists attacks.
  - **Opening:** changing the tank, for example, exposes the rear canister as a weak point.
  - **Discovery:** visit the Memory layer first and watch the intact unit complete its routine. This implements the design document's "routine observation" puzzle.

## Color rules

Along with the shared requirements of amber-only lights and no faces, humanoid elites have three further rules:

- **Glow must come from actual lights.** Only small amber patches or amber with a white-hot core count, such as visor slits, beacons and indicators. Large bright yellow areas are paint.
- **Paint is faded.** Cap the Lineman work paint saturation at 0.55 to distinguish it from amber lights.
- **No bone white.** Keep light colors below brightness 0.78. The art bible reserves bone white for Elias, so the Orderly ceramics and rags are gray-beige.

## Preview

`design/previews/` contains:
- `elites_lineup_vs_elias.png`: same screen as Elias and the Hound at game scale.
- `elites_idle_x4.png`: 4× enlargement.
- `elites_silhouette_test.png`: solid black silhouettes. All three elites, Elias and the Hound are distinguishable.

## Production method

See `source/readme.md`.
