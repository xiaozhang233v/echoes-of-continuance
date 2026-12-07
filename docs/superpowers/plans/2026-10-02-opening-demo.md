# Echoes of Continuance opening demo implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

> **Execution update 2026-10-02:** User approved implementation and explicitly made the calendar flexible. M1/M2 implementation is now in `game/`; see `docs/demo-playtest.md` for verified results. Original dated rows below are historical planning estimates, not commitments. M3 requires playtest feedback.

**Goal:** First deliver a standalone opening demo from awakening to leaving the research facility. After validating gameplay, expand it into a 30–45-minute playable opening chapter.

**Architecture:** One Godot 2D project, one opening map and one player node shared across layers. Present and Memory share coordinates but each stores terrain and interactables. The switch manager checks destination collisions and switches atomically. The player owns health, facing and velocity. Checkpoints save only recoverable stable progress, excluding intermediate combat frames.

**Tech Stack:** Godot 4, GDScript, native Godot 2D nodes and signals, Compatibility renderer and Git. Validate Windows desktop first. Use the same verified stable Godot 4 version and lock the exact version in the Task 1 run record. No third-party plugins or test frameworks installed by default.

**Spec:** [English design baseline](../specs/2026-09-21-echoes-of-continuance-design.md), especially sections 5, 7.1, 7.2, 15 and 19.7. See root `Echoes_of_Continuance_Proposal.docx` for course scope. On 2026-10-02 the user confirmed delivery of a runnable opening demo before expansion to 30–45 minutes.

**Status:** Approved for execution on 2026-10-02. M1/M2 short playable implementation and Windows package are available; see game/README.md and docs/demo-playtest.md. The user explicitly made the calendar flexible. M3 expansion and first-player evaluation remain pending.

## Global Constraints

- Product and in-game copy are English-first. Production notes were written in Chinese. Centralize in-game text in data files for later localization.
- The full game's 10–15 hours is a long-term design target, outside the first demo's acceptance criteria.
- Use common coordinates and switch the whole body. Preserve position, facing, momentum and health with a single player instance.
- Refuse occupied destinations without damaging or moving the character. Briefly show the local obstruction outline without revealing the whole hidden room.
- Recheck the destination on every request. Also check acquisition, data availability, cooldown and area permission.
- Retain provisional design values of a one-second switch cooldown and roughly 0.2-second visual transition. Cooldown consumes no resource.
- The opening is in the outer-core research ruins. No ARGUS pursuit, active help, voice or dialogue messages here.
- The Echo Anchor is a discarded prototype. Its anomalous switching grants no founder permissions. Memory is not a past that can be altered.
- The course demo includes movement, jumping, collisions, idle/move/jump animation, three-hit combo and hit detection, proximity interactions, one two-layer puzzle, HUD, saved progress and failure recovery.
- Start with placeholder art and fixed abilities/stats. Exclude levels, gear progression, inventory and a full-game quest framework.
- Record actual team contributions. Claim no assignments or completions in advance.

## Review Focus

1. Switch while grounded, next to a wall, under a low ceiling, in midair or near a moving object. Valid switches are stable. Invalid switches cause no damage or displacement. Verify in Task 2.
2. Duplicate requests in one physics frame, or requests during cooldown, death or loading: accept a valid change only once and match feedback to state. Verify in Tasks 2 and 5.
3. Overlapping attack areas, contact with the same enemy over multiple frames and switching mid-combo: one hit per target per step, with no old-layer attack remaining. Verify in Task 4.
4. Save missing, corrupt, unsupported version or unwritable path: recover safely to New Game or last valid state, explain a save failure and avoid crashing. Verify in Task 5.
5. Death mid-puzzle, restart after saving, loss of window focus or held interact: no duplicate rewards, passage through doors or softlocks. Verify in Tasks 3, 5 and 6.

## Opening scope and milestones

**M1 core graybox:** Wake room → move and jump → pick up prototype → first switch → use the other layer's intact passage around the collapse → return at valid coordinates. Prove switching rules first, with interim art allowed.

**M2 first complete demo:** Extend M1 with nearby read/switch interactions, three-hit combo, a damaged maintenance unit, health/HUD, checkpoints and exit. Suggested internal first-completion target is 5–10 minutes. This production target is provisional, distinct from the later 30–45-minute target.

**M3 opening expansion:** After M2 validation add a behavior-model observation puzzle, more spatial combinations, pacing/audio, distant city and nearby settlement, and the exit toward the three investigation threads. Tune to 30–45 minutes through real first-time play. Actual investigation threads, full settlement and endgame are outside this implementation plan. Write M3 level tasks after M2 feedback instead of guessing a room count or padding time with repetition.

