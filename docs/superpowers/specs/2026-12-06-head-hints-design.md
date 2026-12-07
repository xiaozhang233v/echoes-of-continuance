# Head hints, machine prompts and a static R7 past layer — Design

Date: 2026-12-06 · Branch: `feat/r1-depth` (worktree `.scratch/new-demo`) · Status: awaiting approval

## 1. Intent

Players currently search three places for hints: short messages at the top, tutorial hints and `[E]` prompts at the bottom. Short messages disappear after a few seconds, sometimes before they can be read.
The lead requested the following conventions familiar from game tutorials:

- Show tutorials and messages **above the character's head**, following the player. **Wait until the player performs the corresponding action to dismiss them**, without a timeout.
- Show interaction prompts **directly above the machine** only when nearby. **Highlight** the machine E would currently activate.
- On entering puzzle rooms R4, R5 and R7, show a head hint that "the past may hold the answer". **Dismiss on switching to the past.**
- Remove all machine animations in R7's past. Its bridge can currently rise independently, leading to a raised bridge the player cannot cross.

## 2. Goals, exclusions and failure cases

**Goals**
- One head-hint slot. Display at most one at a time. A new hint replaces the old one. Each has its own dismissal condition (§4).
- Draw the machine prompt above the focused machine and highlight it.
- Delete the 10 hints listed in §4.3.
- Make the R7 past static (§5).

**Exclusions**
- No queue, history or settings toggle.
- Leave the opening level (`game/opening/`, `game/ui/hud.gd`) alone. The main scene is `slice/vertical_slice.tscn`.
- Keep the R6 refuse hatch operable in both worlds.
- Add no localization languages. Text remains English only.
- Leave reading cards (`open_card`), death fade and ending screen unchanged.

**Failure cases** (unacceptable even when technically functional)
- Hints time out before the player acts.
- Switch blackout, past/present visibility or world filters hide or tint head hints.
- Highlighting replaces the original machine material, changing the prop's appearance.
- Old prompt slots remain at the top or bottom.

## 3. Approach

**Selected approach: draw on the HUD layer and position from world coordinates.**
Each frame `SliceHud` uses `get_viewport().get_canvas_transform()` to convert the top of the character and machine from world to HUD canvas coordinates before drawing. Use `Color(1, 1, 1, 0.6)` for head hints and `Color(1, 1, 1, 0.85)` for machine prompts. Use the existing HUD font at size 16 for both, without a backing.
This maintains crisp pixels regardless of past/present visibility groups, switch blackout and world shaders.

**Rejected: attach Label nodes in the world.** Following the player would be simple, but groups, `z_index` and switch effects would all require individual workarounds.

