# Defensive actions v0.4

Continue polishing character actions and interactions per user direction, with modeling and music deferred. This bounded addition implements the existing design's fixed dodge and defensive push vocabulary inside the current player and maintenance encounter.

## Rules

- Ground dodge: Shift, 520px/s for 0.22s, protection for the first 0.12s, 0.8s cooldown. Lock initial input direction; preserve collision and gravity. No air dash. Can cancel basic attack recovery from 0.20s, cannot cancel startup. Walls and living units stop dodge and its protection; falling beyond the level remains fatal.
- Defensive push: K, 0.32s duration, hit window 0.10–0.18s, cooldown 0.9s. No direct damage, once per target, same 82px range/current-layer/LOS checks as melee. Applies 0.3s stagger and collision-resolved displacement; pushes may knock a unit off a ledge.
- Mutual exclusion with hurt, ordinary attacks and interactions. Priority: successful interaction > switch > dodge > push > attack. Held keys do not repeat and brief taps are retained.
- Valid switch preserves dodge velocity/direction/protection/cooldown, but cancels an offensive push with cooldown retained. Pausing freezes timers; recovery resets transient states. New actions use existing input suppression on modal resume/recovery.
- HUD cooldowns, compact controls, pause help and placeholder procedural action poses provide immediate feedback without new model/music assets.

## Verification

RED on v0.3: 10 of 14 initial checks failed for absent actions. Feature checks then exercised state transition APIs. A wall-test failure was diagnosed as a frozen fixture retaining patrol velocity (-50,0), with hurt_time still zero; corrected to assert unchanged velocity rather than assume zero. All 51 defense checks now pass, including quick taps, cooldown, early/late dodge protection, collision, gravity, combination priority, switch/pause/recovery, knockback, fall defeat and reset.

Full regression: 88 baseline + 38 action + 39 combat + 51 defense = 216 checks. Native OpenGL captures verify push/dodge cues, cooldown text and pause help. The compiled Windows EXE receives real K/Shift events and verifies both new actions before completing the existing opening route with full health, exit code 0 and empty stderr.

## Independent review and release

No Critical, Important or confirmed Minor defects. Added suggested cross-checks: living-unit collision ends dodge/protection, switching preserves remaining protection, real enemy strike overlaps protection, and pausing before/after push impact retains one impulse per target. The real strike fixture initially evaded range entirely; delayed dodge by one physics frame so the check now confirms a consumed enemy strike with unchanged health.

Subjective tuning and deferred models/music remain playtest/art work. Native captures and the compiled executable were independently verified by the implementer. Release v0.4 is packaged separately under the original project builds directory, retaining earlier packages; copied executable SHA256 and ZIP CRC are verified.