**Course submission:** Playable build, GitHub source, short project documentation, real contribution record and slides/demo route for a 3–5-minute presentation. Implement the game first. GitHub publication and slide production follow at delivery.

## Two-month schedule

Start 2026-10-02 and target first delivery on 2026-12-02. Deliver a playable short version, then extend it. Preserve the presentation requirements while expanding playtime.

| Dates | Milestone | Verifiable result |
|---|---|---|
| Oct 2–8 | Task 1, align engine version and collaboration | Wake room with movement, jumping and collision |
| Oct 9–15 | Task 2, finish M1 | Prototype pickup, valid/invalid switches, momentum and health preserved, cross-layer traversal |
| Oct 16–22 | Tasks 3–4 | One solvable puzzle, interaction prompts, three attack animations and actual hits |
| Oct 23–29 | Task 5, first completable M2 | Complete short route, HUD, checkpoint, restart after saving |
| Oct 30–Nov 5 | External M2 tests, define M3 level tasks | Clarify rules at sticking points, select observation puzzle and expanded route |
| Nov 6–12 | M3 content expansion | Add behavior-model observation, spatial combinations and city/settlement views. Measure actual playtime |
| Nov 13–19 | Content freeze and difficulty/readability fixes | Target 30–45 minutes on first play, no blocking core regressions |
| Nov 20–26 | Task 6, package and course materials | Standalone build, project note, contribution record and draft 3–5-minute presentation |
| Nov 27–Dec 2 | Buffer and rehearsal | Fix remaining issues, rerun final build regressions and finish submission checks |

**Schedule trade-off:** If M2 still cannot be completed on Oct 29, cut M3 rooms, decoration and staging first. Preserve the three-hit combo, switch validation, one solvable puzzle and save recovery. The 30–45-minute expansion target requires play evidence. Estimates alone cannot establish it. Team weekly availability and mandatory course grading criteria remain unverified, so this schedule is not a verified capacity commitment.

## File responsibilities

Put all game files under `game/` and retain the existing design and Word proposal.

| File | Responsibility |
|---|---|
| `game/project.godot`, `game/.gitignore` | Entry point, input, window and rendering config. Ignore Godot caches and exports |
| `game/player/player.tscn`, `player.gd` | Single player, movement/facing/health/attack and native animation nodes |
| `game/opening/opening.tscn`, `opening.gd` | Dual-layer opening map, spawn point, progression flags and switch validation/feedback |
| `game/opening/interactable.gd` | Common nearby interaction entry point. Type and stable ID distinguish device, logs, switches and exit |
| `game/opening/maintenance_unit.tscn`, `maintenance_unit.gd` | Fixed-stat maintenance unit, hurt and contact threat |
| `game/ui/hud.tscn`, `hud.gd` | Health, current layer, cooldown, interaction prompts, reading and pause UI |
| `game/data/text.csv` | Translation keys and English text for prompts and logs |
| `game/save_game.gd` | Versioned checkpoint reads/writes and save validation |
| `game/tests/run_checks.gd` | Native headless regression entry without third-party framework |
| `game/README.md`, `docs/demo-playtest.md` | Exact launch/export steps, version record, manual playtest findings and known issues |

## Task 1: Playable wake room

**Files:** Create `game/project.godot`, `game/.gitignore`, `game/player/player.tscn`, `game/player/player.gd`, `game/opening/opening.tscn`, `game/opening/opening.gd`, `game/tests/run_checks.gd`, `game/README.md`.

**Interfaces:** `class_name EchoPlayer extends CharacterBody2D`, `health: int`, `facing: int` (-1 or 1), inherited `velocity: Vector2`, `take_damage(amount: int) -> void`, `signal health_changed(value: int)`, `signal died`. `class_name Opening extends Node2D` holds references to the player and two world nodes with a shared origin.

- [ ] Locate Godot and run `--version` to lock one version for all four members. If no engine is available, state the installation/path requirement. Static checks do not validate runtime.
- [ ] Create native SceneTree check entry. `test_player_movement` asserts increasing x on right input, stopping on release, leaving ground when jumping, wall blocking, no penetration on landing and rejection of a second airborne jump. Run first and record expected failures.
- [ ] Implement movement and room. Provisional inputs: A/D or arrows move, Space jumps, E interacts, Q switches, J attacks, Esc pauses. Use InputMap for each action. Export tuning variables such as speed and jump. In the run record distinguish provisional values from locked design.
- [ ] Add placeholder idle, movement and jump animation states and a follow camera. Teach controls through graphics and text. The medical wake label must avoid revealing the full identity early.
- [ ] Run `& $godotExe --headless --path game --editor --import --quit` and `& $godotExe --headless --path game --script res://tests/run_checks.gd`. Both exit with 0 and checks print `ALL CHECKS PASSED`. Use the full executable path found above for `$godotExe`.
- [ ] Play movement, jump and camera in the editor. Record results and commit this task's actual files.

