# Echoes of Continuance playable opening

A native Godot 4.7.2 / GDScript prototype of the opening research facility. This build includes a complete short route, paired Present/Memory geometry, a three-hit combo, one damaged maintenance unit, a local-power puzzle and the three-floor Pressure Bridge puzzle, checkpoint persistence, title/pause/record/end screens, and three-plane 2.5D environments with matched building sites and time-specific interactive machinery.

This is a first playable core, not the planned 30–45-minute chapter. The original world design remains in `../docs/superpowers/specs/`. The delivery calendar is advisory per the user's 2026-10-02 instruction.

## Play

Open `EchoesOfContinuance.exe` from the Windows build folder. Godot does not need to be installed to run that executable. Choose **Begin / New game**, or **Continue from checkpoint** if a valid save exists. Beginning a new game replaces the current checkpoint.

| Input | Action |
|---|---|
| A / D or Left / Right | Move |
| Space | Jump |
| E | Interact; close a record |
| Q | Switch Present / Memory |
| J | Attack; press again late in a strike to chain up to three hits |
| Shift | Ground dodge; direction held at start, otherwise facing |
| K | Defensive push; interrupt and displace enemies |
| T | Fold / unfold the task tracker |
| Esc | Pause / resume; close a record |
| Mouse or keyboard arrows + Enter | Menu buttons |

The attack input window begins 0.10 seconds after a strike starts. Each strike lasts 0.4 seconds and hits once per target between 0.09 and 0.20 seconds. Damage is 1, 1, 2. The facing direction is locked for each strike and may change at the next buffered strike. Melee hits require a clear path through the active layer. These values and movement tuning are prototype values, not progression upgrades.

Jumping now supports a 0.10-second grace period after leaving an edge and a 0.12-second pre-landing input buffer. Releasing jump early reduces rise speed to 45% of the full jump impulse. Holding jump does not automatically repeat it. These are exported player tuning values.

Nonlethal damage cancels the current attack and gives a 0.18-second hurt reaction plus the existing 0.8-second damage immunity. Enemy strikes apply physical knockback. Attacks and object interactions are blocked during the hurt reaction, but a valid layer switch is still allowed and preserves the reaction and motion state.

Interactions require range, the correct layer, an unobstructed path and an available character. Medical records can be reread. A successful interaction has priority over switching and attacking in the same frame; switching has priority over dodge, then push, then attacking. Pausing/focus loss clears buffered inputs, and held keys do not fire fresh actions when reading ends or a checkpoint restores the player.

The maintenance unit now patrols safely at ledges and uses a readable attack: 0.35s windup, 0.12s strike, 0.65s recovery. The warning marker and extending arm show the timing without sound. The unit commits to a direction; retreating, moving behind it, switching layers or interrupting it with a hit avoids the strike. Mere contact does not cause damage, and terrain blocks attacks. Each strike can hit once. Leaving its layer cancels a pending strike, so returning always starts a fresh warning. `MaintenanceUnit.action_state()` exposes patrol/windup/strike/recovery/hurt/dead for animation integration.

Very short action taps are retained until the next physics frame. Attack startup, push and dodge also retain the direction held at the press, even if the direction key is released before that frame. Multiple taps within that frame collapse into one action; they do not queue a full combo. Modal, pause and checkpoint transitions discard unconsumed taps. Event capture follows UI input handling so menu keys are not replayed as game actions.

Shift dodges along the ground for 0.22s at 520px/s with 0.12s initial damage protection and a 0.8s cooldown. Direction locks at the start. Gravity and normal collision remain active; solid obstacles, including living units, stop the dodge and its protection. It can cancel an attack only after its hit window (0.20s onward). There is no air dash, automatic repeat, or immunity to falling out of the level. A valid layer switch preserves dodge motion and its remaining timers.

