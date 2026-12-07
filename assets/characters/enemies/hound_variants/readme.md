# Hound variants · Scout, Bulwark, Arc and Gun

**Since 2026-10-26 these assets match the 120-pixel Elias:** the Hound is 65 pixels tall on a 1280×720 world canvas at node scale 1. Appearance and colors match the 10-15 approval at finer resolution.

All four variants share the Hound skeleton, with different attachments and shells based on concept B2 (`../design/concepts/concept_hound_variants_b2.png`). **Each currently has one idle frame approved by the lead programmer on 2026-10-15. Animation was pending at that review.**

## Idle drawing

| Variant | File | Height | Design details | Weak point |
|---|---|---|---|---|
| Scout Hound (scout) | `godot/sprites/enemy_hound_scout_idle.png` | 65 px (1.0× Hound) | Fastest variant, unarmored with an exposed chassis, thin legs and a smoke canister on the back | Entire body, shatters in one hit |
| Bulwark Hound (bulwark) | `godot/sprites/enemy_hound_bulwark_idle.png` | 89 px (1.37×) | Armored blocker with amber-black warning stripes on the frontal shield and thick shoulder plating. Shield bash knocks targets back. **Frontal attacks have no effect** | Rear heat exchanger with three amber vent slits, the only vulnerable part |
| Arc Hound (arc) | `godot/sprites/enemy_hound_arc_idle.png` | 68 px (1.05×, coils above ears) | Two rear copper coils arc white to amber without blue. Hits stun; death leaves a 5 s arc field | Pending |
| Gun Hound (gun) | `godot/sprites/enemy_hound_gun_idle.png` | 65 px (1.0×) | **Ranged only.** Back-mounted launcher with one forward barrel and striped rear drum. Plants its feet and fires a burst | Reload gap after each burst |

**Animations for the four variants (2026-10-27) are in [`../scout/`](../scout/readme.md), [`../bulwark/`](../bulwark/readme.md), [`../arc/`](../arc/readme.md) and [`../gun/`](../gun/readme.md).** The idle frames here remain the source. Each animation directory's `rebuild_*.sh` reads `source/out_cands/`.

## Combat rules

The lead programmer revised the Gun and Bulwark designs on 2026-10-15.

**Gun Hound: ranged only**
- Ranged attacks only. **No pounce, charge or contact attack of any kind.**
- Maintains distance. As Elias approaches it backs into firing range instead of advancing.
- The reload gap after each burst is its weak point.

**Bulwark Hound: frontal immunity**
- **Frontal attacks have no effect:** melee, push and pulse all fail. Push neither moves nor staggers it.
- Only the rear heat exchanger is vulnerable. Its slow turn gives time to get behind.
- Ways to get behind it:
  - Jump over it if the room has enough headroom.
  - Cross on a platform above it.
  - **Switch layers to bypass it:** it exists only in Present. Enter Memory, walk past its position and switch back at a valid point behind it.
- Later levels can use a puzzle to trigger a lethal room trap, avoiding a direct fight.

Each variant in `godot/manifest.json` has `role`, `attack`, `weak_point` and `rules` fields containing these rules.

`godot/manifest.json` also records frame size, pivot (intersection of the paw centerline with the ground), height ratio, color count and weak point for each variant. Like the Hound, they face left on a 1280×720 world canvas at node scale 1 with Nearest filtering.

## Preview

`design/previews/` contains:
- `variants_lineup_vs_elias.png`: line up with Elias and the Hound at game scale.
- `variants_idle_x4.png`: enlarged 4×.
- `variants_silhouette_test.png`: solid black silhouettes. Art bible section 3 requires each enemy to be recognizable by silhouette alone. **The Scout resembles the base Hound most closely.** Its thinner body and rear canister distinguish it. Enlarge the canister later if it is hard to identify in game.

## Production method

See `source/readme.md`.