## Task 2: Safe two-layer switching (M1 core)

**Files:** Modify `game/opening/opening.gd`, `game/opening/opening.tscn`, `game/player/player.gd`, `game/tests/run_checks.gd`; Create `game/data/text.csv`.

**Interfaces:** Add `enum Layer { PRESENT, MEMORY }`, `current_layer: Layer`, `anchor_acquired: bool`, `try_switch_layer() -> bool`, `signal layer_changed(layer: int)` and `signal switch_rejected(reason: StringName)` to Opening. Process requests in physics frames. Collision queries use the player's actual shape and transform and the destination mask, excluding the player.

- [ ] `test_switch_preserves_state` asserts equal position, velocity, health and facing before/after success and a player count of 1. `test_switch_denied` covers missing device, cooldown, missing data, permission, target wall and low ceiling, asserting unchanged state. Record failures first.
- [ ] Build Present/Memory terrain collision layers. Both remain queryable and the player collides only with the active layer. Change current layer visibility, player collision mask and active interaction/damage filters without rebuilding the player.
- [ ] Add switching after pickup, one-second cooldown and local blockage feedback. Preserve motion completely. Short visual effects must not freeze physics or mask damage.
- [ ] In `test_dynamic_destination`, move the obstacle before requesting a switch and verify fresh geometry is used. `test_repeated_switch_request` confirms one switch for duplicate same-frame requests. Cover grounded, moving and airborne switches and refusal during death.
- [ ] Run native regressions and manually complete "acquire device → enter Memory → cross the Present collapse → find clear space and return". Button interaction can handle pickup now. Task 3 completes generic prompts.
- [ ] Record provisional switch feel and findings and commit this task's files. M1 is now independently playable.

## Task 3: Interactions and one dual-layer puzzle

**Files:** Create `game/opening/interactable.gd`, `game/ui/hud.tscn`, `game/ui/hud.gd`. Modify opening, text.csv and run_checks.gd.

**Interfaces:** `class_name OpeningInteractable extends Area2D`, `interaction_id: StringName`, `layer_id: int`, `prompt_key: StringName`, `interact(player: EchoPlayer) -> bool`. Add `progress: Dictionary` to Opening holding only boolean `anchor_acquired`, `log_read`, `local_power_restored` and `exit_opened`, keeping the device state synchronized. HUD `set_status(health: int, layer: int, cooldown_ratio: float) -> void` and `show_message(key: StringName) -> void` handle display only.

- [ ] `test_interaction_scope` asserts no repeated trigger when out of range, in wrong layer or holding a button. Select only the nearest overlapping target, breaking ties by stable ID. `test_puzzle_reentry` asserts repeated switches/room entry preserve progress. Record failures first.
- [ ] Connect device, short log, local circuit switch and exit to common E interaction. Show prompts only in valid range and layer.
- [ ] Design one puzzle: "take the intact Memory passage around the collapse → return to Present → operate the surviving local circuit → open the exit". Save mechanism states separately per layer. Memory actions never rewrite history.
- [ ] Connect health, layer name, cooldown and interaction prompts. Hide debug numbers by default. Freeze world and game input during log reading/pause. Closing must not replay queued input.
- [ ] Run regressions and manually finish by normal route, reverse exploration and repeated actions. Record and commit.

## Task 4: Three-hit combo and short encounter

**Files:** Create `game/opening/maintenance_unit.tscn`, `game/opening/maintenance_unit.gd`. Modify player, opening, hud, text.csv and run_checks.gd.

**Interfaces:** Add `request_attack() -> void` and `combo_step: int` (0 idle, 1–3 attacking) to EchoPlayer. Maintenance unit provides `take_damage(amount: int) -> void`. Each step has its own hit set. Disable the damage area on leaving the active window.

- [ ] `test_combo_sequence` verifies window-based progression 1→2→3→0, returning to hit one on timeout and preventing infinite extension. `test_hit_once_per_step` verifies repeated overlapping frames damage a target only once while a second target can still be hit. Record initial failures.
- [ ] Use native animation for three actions and their hit windows with fixed damage per step. Even placeholder art must distinguish the three. When death, recovery or switching cancels an attack, disable hit areas and clear queued input. No combo continuation between layers.
- [ ] Add a short encounter with one damaged maintenance unit as an independent malfunction. Avoid implying ARGUS pursuit. Brief post-hit invulnerability prevents damage every frame. Feedback uses shapes/actions as well as color.
- [ ] `test_layer_damage_filter` covers no wrong-layer damage, no old-layer hits on the switch frame, unchanged health on switching after damage, and death firing only once. Run full regressions.
- [ ] Manually check animation/hit timing, fighting or avoiding the encounter, and readability of hurt and switching effects. Record and commit.

