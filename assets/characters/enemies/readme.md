# Enemies · Overview

Direction set 2026-10-14: **common enemies are mechanical hounds and elites are humanoid robots**. The earlier box-shaped industrial machines were rejected for looking too mechanical.

## 2026-10-26: matching 120-pixel Elias

The lead programmer changed Elias from 88 to 120 pixels with a 1280×720 world canvas and one art pixel per canvas pixel. All enemies were re-exported at the same scale: Hound, Scout and Gun 65 pixels, Bulwark 89, Arc 68 and elites 129–133. Drawings, colors and durations are unchanged; the same original images were resampled more finely. Rebuild the 10-15 version with parameters in `hound/source/readme.md`.

The lead programmer approved the 120-pixel lineup in `design/previews/lineup_1280x720.png` (2× enlargement: `lineup_1280x720_x2.png`), generated from each `godot/` directory by `lineup.py`.

## Art and appearance rules

Check these rules from the design document and art bible before drawing any enemy.

- **Only amber glows.** No red, green, blue, cyan or magenta lights. Cyan marks interactive equipment and the lights on Elias; magenta is reserved for ARGUS.
- **No faces.** The head has a single horizontal glowing visor slit. No eyes, lips or arrangement of facial features.
- **Paint:** faded gunmetal olive and charcoal, with rust and dust. Brand stripes use non-emissive muted blue-violet `#7C4F7A`. GPT often draws pink-magenta stripes around hue 335°, too close to ARGUS magenta. Correct them before adding assets. Hound corrections use `hound/source/palette_fix.json`.
- **Appearances:** prologue and three investigation routes only, before entry into the middle core. The design specifies that Present has no mobile enemies after that entry.
- **Pinned:** use the existing push (K) to break free without a QTE.

## Roster

Each elite appears only on its own investigation route.

| Type | Name | Details | Status |
|---|---|---|---|
| Common enemy | Patrol Hound | Crouch and windup are the only tell. A missed pounce exposes the flank battery | **Animations in the repository** (`hound/`): pounce sequence (idle, windup, pounce, whiff, rise), run, hurt, death and self-destruct. All timings locked; explosion damage radius pending |
| Common variant | Scout / Bulwark / Arc / Gun Hound | Shared chassis with different attachments. **Gun uses ranged attacks only, with no pounce or charge. Bulwark is immune from the front.** Reach its rear exchanger or use a room trap | **All four have animations locked 2026-10-27:** `scout/` (7 clips, plus smoke wall and shatter), `bulwark/` (10), `arc/` (7, plus discharge ring and arc field), `gun/` (8, plus projectile). Idle frames still come from `hound_variants/` |
| Elite | Handler (security route) | Accompanied by 2–3 hounds. With the beacon lit they take turns flanking. Breaking the antenna is optional | **Idle frame in the repository** (`elites/`), combat rules confirmed |
| Elite | Lineman (power route) | Slow pincer grabs and ground slams. Tethered to a power cable, shuts down if power is cut. Rear spool is vulnerable | **Idle frame in the repository** (`elites/`), combat rules confirmed |
| Elite | Isolation Orderly (medical route) | Blocks paths with disinfectant mist. Attack only during openings in its routine, identified by observing it in Memory first | **Idle frame in the repository** (`elites/`), combat rules confirmed |

## Directory

| Path | Contents |
|---|---|
| `design/concepts/` | GPT Image concepts, two candidates each, **a2, b2, c2 selected:** `concept_hound_sheet_*` (Hound design sheet), `concept_hound_variants_*` (four variants), `concept_elites_*` (three elites) |
| `design/prompts/` | Concept prompts: `world_block.txt` is the shared setting and rules block, placed first in every prompt. Generation reports are included for each image |
| `hound/godot/` | Hound Godot assets; see the local readme for import. On 2026-10-27 six clips for Elias interactions were added (pin, wait for attack slot, dormant/wake, shock and others) |
| `scout/`, `bulwark/`, `arc/`, `gun/` | Godot assets (`godot/`), previews (`design/`) and sources (`source/`) for each of the four variants. See their individual readmes. They share assembly code in `hound/source/variant_clips.py` |
| `hound/design/previews/` | Previews: scale against Elias, two candidate sets, rejected 65 px record and pivot check |
| `hound/source/` | Original generated images, prompts, references and post-processing scripts for byte-identical rebuilds |
| `hound_variants/` | Idle frames (`godot/`), previews (`design/`) and sources (`source/`) for the four variants |
| `elites/` | Idle frames (`godot/`), previews (`design/`) and sources (`source/`) for the three humanoid elites |
| `check_colours.py` | Checks strips from all three enemy groups for amber-only lights and absence of cyan, blue, green, ARGUS magenta and bone white. Reports without modifying files |
| `lineup.py` | Builds a 1280×720 lineup of Elias, the Hound, four variants and three elites |

`design/` and `hound/source/` each have a `.gdignore` to exclude them from Godot import.