**Highlighting (author's decision)**
- For an associated `Sprite2D`, overlay a child sprite with the same texture and an outline-only shader. Use a cyan `#3fe0f5` outline one art pixel wide, pulsing opacity between 0.55–1.0 at about 1.2 Hz. Keep the original sprite material.
- For associated nodes other than `Sprite2D` (R7 `LockingPin` and `ChalkInstructionBoard`), pulse `modulate` between white and pale cyan `Color(0.8, 1.15, 1.2)` at the same frequency.
- Highlight only the focused machine (`SliceWorld._focus`). When it has art in both worlds, highlight only currently visible art.

## 4. Hint inventory

### 4.1 Head hints

Center horizontally at the character's `global_position.y - body_size.y / 2` and another 36 px upward.
If a head hint overlaps a machine prompt, draw both in place without avoidance (lead decision).
Fade in and out over 0.15 s each (author's decision). Text does not scale or move during the fade.

| ID | Room | Text (existing English unless indicated) | When shown | When dismissed |
|---|---|---|---|---|
| `move` | R1 | `A / D  move     Space  jump` | At end of wake-up when control becomes available (existing trigger) | Player moves a cumulative ≥ 120 px horizontally while controllable **and** jumps once, or `slide` replaces it |
| `slide` | R1 | `R1_SLIDE_HINT` | Cable contact knocks player back (existing trigger) | Player slides once (`body_low` true) or player x passes the cable's right edge |
| `pin` | R2 | `R2_PIN_HINT` | Hound enters `pin` (existing trigger) | Hound leaves `pin` |
| `switch` | R3 | `Q  switch layer` | On acquiring Echo Anchor (existing trigger) | First successful switch (`layer_changed`) |
| `creak` | R4 | `The platform shifts under him…` | Platform starts shaking (existing trigger) | Platform collapses (`collapsed`) or player leaves platform x range `PLATFORM` |
| `past` | R4, R5, R7 | New key `PAST_HINT`: `The past may hold the answer` | Enter room in Present with this room's hint still incomplete | Switch to the past in the room. Mark complete so re-entry does not show it. Reset on restarting (reloading) the slice. Entering already in the past marks it complete immediately |
| `r7_result` | R7 | Result of Present power, diverter and pin operations (existing `message` logic) | Each operation on these three mechanisms in Present | Next operation replaces it, or the player moves more than 200 px from its initial position, or leaves R7 |

Shared rules:
- Clear a room's head hint when leaving it, except `move` and `slide`, which are already gone or cleared by R1's end.
- Clear head hints on player death and respawn. Show `past` again if it remains incomplete in the respawn room.
- Hide head hints and machine prompts while a reading card is open. Resume display on closing.

### 4.2 Machine prompts

- Position above the focused mechanism. For associated art, use 10 px above the bounding box of all visible linked pieces. Without art, use 40 px above `SliceInteractable.global_position`. Center horizontally.
- Retain current text `"[ E ]  " + prompt`. It disappears out of range under existing `_focus` rules.
- Remove the old bottom-of-screen slot.

Link the following art by adding a list to `SliceInteractable` and populating it during room construction:

| Room | Machine ID | Associated art |
|---|---|---|
| R1 | `pod_label` | Pod body art bearing the medical label (if there is no separate label art, leave unlinked and use the default position) |
| R3 | `anchor` | Echo Anchor workbench `bench` |
| R5 | `breaker_a`…`breaker_d` | Both on/off images for this Present breaker |
| R5 | `main_lever` | Both up/down images for the Present lever |
| R5 | `replay` | Wall terminal `prop_terminal_wall_b` |
| R6 | `hatch_lever` | Lever `prop_lever_up_a` |
| R7 | `power`, `distributor` | The two corresponding Present `controls` images |
| R7 | `pin` | Present pin `controls["pin"]` |
| R7 | `instructions` | Past instruction board |

### 4.3 Removed hints

Remove the calls and their corresponding keys from `data/text.csv`:

1. R2 `R2_POUNCE_HINT` (when it telegraphs, back away or jump clear…)
2. R2 `R2_OVERLOAD_HINT` (it's overloading, back off)
3. R3 `R3_BLOCKED_HINT` (blocked here, move a few steps to clear space)
4. R5 `R5_POWER_RESTORED` (service passage powered)
5. R5 `R5_LEVER_TRIPPED` (main lever tripped, panel resetting)
6. R5 `R5_BREAKER_TRIPPED` (breaker X tripped, panel resetting)
7. R6 `R6_REAR_SUCCESS` (rear vent hit)
8. R6 `R6_TRAP_SUCCESS` (trap worked)
9. R7 `R7_LANDING_SWITCH` (operate this world's selector and pin here)
10. R7 `R7_EXIT_SWITCH` (this world's gate requires the locking pin)

Keep associated sparks, shake and status lights. Remove trigger areas whose sole purpose was these hints (the R7 landing and exit hint triggers). Retain the `r7_f2` checkpoint trigger, removing only its hint.

## 5. Static R7 past

- Past power, diverter and pin are scenery. Set the three `interactable` `layers` from 3 to 1 (usable only in Present).
- Remove past operation logic: `_operate_memory`, `memory_power_on` / `memory_to_bridge` / `memory_latched`, past pin animation and past power-line pulses. Fix art at initial state: power lever "off", diverter "bridge", pin withdrawn. Past wires stay dark.
- Fix the past bridge at the bottom (`Vector2(BRIDGE.x, F1)`), stationary with its collision.
- Keep the past exit gate closed and stationary.
- Keep west and east stairs (past only) and the board readable only in the past.
- Keep the full Present mechanism sequence (power → diverter → raise bridge → pin → divert to gate).

## 6. Interfaces (author's decisions for implementation reference)

- `SliceHud`: remove `hint`, `message`, `message_time`, `show_message()` and bottom `prompt` drawing. Add:
  - `show_head(id: StringName, text: String)`
  - `clear_head(id: StringName = &"")`: without ID clear all. With ID, clear only if it matches the current hint.
  - `head_id() -> StringName`, `head_text() -> String`: give tests access to the current hint.
  - `focus_prompt`: machine prompt text.
  - `focus_anchor: Vector2`: world anchor of the machine prompt.
  - HUD needs the player position. `SliceWorld` writes `head_anchor: Vector2` every frame.
- `SliceInteractable`: add `highlight_art: Array[CanvasItem]` and `set_highlighted(on: bool)`. Create outline sprites on first highlight.
- Have each room check its own dismissal conditions and call `clear_head`. No shared state machine between rooms.
- Add no singleton, manager or config. At most one new file: outline shader `game/core/shaders/interact_outline.gdshader`.

## 7. Acceptance

**New check `game/tests/head_hint_checks.gd` (headless)**
- For every entry in §4.1: after its trigger `head_id()` equals the expected ID. Wait over 10 seconds without meeting the dismissal condition and it remains. Meet the condition and it disappears.
- Show `past` on entering R4, R5 and R7, clear on switching to the past and do not show on re-entry. Entering already in the past never shows it.
- The head hint's canvas position is above the player (converted y less than the player's top, horizontal deviation ≤ 2 px) and follows movement.
- The prompt anchor is above the focused machine. On focus change highlight only the new target. On leaving remove the highlight.
- The 10 keys in §4.3 are absent from `text.csv` and have no code references.
- R7 past: `power`, `distributor` and `pin` cannot be used. After arbitrary operations and 10 seconds of waiting, positions of past bridge and gate stay fixed. The complete Present route remains solvable.

**Update existing checks**
- Update every check referencing `hud.hint`, `hud.message`, `show_message`, deleted keys or R7 past operations. List every changed assertion and its reason.
- Mainly `independent_world_checks`, `memory_machine_route`, `puzzle_feedback_checks`, `layer_state_checks`, `room_reset_checks`, `room_readability_checks`, `run_checks` and `moving_bridge_hitstop_checks`.
- Replace the part of `memory_machine_route` testing past operations with assertions that the past is stationary.
- Old screenshot scripts such as `capture_*` and `art_v02*_survey` only need to parse.

**Visual evidence** (windowed run, save to `production/qa/evidence/head-hints-2026-12/`)
- R1 movement hint
- R3 switching hint
- R5 `past` hint on entry
- R5 machine prompt and highlight on approaching main lever
- R7 Present operation result
- R7 stationary past bridge

## 8. Implementer decisions

Outline shader implementation and exact room-code locations for checking each dismissal condition.