K is a 0.32s defensive push, active from 0.10s to 0.18s, with 0.9s cooldown and the same line-of-sight and 82px reach rules as melee. It deals no direct damage, staggers for 0.3s and pushes an enemy using normal collision. A pushed enemy can fall off a ledge. Push cannot overlap other combat actions; damage or switching cancels it without refunding its cooldown. Pause freezes all timers; checkpoints clear defensive states and cooldowns. Both actions are available from the start and their controls are listed in the pause menu.

`EchoPlayer.action_state()` reports `idle`, `running`, `rising`, `falling`, `attack_1`, `attack_2`, `attack_3`, `dodge`, `push`, `hurt` or `dead` for future animation integration. The character artwork remains a prototype; scenery now uses the shared-structure environment described below, with the v0.16.2 compact HUD.

## Compact task tracker and Anchor feedback (v0.16.2)

The far-left task tracker remains at (16, 164) in the 1280 x 720 reference viewport. Its width is reduced from 240 to 216 px, text from 18 to 16 px, and its black backplate deepened from 10% to 42% opacity for separation from gold scene signage. Clipped corners and a small header group the tasks; the left edge has no accent line. Height follows wrapped text up to 416 px; longer text scrolls. No viewport, camera or scene position changes are used.

Each task has a hollow completion circle. On completion, the circle fills with a brief outward pulse. Completed tasks waiting for unfinished parallel tasks remain in place at 46% opacity. Once the world advances to the next stage, the old group shows filled circles, fades/slides out and the next group slides/fades in over 0.68 s total. Rapid reversals cancel obsolete success feedback; a later state cannot be overwritten by an older transition. Pausing freezes all feedback, and checkpoint/new-game restores snap to the actual current task state.

Press **T**, or click the **T +/-** header control, to fold/unfold the tracker in 0.22 s. The body folds upward and unfolds downward while the 216 px width stays fixed. When collapsed, the full OBJECTIVES title and T control remain in a 216 x 28 px header; tasks continue updating while hidden. Reopening shows current progress. Keyboard repeats and modal/pause input do not repeatedly toggle it. The pause menu includes T in the controls list.

`opening.objective_state()` derives task IDs, text and completion from existing gameplay state. The opening route now transitions through the Anchor, local power, maintenance shaft, pressure supply, bridge pin, gate supply and exit. The pressure-supply group has three real parallel requirements: isolate the damaged main line, open the bypass and run the pump. No task UI action changes a valve, unlocks a gate or grants story progress. Reversing a valve or stopping the pump restores the unmet requirements, including after loading a checkpoint. Future medical/energy/security story branches remain future content; the current three-branch preview is a layout fixture.

Health remains in the lower-left with five pips spanning 230 px. The 20 px radius, 5 px wide cooldown ring contains the Echo Anchor icon with Q below. Successful switching retains the gentle expansion/contraction and outward cyan wave introduced in v0.15. Brand, chapter heading, time-layer name and permanent control legend remain removed; contextual E prompts and meaningful gameplay messages remain.

