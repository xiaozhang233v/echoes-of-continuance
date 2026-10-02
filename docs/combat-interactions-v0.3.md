# Combat and input v0.3

User direction: continue polishing character actions and interactions; defer scene/character modeling and music. This is a bounded extension of the existing maintenance encounter and input flow. Existing toolset and save format remain unchanged.

## Implemented rules

- Replace instant contact damage with 0.35s windup, 0.12s strike, 0.65s recovery. Direction locks during windup; one hit maximum per strike. Detection reach is 78px, strike reach is 64px, vertical tolerance is 38px.
- Moving away, crossing behind, switching layer or hitting the unit can avoid/interrupt its attack. Walls block detection and damage. Pausing freezes the warning. Returning to the unit's layer starts a fresh warning.
- Patrol turns at an unsupported platform edge. Checkpoints reset direction and combat state.
- Native placeholder arm pose and warning marker communicate timing without new audiovisual assets. Enemy animation state is queryable.
- Capture brief key taps after GUI handling, consume at the next physics tick, preserve interaction > switch > attack priority, and clear pending events on pause/modal/recovery.

## Verification

Before implementation: 10 of 19 new behavior checks failed on v0.2, reproducing lost taps, immediate contact damage, repeated strike damage, interrupted-attack failure, wall damage and patrol falls. After implementation: all 30 combat/input checks pass, including actual keyboard event taps, real combo victory, record modal suppression, pause timing, evasion and layer return. Existing 38 action checks and 88 baseline checks pass; real-input opening route passes with full health. Total: 156 checks.

The capture script renders windup/strike/recovery in the game's own viewport for visual review. Final independent review and exported executable verification are recorded below after completion.

These tuning defaults need player feedback; automated checks establish behavior, not final combat feel. This remains the short opening core, not the full 30–45 minute chapter.
