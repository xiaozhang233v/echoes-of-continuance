# Pressure Bridge Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Re-audit the existing playable opening, then deliver the approved three-floor Pressure Bridge puzzle as an integrated playable extension.

**Architecture:** Retain the existing player, combat, HUD and input arbitration. One `opening/pressure_bridge.gd` owns the room's five controls, moving bridge/gate, geometry and simple explanatory drawing. Opening routes interactions and checkpoints to it; SaveGame validates and migrates the persistent four switch/latch fields. No generic puzzle framework.

**Tech Stack:** Existing Godot 4.7.2 / GDScript / native 2D physics, no new dependencies.

**Spec:** ../specs/2026-10-03-pressure-bridge-design.zh-CN.md (v0.4 after implementation, with physical-layout clarifications recorded below).

## Global Constraints

- Keep all existing actions and combat behavior; add no skills, enemies, timed challenges, inventory, music or modeled assets.
- Pressure = pump running AND A closed AND B open. Bridge = latch OR (pressure AND supply bridge). Gate = pressure AND supply gate.
- Exit checks physical supply/access, never a hidden latch/visited/read requirement.
- Memory controls cannot change Present; central partition and exit gate close every reachable bypass.
- Recovery returns to safe Present W0, keeps A/B/distribution/latch, stops pump. No reset required to escape any ordinary state.
- Tests never touch the real player save. Keep the existing untracked proposal untouched.

## Audit and physical-layout decisions

- Baseline: every GDScript, scene, config and CSV read; import passed; 88 + 38 + 45 + 51 = 222 checks plus real-input route passed.
- Independent baseline reviewer found no actionable defect and passed 10 additional physical menu/input checks.
- Stable-state graph cannot prove motion safety. Add real-physics race, occupied-target switch, moving-platform recovery and no-latch crossing checks.
- W0 contains the pump and branch controls. With the existing 1280x720 view, the full gate/bridge comparison is revealed at W1 rather than promised at the distant room entrance. Existing follow camera uses an ahead offset in the shaft; no action-triggered camera cut or extra observation control.
- Initial coordinates: W0 floor y610; W1/E1 floor y430; E2 floor y250. Bridge x4100..4420, y680 down / y430 up; V=(3990,400); east gate x4900. Full-height barriers and solid east foundation prevent upper/lower bypass.
- Bridge/gate move with native AnimatableBody2D. Gate stops on a player rather than crushing/embedding them. Exact speed and clearances are validated by route and abuse tests, not assumed from the state graph.
- Save v2 migrates v1 progress. An old completed opening resumes at the previous exit checkpoint with the new puzzle unsolved, so Continue reaches the new content.

## Review Focus

1. Rapid E plus Q or held E must not double-toggle a valve or replay after a modal.
2. Switching while a moving body reaches the destination must never embed the player.
3. Unlatched bridge descent, jumping, dodge and cross-layer movement must not bypass the latch.
4. Death/Continue/New game during mechanism motion must yield safe positions and consistent stored progress.
5. Legacy, malformed and unwritable saves must preserve the previous good save or fail safely.

### Task 1: Existing baseline and puzzle audit

**Files:** All current `game/` source, scenes/config; puzzle spec; this plan.
**Interfaces:** Confirms existing Opening interaction/physics/save contracts.

- [x] Read all source and run import plus all existing suites.
- [x] Independent baseline review.
- [x] Review stable puzzle rules and add motion/layout risks to Review Focus.
- [x] Keep final coverage and any found defects in `docs/pressure-bridge-v0.5.md`.

### Task 2: Mechanism rules and physical state

**Files:** Create `game/opening/pressure_bridge.gd`, `game/tests/pressure_checks.gd`; modify Opening factory/integration.
**Interfaces:** `setup(owner: Node2D) -> void`, `operate(id: StringName) -> StringName`, `has_pressure() -> bool`, `bridge_supported() -> bool`, `gate_supplied() -> bool`, `advance(delta: float) -> void`, `snapshot() -> Dictionary`, `restore_state(saved: Dictionary) -> void`.

- [x] RED: assert puzzle is present; table-driven literal fixtures assert leak/bypass/recirculation/distribution/latch behavior.
- [x] RED: early pin rejected, reached upper stop can latch, repeated pin idempotent, pump stop cannot undo latch.
- [x] Implement only the room-specific mechanisms, geometry and readable labels using existing controls.
- [x] GREEN: `pressure_checks.gd`; then original suites.

### Task 3: Persistence and interaction integration

**Files:** `opening/opening.gd`, `opening/interactable.gd`, `save_game.gd`, `data/text.csv`; tests in `pressure_checks.gd`.
**Interfaces:** Opening `pressure` node, `pressure` checkpoint, save v2 `pressure` dictionary with `a_open,b_open,to_bridge,latched` booleans; pump is transient.

- [x] RED: real E target/hold/priority/wrong-layer cases; physical gate access without an artificial latch condition.
- [x] RED: v2 roundtrip, v1 migration, malformed puzzle data, safe reset and failed write preserving prior data.
- [x] Wire existing nearest-target/line-of-sight/priority into A/B/P/V/L; contextual prompts retain actual target and state.
- [x] Persist progress and reset transient motion/input before gameplay resumes.
- [x] GREEN: new cases plus original save/recovery/action tests (update assertions only for intentional v2 migration).

### Task 4: Traversal, anti-bypass and presentation

**Files:** `game/verification.gd`, `game/tests/pressure_checks.gd`, `game/tests/capture_pressure.gd`, `opening/scenery.gd`.
**Interfaces:** Existing --verify-route now reaches the new final exit using only inputs; screenshot capture uses testing=true.

- [x] RED: extend the real-input playthrough into W0, west Memory stairs, raised bridge, east Memory stairs, pin, return to V and exit.
- [x] Check actual movement through all common landings; simulate jumps/dodge/switches toward closed cross-room boundaries and transient unlatched bridge.
- [x] Check moving-body target overlap, pause, death, retained latch and pump-off resume.
- [x] Render and inspect both layers and operating states; fix obscured or misleading clues.
- [x] GREEN: full suite and extended real-input route without teleporting or granting puzzle progress.

### Task 5: Delivery and independent review

**Files:** README, export version, `docs/pressure-bridge-v0.5.md`; ignored build output.
**Interfaces:** Windows release v0.5.0 with embedded pack, same controls.

- [x] Full final suite, import and whitespace checks; no script/runtime errors.
- [x] Commit verified work; fresh whole-change reviewer against base 8f79ed3. Reproduce/fix Important findings with regression tests.
- [x] Export a separate v0.5.0 Windows build; run its --verify-route and inspect screenshots.
- [x] Record real results and remaining human-playtest limits; keep branch/worktree for continued work.