Visual research used gameplay screenshots of [The Division 2](https://www.actugaming.net/soluce-magasin-odea-the-division-2-253435/) and [Cyberpunk 2077](https://steamcommunity.com/sharedfiles/filedetails/?id=2980204002) as references for compact objective grouping and restrained HUD borders. The final tracker is native Godot drawing and controls; no reference-game image or asset is imported.

## Route

1. Wake in the isolated medical pod; optionally read the medical console.
2. Take the abandoned ring on the prototype bench.
3. Use Q to enter Memory and pass the collapsed beam; walk up R-01 and jump onto TR-02 at its left stop.
4. Ride TR-02 to its right stop, then jump right onto the raised E-01 electrical landing. Both eras retain this landing at the same coordinates.
5. On E-01, switch to Present and operate the cabinet. Switch back to Memory before dropping right to safely pass the damaged maintenance unit.
6. Continue in Memory across the intact H-01 service hatch. Both eras share its exact edges; there is no second shifted hole.
7. Return to Present beyond H-01 and pass the powered gate into the maintenance shaft.
8. At the pump room, compare the intact Memory lines with the ruptured Present main branch. Close A, open B, start P.
9. Walk up the Memory west ramp to reach the shared valve platform; return to Present and redirect supply to the bridge.
10. Cross in Present. Use the Memory east stairs to reach the upper platform, return to Present and insert the aligned captive load pin.
11. Drop back onto the east landing, return over the bridge and redirect supply to the gate. The mechanical pin keeps the bridge raised.
12. Cross again and leave through the outer exit.

The pressure room uses only existing movement, jumping, Q and E. A running pump supplies useful pressure only with A closed and B open. The distributor can change while unpowered; its selected route and actual supply are shown separately. The pin works only at the bridge upper stop and remains locked. Controls are separated to avoid overlapping E targets; the Memory partition and exit gate remain physical boundaries.

Moving bridges keep their displayed surface synchronized with physics, including boarding them while they rise. Moving mechanisms freeze with pause. A closing gate waits if the player occupies its path. Recovery returns to the fixed W0 pump-room landing, retains valve/distributor/pin positions and safely stops the pump. The room's wide follow-camera framing reveals bridge and gate together at the west valve.

Switching preserves position, velocity, facing and health. A one-second cooldown prevents repeated transitions. Walls, low ceilings and living units block an occupied target; contact with the floor is allowed within a 0.02-pixel tolerance. Switching cancels an active attack. No objects or switches change historical events.

Checkpoints restore full health, zero velocity, Present layer and a safe predefined location, while preserving acquired device/evidence/circuit progress. Enemies reset on checkpoint recovery. Checkpoint recovery is distinct from ordinary layer switching, which never heals the player.

## Independent foreground freight (v0.12.0)

Two different systems are now visible. TR-02 is the elevated, empty service shuttle: ride it from R-01, then jump to the E-01 electrical landing. Switch to Present on that shared landing and operate the cabinet. The cabinet cannot be reached from ground level; the intact Memory floor remains below as a safe return route after a missed jump. The shuttle rail now reaches the electrical bay, and the cabinet feed follows its new location. FRT-01 is a loaded logistics lane below the playable floor edge, in the foreground plane. FRT-01 has no collision or rider logic; three cargo platforms move left at 200 px/s without stopping or reversing. Opaque feed/outbound housings cover recycling, so a platform does not visibly jump back to the other end. Present retains the matching damaged rails and stopped freight; only Memory's intact line operates.

Foreground parallax no longer snaps camera offsets to a 2 px grid. With the real smoothed follow camera moving at 144 simulation/render frames per second, the previous scene had 34 discontinuities above 0.25 px in 399 samples (maximum 1.8374 px). The updated scene has none (maximum 0.0001 px). This specifically checks the foreground's movement relative to the rendered camera, which the earlier fixed-camera shuttle probe did not cover. Pixel-shaped artwork is retained; camera motion has full fractional precision.

Both systems freeze on pause. Foreground motion is render-driven and does not change physics, switching, combat or puzzle progress. Capture uses the actual follow camera and records both types of transport together.

## Shared structure and smooth transport (v0.10.0)

The eras now derive their floor bays and structural pieces from `facility_layout.gd`. R-01 is the same surviving loading ramp in both. CL-04 is a thin fallen ceiling panel under its original missing panel; the adjacent CL-05 is a tilted overhead beam, with its actual convex collision matching the visible outline. R-02 retains its lower anchor and 300 px panel length, rotated down after the upper mounting fails. S-03 leaves the original stair sockets and fallen tread debris. Separate rubble supports, plate thickness, ribs and exposed reinforcement replace filled triangular heaps.

F-02 and H-01 retain exactly the same floor edges and underground pipework between eras. Memory has intact covers. Present loses F-02's transfer deck and H-01's two hinged lids fold into their original well. The old independent Present hole at 2600–2780 and open Memory hole have been removed; the scene no longer needs a shifted-hole explanation.

The Memory TR-02 carrier runs at up to 160 px/s (previously 52), accelerates/brakes at 480 px/s² and waits 0.9 seconds at either stop. Deck, hangers and rollers are one artwork child of the physical moving body. Native physics interpolation synchronizes character and carrier at higher display rates; rollers now touch the rail top. Bridge/gate artwork interpolates its physics poses too, and checkpoint teleports reset interpolation. Actual 144 FPS viewport tracking changed cruise-phase stationary-frame ratio from 0.639 to 0.006; the paused carrier/rider image remains identical across 24 render frames.

Players can jump aboard from R-01, ride through reversals and jump off. Its Present counterpart is the broken rail and fallen deck in the same bay. Collision-aware Q checks both the published and pending platform pose. Pause preserves travel/dock state; checkpoint recovery returns it to the dock. The intact Memory floor remains a recovery route below it; it cannot reach the raised cabinet.

Foreground models include exposed rebar, broken concrete, bent air ducts, loose cable spools and fallen balustrades outside the dedicated freight strip. Memory retains intact housings and railings at those sites. Low foreground debris stays visible; tall columns still fade around players and controls. Upper-bank debris uses the deeper near floor face to preserve route signs. Interior recesses have perspective floors, inner wall framing, screens, mounting hardware and pipework. Powered grilles turn; hanging cables sway, monitor sweeps move, and localized leaks fall to the pump-room floor.

## Enclosed facility and narrative scenery (v0.8.0)

The route is now an interior sequence: isolated treatment ward, prototype lab, damaged internal transfer, research concourse, utility inspection well, hydraulic shaft and outer observation. Opaque walls prevent any city view in the medical/lab/circulation/shaft spaces. Internal recesses reveal equipment rooms or staff behind glass. The only exterior opening is the observation window beyond the hydraulic gate; its Present shutter requires the same gate supply. Distant inhabited roofs become visible there, with dusty, undisturbed interior seals close to the player.

The scene retains two background planes and one foreground plane. The far plane contains recessed interiors and the distant city (0.18 city scroll); the middle plane is the structural room shell fixed to world coordinates (1.0). Recess equipment has subtle bounded depth motion. Foreground elements use 1.10 scroll. Fixed walls, windows, floor edges and interactions cannot drift apart when the camera moves or Q switches layers. Top/side bevels and dark internal reveals provide volume; this remains a native 2.5D scene.

The exterior is one composed district with 21 shared building sites, not repeated dense skyline tiles. Near buildings have at least 70 px between their footprints. Buildings retain their origin and foundation between eras; Present mixes surviving structures, reduced ruins and demolished plots. Memory preserves ordinary operating infrastructure. Warm habitation lights appear on physically supported distant roofs; no recently scavenged trail is introduced inside the research wing.

The medical pod is visibly open after its emergency release, with an empty patient cradle and an isolated low reserve. Its supply does not recover with the maintenance cabinet. Present facility lighting remains off until local restoration, and the prototype bay stays separate. The nine devices retain their paired appearances and true physical state indicators. Memory shows reference device states and nonreactive workers in internal rooms, without implying a replay of historical events.

The ceiling panels and beam have explicit matching original mountings and fallen pieces. H-01 is a closed service hatch in Memory and a damaged hatch in Present, at one fixed architectural position. Vegetation is absent from sealed rooms. Foreground bases check the corresponding floor top, so debris cannot float on a high platform's side or conceal a pit. Foreground fades around the player, devices and signs; tall foreground posts do not obscure the hydraulic puzzle.

Both distributor outlets are visibly routed to their mechanisms. The Present lift has guide rails, braces and a supported captive pin; Memory's solid service partition no longer carries a misleading bridge highlight. Powered routes, selection, pin state and gate motion remain tied to actual gameplay state. Device art continues to reflect actual power, route and latch state.

`tests/capture_scenery.gd` generates 26 scene/state views plus three isolated depth passes under `builds/flow-art/`. `tests/capture_carrier_motion.gd` captures a nine-second sequence at 100 FPS, sampled for a 50 FPS preview of both foreground freight and actual shuttle boarding with the follow camera. `tests/facility_render_checks.gd` verifies exterior occlusion from 15 camera/layer/supply combinations. `tests/carrier_render_checks.gd` measures actual carrier movement pixels at 144 FPS and checks rendered pause freezing. The real-input route runs separately in source and the exported Windows renderer.

Current puzzle/motion audit: `../docs/first-puzzle-v0.12.md`; previous motion audit: `../docs/foreground-flow-v0.11.md`; structural audit: `../docs/scenery-structure-v0.10.md`. Historical v0.8/v0.9 audit explanations are superseded where they describe independently placed slopes or alternating holes. These checks do not replace first-time human playtesting or extend the prototype into the full planned chapter.

Artwork sources: [Industrial Parallax Background](https://opengameart.org/content/industrial-parallax-background) and [Warped City](https://opengameart.org/content/warped-city), by Luis Zuno (@ansimuz), CC0 artwork. See `assets/environment/ART_CREDITS.txt`, original license files and `sources.json`. No audio from those packs is used.

## Development

Verified engine: **4.7.2.stable.official.ed1daf0bf**, Compatibility renderer, Windows x86-64. Open `project.godot` in that Godot version and press F6 on `opening/opening.tscn`, or F5 for the project.

From the repository root in PowerShell, set `$godotExe` to the console executable of Godot 4.7.2, then run:

```powershell
& $godotExe --headless --path game --editor --import --quit
& $godotExe --headless --path game --fixed-fps 60 --script res://tests/run_checks.gd
& $godotExe --headless --path game --fixed-fps 60 --script res://tests/action_checks.gd
& $godotExe --headless --path game --fixed-fps 60 --script res://tests/combat_checks.gd
& $godotExe --headless --path game --fixed-fps 60 --script res://tests/defense_checks.gd
& $godotExe --headless --path game --fixed-fps 60 --script res://tests/pressure_checks.gd
& $godotExe --headless --path game --fixed-fps 60 --script res://tests/scenery_checks.gd
& $godotExe --headless --path game --fixed-fps 60 --script res://tests/era_art_checks.gd
& $godotExe --headless --path game --fixed-fps 60 --script res://tests/facility_checks.gd
& $godotExe --headless --path game --fixed-fps 60 --script res://tests/traversal_checks.gd
& $godotExe --headless --path game --fixed-fps 60 --script res://tests/structure_checks.gd
& $godotExe --headless --path game --fixed-fps 60 --script res://tests/hud_ring_checks.gd
& $godotExe --headless --path game --fixed-fps 60 --script res://tests/objective_layout_checks.gd
& $godotExe --headless --path game --fixed-fps 60 --script res://tests/objective_tracker_checks.gd
& $godotExe --headless --path game --fixed-fps 60 --script res://tests/first_puzzle_checks.gd
& $godotExe --headless --path game --fixed-fps 60 --script res://tests/foreground_freight_checks.gd
& $godotExe --headless --path game --fixed-fps 60 --script res://tests/playthrough.gd
```

The checks exercise actual Godot physics and real implementation state; failed assertions return exit code 1. Also reject any `SCRIPT ERROR` or `ERROR:` in engine output: an engine error can abort a function while leaving later return-value assertions green. For example, validate the save-type regression with:

```powershell
$checkOutput = & $godotExe --headless --path game --fixed-fps 60 --script res://tests/pressure_checks.gd 2>&1
$engineExit = $LASTEXITCODE
$checkOutput
if ($engineExit -ne 0 -or (($checkOutput | Out-String) -match 'SCRIPT ERROR|ERROR:')) { throw 'Godot checks failed' }
```

The playthrough uses keyboard actions from the pod to the exit without teleporting or granting progress. Automated tests use separate temporary save names or suppress gameplay autosaves; they do not modify the player's real checkpoint.

`tests/facility_render_checks.gd`, `tests/carrier_render_checks.gd`, `tests/capture_scenery.gd` and `tests/capture_carrier_motion.gd` require the graphical engine, without `--headless`. Use `--fixed-fps 144` for carrier render checks and `foreground_motion_checks.gd`; use `--fixed-fps 100` for the motion capture.

`tests/capture.gd` renders the build's own viewport for visual review using a graphical engine process. Create the repository-root `builds/` folder before running it. It requires an available graphics driver; headless dummy rendering does not produce these images.

## Export

The `Windows Desktop` preset uses native official Godot export templates. This checkout stores only the Windows templates in ignored `.tools/templates/`; they are not source dependencies committed to Git. On another machine, install matching official export templates and clear the preset's custom template fields, or place the matching `windows_debug_x86_64.exe` and `windows_release_x86_64.exe` under `.tools/templates/`.

```powershell
New-Item -ItemType Directory -Path builds/EchoesOfContinuance-v0.16.2 -Force
& $godotExe --headless --path game --export-release 'Windows Desktop'
```

The release embeds its data pack into one executable. To verify the actual release, run `EchoesOfContinuance.exe --headless --fixed-fps 60 -- --verify-route`; this executes the same real-input route without touching the player save and exits nonzero on failure. The native release template does not support the editor-only `--script` switch. Tests and this README are excluded. Keep the Godot license with any distributed executable.

## Files

- `player/`: single shared character and procedural idle/run/jump/attack animation.
- `opening/opening.gd`: layer contract, map colliders, interactions, encounter state, checkpoint orchestration.
- `opening/moving_carrier.gd`: automatic Memory material carrier, paired collapsed rail artwork, collision-safe motion and reset.
- `opening/carrier_deck_art.gd`: deck, hangers and rollers parented to the physical platform for render interpolation.
- `opening/foreground_freight.gd`: independent non-colliding outbound foreground logistics, housing occlusion and damaged Present state.
- `opening/pressure_bridge.gd`: hydraulic rules, moving bridge/gate, three-floor geometry and room signage.
- `opening/scenery.tscn`: editable far/mid/foreground planes, at Z -40 / -25 / +8.
- `opening/environment_layer.gd`: recessed rooms, fixed wall masks, exterior reveal, paired city facades and foreground.
- `opening/facility_layout.gd`: shared architectural room/recess/window coordinates and opaque wall fragments.
- `opening/scenery.gd`: fixed-world terrain surfaces and sector signage.
- `opening/interactive_scenery.gd`: paired device models, state indicators, pipework and physical bridge/gate drawing.
- `assets/environment/`: selected CC0 artwork, original licenses and per-file source manifest.
- `opening/maintenance_unit.gd`: fixed-stat patrol and damage.
- `ui/`: title, HUD, records, pause and ending.
- `data/text.csv`: English text and localization keys.
- `save_game.gd`: bounded, versioned JSON checkpoint validation and temporary-file replacement.

Save location is Godot's `user://checkpoint.json`, normally under `%APPDATA%/Godot/app_userdata/Echoes of Continuance/`. Save schema v2 retains four mechanical fields and always restores the pump stopped. v1 saves migrate without losing the Anchor, record or earlier circuit progress; an old completed opening resumes before the new room. No remote service or telemetry is used.

## Current limits and next work

- One short opening route, not yet a measured 30–45-minute chapter.
- Procedural placeholder art/animation; no music, sound effects, controller support, settings menu or key-remapping UI yet.
- No full behavior-observation puzzle, three investigation areas, or final ARGUS encounter yet.
- Godot scenes are editable, but this first map is generated from GDScript for fast iteration.
- Blocked-transition feedback currently marks the target body footprint; an outline of the local obstructing geometry remains a visual refinement.
- First-time human playtesting is still needed for combat timing, puzzle clarity and pacing. Automated completion is not a substitute for it.

## Credits

Game concept and narrative: the existing Echoes of Continuance design. This implementation, procedural environment modeling, character prototype and automated checks were created with Codex assistance. Imported skyline/prop artwork is credited above. Team members listed in the proposal are Jiahui (Xavier) Lyu, Xingjian (Peter) Zhang, Kai (Ken) Chen and Maoyuan (Thomas) Xu; individual contributions have not been assigned or claimed here. Godot Engine is used under its MIT license; see [Godot license and third-party notices](https://godotengine.org/license/).