## Task 5: Checkpoints, saved progress and failure recovery

**Files:** Create `game/save_game.gd`. Modify opening, player, hud, text.csv and run_checks.gd.

**Interfaces:** `class_name SaveGame extends RefCounted`, `static write_checkpoint(data: Dictionary, path: String = "user://checkpoint.json") -> Error`, `static read_checkpoint(path: String = "user://checkpoint.json") -> Dictionary`. Schema v1 saves only `version`, a predefined `checkpoint_id` and allowlisted boolean flags from Task 3. Map safe position/layer by checkpoint ID. Reject arbitrary node/resource paths in saves.

- [ ] `test_save_roundtrip` verifies device/log/circuit/exit progress. `test_bad_save` covers absent file, invalid JSON, wrong types, unknown checkpoint_id/version and unwritable path, returning recoverable failure. Record initial failures.
- [ ] Add three recovery points: wake-up, safe footing after acquiring device, and before exit. Write current safe checkpoint on main flag changes. Write a temporary file first, replace old save only on success, and retain old save with feedback on failure.
- [ ] Death restores a safe Present checkpoint with default full health, zero velocity and no combo/transient damage state. Retain device and puzzle progress. This applies only to checkpoint recovery. Normal layer switches never heal or reset velocity.
- [ ] Provide New Game / Continue. New Game explicitly resets progress. Load flags and doors before placing the player to ensure a safe destination. Reset enemies and temporary mechanisms to checkpoint initial state.
- [ ] `test_recovery_matrix` covers before/after device, before/after puzzle, hurt and death in both layers, and quitting/reopening after saving. Each route can still reach the exit. Use a separate test save name to avoid overwriting player saves.
- [ ] Run regressions and play through death, load, pause and focus loss. Record and commit. M2 now has its full feature set.

## Task 6: Playtesting and desktop delivery

**Files:** Create `docs/demo-playtest.md` and update `game/README.md`. Once the actual Godot version is agreed, create presets in that version and export to ignored `builds/`.

**Interfaces:** Use the entry point and regression commands above. Launch the build from the main scene with real save behavior independent of the editor.

- [ ] Include all automated checks in one entry point with explicit exit codes. Any assertion failure exits 1. Print success only if all pass.
- [ ] Run import, regressions and a real-window playthrough. Record Godot version, Git commit, environment, steps, expected/actual results, issues and retests. Syntax checks alone cannot establish playability.
- [ ] Launch the Windows export independently of the editor. Check main route, combo, invalid switch, death, restart after saving and successful exit.
- [ ] README covers controls, launch, exact engine version, check commands, export, known limitations and asset provenance. Record actual team contributions.
- [ ] Prepare a repeatable 3–5-minute presentation route: controls → valid/invalid switching → cross-layer puzzle → three-hit combo → checkpoint recovery. Slides and GitHub submission are future course delivery work.
- [ ] Ask first-time players to try the level and record completion times, misunderstandings and sticking points. Use feedback to determine M3 expansion. Write its implementation plan only after M2 acceptance.

## Team collaboration

Four work packages can be assigned to Jiahui (Xavier) Lyu, Xingjian (Peter) Zhang, Kai (Ken) Chen and Maoyuan (Thomas) Xu, with owners to be chosen by the team: (1) player/combat, (2) switching/state, (3) level/interactions/visuals and (4) HUD/save/testing/delivery. Tasks 1–2 fix shared interfaces first. Then edit individually owned scenes separately and have one person integrate the shared map to reduce `.tscn` conflicts. Merge a runnable build weekly and record actual contributions.

## Technical basis and pre-work information

References for native Godot nodes and file APIs: [2D movement](https://docs.godotengine.org/en/stable/tutorials/2d/2d_movement.html), [PhysicsDirectSpaceState2D](https://docs.godotengine.org/en/4.5/classes/class_physicsdirectspacestate2d.html), [runtime saving](https://docs.godotengine.org/en/stable/tutorials/io/runtime_file_loading_and_saving.html). Verify collision query signatures in the selected Godot 4 version. The documentation version does not lock the project version.

Godot was not found in PATH or the common installation/download directories checked. It might still be installed locally. Continue locating it in Task 1 or obtain an executable path from the user. The schedule incorporates the user's two-month period and targets 2026-12-02, without changing core switching rules.

Review the first demo's flow, M1/M2/M3 boundaries, provisional controls, checkpoint recovery rules and whether to execute in the current session. This plan does not establish implementation or test completion.

