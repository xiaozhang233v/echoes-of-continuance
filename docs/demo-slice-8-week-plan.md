# Echoes of Continuance: Eight-week demo slice plan for a team of five

**Basis:** [Approved design specification](superpowers/specs/2026-09-21-echoes-of-continuance-design.md), especially section 19.  
**Schedule:** 2026-09-28 to 2026-11-22 (eight weeks).  
**Capacity assumption:** 5 people × 12 hours/week × 8 weeks = 480 person-hours including meetings, integration and testing. Limit weekly GPT use to 80% of available quota, reserving the rest for fixes and delivery. Token quota cannot replace people's time.  
**Release platform:** Offline Windows PC executable with keyboard controls. Controller support, other platforms and localization follow the slice.

## 1. Deliverable and scope

Deliver a **continuous, standalone English demo taking about 30–45 minutes in blind play** from the transit ruins to the entrance of Haven Junction. Use at most 6 playable rooms/segments. Present and Echo share landmarks, camera and coordinates, with two visual states. Sequence:

1. Ruin exploration and movement tutorial.
2. First Echo Anchor activation. Mara calls Elias by name.
3. A complete two-layer traversal puzzle with teaching, practice and completion feedback.
4. A basic combat encounter with fixed stats.
5. An enemy encounter requiring observation or a layer switch to solve.
6. Reach the Haven Junction entrance, hint at further investigation and show the demo end screen.

Initial timing budget: exploration/movement 4–5 minutes, first switch and Mara 4–5, dual-layer puzzle 10–12, basic combat 4–5, cross-layer enemy 6–8, hub arrival and ending 4–5, totaling about 32–40 minutes. Revise these budgets from blind test results.

This covers the proposal's seven first-slice requirements. **Exclude** the three Investigation Threads, full Haven Junction, final boss, progression systems, branching story and playable 3D scenes. Any new content must support three checks: players understand "one place, two states", can read switching in combat, and want to investigate the opening mystery.

**Definition of done:** In week 8 deliver a Windows package playable after extraction, controls, known issues and 1–2 minutes of gameplay footage. Blind-test at least 5 people outside development. At least 4 should explain the layers' relationship without verbal hints, and at least 4 should finish the slice and want to continue investigating. Median blind time is 30–45 minutes, with no blockers, hangs or unrecoverable save failures. If duration conflicts with stability, deliver all seven requirements in playable form and record the timing deviation without padding it with empty corridors.

## 2. Tools

