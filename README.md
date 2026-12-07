# Echoes of Continuance

Echoes of Continuance is a side-scrolling action puzzle built in Godot 4.7.2 with GDScript.
The playable vertical slice follows Elias from a treatment pod to the observation deck of a ruined research facility.
The Echo Anchor lets him move between the physical **Present** and **Memory**, a reconstruction of the same facility before its collapse.
Both layers occupy the same coordinates. A floor that has fallen away in one can still support him in the other.

## Run the demo

1. Install Git LFS and run `git lfs install`.
2. Clone the repository and run `git lfs pull` in the checkout.
3. In Godot **4.7.2**, import [game/project.godot](game/project.godot).
4. Wait for the first asset import to finish, then press **F5**. Choose **New Game** from the title screen or **Continue** if a checkpoint is available.

On Windows, double-click `play-demo.cmd` to play from the opening.
To start at a room and skip the introduction, supply its ID (`r1` through `r8`):

```bat
play-demo.cmd r5
```

The launcher looks for the executable named by `GODOT`, then the portable build in `output/tools/godot-4.7.2/`, then `godot` on PATH.
The [play guide](game/README.md) gives the portable executable name and installation steps.

## Playable route

| Room | What to do |
|---|---|
| R1 · Treatment pod | Wake up, learn to move and jump, clear the fallen locker and slide under the hanging cable. |
| R2 · Research corridor | Read the pounce, punish a miss and use K to break a pin. The exit opens when you defeat both Scout and the ambush hound. |
| R3 · Anchor workshop | Pick up the Echo Anchor, pass the collapsed slabs in Memory, then find enough clearance to switch back before the shutter. |
| R4 · Transfer hall | Read the two versions of the broken floor. Jump in Present, switch in midair and use the intact Memory floor when the final platform gives way. |
| R5 · Shift change | Watch the staff demonstration in Memory, then operate breaker A, breaker C and the main lever in Present to power the service door. |
| R6 · Service passage | Defeat the powered-up hounds, including Gun, and Bulwark to open the exit. Hit Bulwark's rear vent or lure it into the open refuse hatch. |
| R7 · Pressure bridge | Read the guide and use the stairs in Memory. In Present, power the bridge, raise it, lock it with the pin and divert power to the exit. Arc guards the east landing. |
| R8 · Observation deck | Walk to the far end of the overlook for the ending. Choose Replay, Return to title, or Quit. |

## Controls

| Key | Action |
|---|---|
| A / D or Left / Right | Move |
| Space | Jump. Press again in the air to double-jump. |
| J | Ground strike. Press again to chain up to three hits. |
| K | Push an enemy away or break a hound's pin. |
| L | Fire an auto-aimed pulse. The three charges replenish over time. |
| Shift | Slide with a brief invulnerability window. Solid enemies stop the slide. |
| Q | Switch between Present and Memory once the Anchor is acquired. |
| E | Use the highlighted machine, pick up an item or read a display. |
| Esc | Open or close the pause menu. Close a reading card when one is open. |
| F9 | Toggle pixel display mode. |

## How the slice works

- **Layer switching.** The Anchor checks the same coordinates in the destination layer. It carries Elias's motion across, allows a floor step-up of up to 30 px and cancels downward speed on that lift. If it cannot find clearance, the switch is refused.
- **Combat.** Hounds share targets and attack slots. Jump over a body or move around it in the other layer. A missed pounce exposes the patrol hound's flank battery.
- **Puzzle feedback.** R5 shows which breaker tripped and resets the sequence. R7 keeps the exit supply interlocked until the raised bridge is pinned. The Memory bridge and gate stay stationary.
- **Hints and interaction.** Tutorial text follows Elias's head and clears when its condition is met. In range, the focused machine highlights and an E prompt appears directly above it.
- **Room depth.** The eight rooms use shallow floor and ceiling surfaces, rear walls and partitions. Background fittings sit behind solid obstacles, and the city scrolls in parallax through windows and breaches. Movement stays on the side-scrolling plane.
- **Ceilings.** Both layers share a sequence of varied ceiling panels. In Present, edge-matched Wang tiles carry cracks across panel boundaries. Tube lights are placed separately.
- **Transitions.** Crossing a room boundary briefly covers the scene while the room and camera change together. After the fights in R2 and R6, the camera shows the exit door slide up. It also follows the R5 service door and the R7 Present gate as they slide open when powered.

## Run the checks

Use the Godot 4.7.2 executable in place of `godot` if it is outside PATH.
From the repository root, run the logic and layout suites headlessly:

```sh
godot --headless --path game -s res://tests/head_hint_checks.gd
godot --headless --path game -s res://tests/vertical_slice_checks.gd
godot --headless --path game -s res://tests/background_seam_checks.gd
godot --headless --path game -s res://tests/puzzle_feedback_checks.gd
```

To check a script's syntax without running the suite:

```sh
godot --headless --path game --check-only -s res://tests/vertical_slice_checks.gd
```

Use `--fixed-fps 60` for `reachability_checks.gd` and the legacy `foreground_freight_checks.gd`.
The legacy `foreground_motion_checks.gd` waits for a rendered frame and needs a window, as do screenshot captures.

## Known issues and verification limits

- Some non-idle enemy poses still overlap Elias's sprite at contact. The [enemy-body report](production/qa/slice-review-2026-11-03-stage5.md) records measurements and the idle tolerance.
- A headless seam audit checks geometry and backing coverage. Lighting, readability in motion and the feel of hit-stop still need a windowed playtest.
- The [known-issues register](production/qa/known-issues-2026-11-04.md) records outstanding playtest decisions and the conditions for running the older suites.

## Repository layout

| Path | Contents |
|---|---|
| [game/](game/) | Godot project, runtime assets and the play guide |
| [game/slice/](game/slice/) | Current eight-room slice, room scripts, props and HUD |
| [game/opening/](game/opening/) | Earlier v0.28 opening prototype |
| [game/tests/](game/tests/) | Logic, geometry, rendering and capture scripts |
| [assets/](assets/) and [art/](art/) | Source artwork, prompts, manifests and art production notes |
| [design/](design/) | Level design, combat rules and art direction |
| [docs/](docs/) | Design specifications, project notes and dated updates |
| [production/qa/](production/qa/) | Test reports, comparisons and captured evidence |

## Further reading

- [Play guide and puzzle walkthroughs](game/README.md)
- [Outer facility room design](design/levels/vertical-slice-outer-core.md)
- [Demo changes and December 3 cleanup](docs/demo-update-2026-11-30.md#final-cleanup-2026-12-03)
- [Room depth design](docs/superpowers/specs/2026-12-03-r1-depth-design.md)
- [Wang-tile ceilings](docs/superpowers/specs/2026-12-06-ceiling-wang-tiles-design.md)
- [Head hints and machine prompts](docs/superpowers/specs/2026-12-06-head-hints-design.md)
