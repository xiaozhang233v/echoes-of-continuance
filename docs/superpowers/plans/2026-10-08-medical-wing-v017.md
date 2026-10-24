# Medical Wing Concept v4 Implementation Plan

> Execution: continue inline with game-studios and superpowers:executing-plans. The user approved concept v4 and explicitly requested implementation. No additional scope or approval gate is introduced.

**Goal:** Build the treatment ward and prototype lab as a playable first environment-art slice, using the approved bright Memory / dim Present concept.
**Architecture:** Retain the existing Godot 2D world, three scenery bands and interaction coordinates. Add a focused medical-wing drawing module and paired prop textures; existing gameplay owns all state.
**Tech Stack:** Godot 4.7.2 Compatibility, GDScript, existing native render checks.
**Spec:** Main project docs/superpowers/specs/2026-10-08-environment-art-next-pass.zh-CN.md and docs/art/concepts/medical-lab-dual-world-v4.png.

## Constraints
- No character modeling; the protagonist reference applies to Present materials only.
- Scope x=0..850, existing floor y=610, no collider, interaction, HUD or camera changes.
- Memory: intact cold blue/cyan. Present: failed ceiling lights, dusty damaged casings, only weak reserve / workbench light.
- Separate medical reserve remains low after downstream maintenance power is restored.
- Anchor artwork follows acquisition. No fake copy remains after pickup.
- Keep windows sealed, indoor parallax bounded, foreground smooth and unobtrusive.

## Tasks
- [x] Capture baseline and add rendered brightness / power-isolation acceptance check. Expect brightness contrast to fail before the art change.
- [x] Produce paired transparent medical-pod and workbench assets, with empty prototype clamp so the existing state-driven device can be drawn separately.
- [x] Implement fixed shell, recessed room depth, thick frames, pipes, material damage and native foreground through a focused module. Integrate props at the existing world coordinates.
- [x] Run import, relevant scenery / facility / era / traversal checks, brightness render test, and gameplay route. Inspect retained screenshots and fix visual defects.
- [x] Export a separate Windows v0.17.0 preview build and document the first-slice scope and verification.

## Review focus
- Era switches preserve coordinates and collisions.
- Power restoration must not brighten the independent ward.
- Acquired Anchor must disappear without removing the workbench.
- Moving camera must not expose exterior art through walls or create texture seams.
- Dim artwork must leave player, route, prompts and collision edges readable.

## Execution record
- Existing codex/opening-demo worktree reused. User's untracked proposal document is untouched.
- Config resolver succeeded outside the restricted shell: minimal, solo, individual; project.yaml absent.
- Art changes are checked by actual rendered pixels and existing gameplay tests, not geometry-mirroring unit tests.

- Final: paired assets, native shell, bounded recesses and state-driven props implemented.
- Verification: 200 checks across eight suites passed; exported Windows complete route passed with health 5.
- Independent review: two important drawing-scope issues fixed with rendered RED-to-GREEN checks. No open important findings.
- Continuous motion: retained 6-second preview; not a substitute for human feel/playtesting.
- No commits or pushes; original untracked proposal unchanged.