| Stage | Recommended tool | Reason and use |
| --- | --- | --- |
| Engine | **Godot 4.7.2 stable**, pinned across the team | The project is a pure 2D side-scroller. Godot's dedicated 2D renderer, physics, TileMapLayer, animation and lighting suit a small team building dual-layer scenes quickly. The MIT license reduces licensing overhead at release. See the [official release archive](https://godotengine.org/download/archive/4.7.2-stable/), [2D documentation](https://docs.godotengine.org/en/stable/tutorials/2d/introduction_to_2d.html) and [license](https://godotengine.org/license/). |
| Language/editor | **GDScript + Godot's built-in script editor**. Programmers familiar with VS Code may use it | Reduce language, runtime and project configuration overhead. The [official documentation](https://docs.godotengine.org/en/stable/tutorials/editor/script_editor.html) covers GDScript writing/debugging in the built-in editor and [external editor support](https://docs.godotengine.org/en/stable/tutorials/editor/external_editor.html). Standardize coding style and project version, leaving editor choice open. |
| 2D concept art, textures and character frames | **Krita** | Most assets are 2D. Draw reusable modular scenery and character keyframes first. Krita is a free, open-source drawing program. See its [official site](https://krita.org/en/). |
| Hard-surface props and spatial reference | **Blender (supplementary)** | Quickly block out perspective references for stations, doors and terminals. Render to 2D if necessary and avoid maintaining a second full 3D pipeline. Blender supports modeling, rendering and game assets. See its [official features](https://www.blender.org/features/). |
| Collaboration and delivery | **Git + a simple task board + weekly Windows builds** | Version code, scenes and source assets. Use Git LFS for large binaries as needed. Each task has an owner, a runnable acceptance item and closure criteria. |

**Engine alternatives:** Unity also has mature Sprite, Tilemap, 2D physics and animation workflows ([official manual](https://docs.unity3d.com/6000.1/Documentation/Manual/2d-game-creation-wokflow.html)). If both programmers already know Unity well and are completely unfamiliar with Godot, compare the same graybox scene for two days in week 1 and switch if warranted. GameMaker also suits 2D, but commercial releases require a Professional license ([official licensing](https://gamemaker.io/en/get)). At the time of planning the repository had no engine project. Default to Godot to avoid parallel experiments across engines.

## 3. Five fixed roles

| Member | Primary responsibility | Weekly deliverable |
| --- | --- | --- |
| A: Technical lead | Godot project, player movement, switching, builds and integration | Runnable build, merge checks and core switching regressions |
| B: Gameplay programmer | Interaction, puzzles, two enemy types, combat, checkpoints | Gameplay increment verifiable in a graybox level |
| C: Level/production lead | Flow, dual-layer rooms, pacing, task board and blind tests | Current full route, timing record, weekly risks and scope decisions |
| D: Visual lead | Consistent art direction, modular environment, characters/enemies, switch effects and UI visuals | Engine-ready source/export art and visual comparison sheets |
| E: Narrative/audio/test lead | English text, Mara/ARGUS presentation, sound/music integration, subtitles and QA | Text sheet, audible and readable feedback, defect list and test records |

The two programmers review each other's core changes. C and D jointly check Present/Echo landmark consistency each week. E challenges tutorial clarity from the player's perspective. Budget about 12 hours per person per week, at most 9–10 for new production, and reserve the rest for merges, play and fixes.

## 4. Eight-week tasks and acceptance

| Week | A Technical/integration | B Gameplay | C Level/production | D Visuals | E Narrative/audio/QA | End-of-week check |
| --- | --- | --- | --- | --- | --- | --- |
| **W1 9/28–10/4** | Create Godot project, input map, movement/jump and Windows export | Prototype switching at shared coordinates, target-layer collision check and 1-second cooldown | Arrange seven requirements into six paper segments and graybox the first room | Set low-detail flat 2D dimensions, palette and Present/Echo landmark samples | Draft English story beats and controls. Create defect/test templates | Move, switch and export. The team has a runnable build from week 1 |
| **W2 10/5–10/11** | Camera, layer display, 0.2-second transition and rejected-switch outline | Basic interactions, door/terminal states and route puzzle prototype | Graybox all six segments. Verify shared coordinates, camera and collisions | Make station modules sharing silhouettes across layers and placeholder character animation | First Mara appearance and subtitles, switch success/failure audio | Graybox playable from ruins to exit with a solvable dual-layer puzzle |
| **W3 10/12–10/18** | Organize world-layer state API and add room-entry checkpoints and aerial downstrike | Fixed-stat basic enemy, three-hit combo, charged armor break, dodge and hurt with placeholders | Adjust puzzle instruction and encounter spacing. Build basic combat room | First protagonist, basic enemy and main door/terminal assets | First internal full playthrough. Record deaths and disorientation | First end-to-end playable build, failure recovers in current room |
| **W4 10/19–10/25** | Complete dual-layer collision boundaries, switch cooldown and failure feedback | Finish automatically regenerating Pulse Charge and cross-layer enemy with Present protection and exposed Echo control weakness | Time internal playthroughs, trim unnecessary forks, lock six segments | Replace graybox with first-pass dual-layer art and reinforce non-color cues | Finish key English dialogue and subtitles. Prepare three external blind testers | Seven proposal items and fixed prologue moves connect with placeholders or first-pass assets. Freeze new gameplay |
| **W5 10/26–11/1** | Performance, resolution support and integration fixes | Puzzle success feedback, combat readability and short-stage retries | Adjust pacing and clues from blind tests without expanding map | Complete main environment art, enemy readability and Echo switch effect | Finish layer ambience/combat music switching and visual warnings for major attacks | Main art and audio in place. External players reach the hub entrance without developer explanation |
| **W6 11/2–11/8** | Windows Alpha build, error logs and save-recovery checks | Fix puzzle softlocks, wedged enemies and damage after switching | Run at least five full blind tests. Record duration, sticking points and understanding | Fix readability, reduce occlusion and excessive flashes | Summarize blind tests, check subtitles, prompts and known issues | **Content lock/Alpha:** All seven items complete. Accept only blocker, readability and performance fixes |
| **W7 11/9–11/15** | Fix blockers, make Beta and test install on a clean machine | Tune fixed stats and enemy timing without new moves | Retest all failure/retry routes. Record deviation from 30–45-minute target | Unify UI, fonts, contrast and motion | Finish controls, closing hook and capture script | **Beta:** No blockers or unrecoverable saves. External blind tests meet targets |
| **W8 11/16–11/22** | Lock version, produce and verify final Windows package | Fix regressions only | Final acceptance, demo route and submission checklist | Final visual and credit checks | Final subtitle, volume, source and license checks. Record 1–2 minutes of gameplay | Release extract-and-play demo, instructions, recording, known issues and test findings |

**Weekly rhythm:** Monday, spend 20 minutes setting at most 3 team goals. Merge a runnable version Wednesday. All play for 30 minutes Friday. At the weekend A builds, C updates progress/risks and E updates defects. Each person has one main task at a time. Verify completion in a runnable build.

## 5. Minimum technical conventions and validation

- Use one level coordinate system. Present/Echo have separate visual and collision layers with shared landmark positions. Switching preserves coordinates, facing and basic momentum. Occupied target coordinates or missing valid Echo data refuse the switch without starting cooldown.
- Record level interaction through explicit fixed states for doors, puzzle completion, checkpoints and story stage. Dialogue cannot generate branching histories.
- Character stats are fixed. Observation and timing expose the cross-layer enemy's weakness without inflating health. Validate feel in graybox before replacing textures.
- At minimum test blocked target coordinates, repeated switch input, puzzle state after death/reload, enemy timing across layers, recognition without color cues, subtitle and audio feedback.
- Someone other than the author must play every weekly build from the beginning to its current end. Give softlocks highest priority the day they are found. From W6 any new feature must replace planned content of equal effort.

## 6. Capacity risks and cut order

480 person-hours is **total effort**, including work outside production. A polished 30–45-minute slice carries substantial schedule risk. Use modular textures, a few high-quality character frames and one continuous area. If end-to-end play is unavailable at W4, reduce workload in this order:

1. Cut optional logs, side paths and extra dialogue.
2. Reduce decoration density and reuse modules while retaining recognizable landmarks in both layers and key effects.
3. Shorten transitions and secondary animations. Carry the narrative with subtitles and ambience.
4. Preserve the prologue's fixed moves, cut frames from secondary attacks and reduce enemy variants. Add no skills, upgrades or extra encounters.

**Keep:** First Echo activation, complete dual-layer puzzle, basic combat, cross-layer enemy, Mara calling Elias by name, arrival at Haven Junction, and playability feedback including failed switches, checkpoints and subtitles. If blind play takes less than 30 minutes, add observation and spatial reasoning to the puzzle first. Avoid padding the route with repeated fights or empty corridors.

## 7. Three decisions to start next week

1. Pin Godot 4.7.2 stable for everyone and commit to Windows and English launch text.
2. On day 1 C draws the six-part route as a one-page map and D supplies shared landmark samples for both layers. A/B begin with a playable switch graybox.
3. Reserve about 2–3 hours per person per week for testing, merging and fixes. Cap GPT work at 80% of available weekly tokens, retaining 20% for rework.
