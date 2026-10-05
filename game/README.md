# Echoes of Continuance playable opening

A native Godot 4.7.2 / GDScript prototype of the opening research facility. This build includes a complete short route, paired Present/Memory geometry, a three-hit combo, one damaged maintenance unit, a local-power puzzle and the three-floor Pressure Bridge puzzle, checkpoint persistence, title/pause/record/end screens, and native vector artwork.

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
| Esc | Pause / resume; close a record |
| Mouse or keyboard arrows + Enter | Menu buttons |

The attack input window begins 0.10 seconds after a strike starts. Each strike lasts 0.4 seconds and hits once per target between 0.09 and 0.20 seconds. Damage is 1, 1, 2. The facing direction is locked for each strike and may change at the next buffered strike. Melee hits require a clear path through the active layer. These values and movement tuning are prototype values, not progression upgrades.

Jumping now supports a 0.10-second grace period after leaving an edge and a 0.12-second pre-landing input buffer. Releasing jump early reduces rise speed to 45% of the full jump impulse. Holding jump does not automatically repeat it. These are exported player tuning values.

Nonlethal damage cancels the current attack and gives a 0.18-second hurt reaction plus the existing 0.8-second damage immunity. Enemy strikes apply physical knockback. Attacks and object interactions are blocked during the hurt reaction, but a valid layer switch is still allowed and preserves the reaction and motion state.

Interactions require range, the correct layer, an unobstructed path and an available character. Medical records can be reread. A successful interaction has priority over switching and attacking in the same frame; switching has priority over dodge, then push, then attacking. Pausing/focus loss clears buffered inputs, and held keys do not fire fresh actions when reading ends or a checkpoint restores the player.

The maintenance unit now patrols safely at ledges and uses a readable attack: 0.35s windup, 0.12s strike, 0.65s recovery. The warning marker and extending arm show the timing without sound. The unit commits to a direction; retreating, moving behind it, switching layers or interrupting it with a hit avoids the strike. Mere contact does not cause damage, and terrain blocks attacks. Each strike can hit once. Leaving its layer cancels a pending strike, so returning always starts a fresh warning. `MaintenanceUnit.action_state()` exposes patrol/windup/strike/recovery/hurt/dead for animation integration.

Very short action taps are retained until the next physics frame. Attack startup, push and dodge also retain the direction held at the press, even if the direction key is released before that frame. Multiple taps within that frame collapse into one action; they do not queue a full combo. Modal, pause and checkpoint transitions discard unconsumed taps. Event capture follows UI input handling so menu keys are not replayed as game actions.

Shift dodges along the ground for 0.22s at 520px/s with 0.12s initial damage protection and a 0.8s cooldown. Direction locks at the start. Gravity and normal collision remain active; solid obstacles, including living units, stop the dodge and its protection. It can cancel an attack only after its hit window (0.20s onward). There is no air dash, automatic repeat, or immunity to falling out of the level. A valid layer switch preserves dodge motion and its remaining timers.

K is a 0.32s defensive push, active from 0.10s to 0.18s, with 0.9s cooldown and the same line-of-sight and 82px reach rules as melee. It deals no direct damage, staggers for 0.3s and pushes an enemy using normal collision. A pushed enemy can fall off a ledge. Push cannot overlap other combat actions; damage or switching cancels it without refunding its cooldown. Pause freezes all timers; checkpoints clear defensive states and cooldowns. Both actions are available from the start and their cooldowns appear at the top right.

`EchoPlayer.action_state()` reports `idle`, `running`, `rising`, `falling`, `attack_1`, `attack_2`, `attack_3`, `dodge`, `push`, `hurt` or `dead` for future animation integration. Artwork and music are intentionally unchanged.

## Route

1. Wake in the isolated medical pod; optionally read the medical console.
2. Take the abandoned ring on the prototype bench.
3. Use Q to enter Memory and pass the collapsed wall; jump onto the small raised platform.
4. Use the intact Memory bridge to cross the first floor gap. Return to Present near the circuit cabinet.
5. Operate the cabinet in Present. The damaged maintenance unit can be fought or evaded via Memory.
6. Stay in Present across the missing Memory floor, then jump/switch to Memory for the following physical gap.
7. Return to Present beyond the second gap and pass the powered gate into the maintenance shaft.
8. At the pump room, compare the intact Memory lines with the ruptured Present main branch. Close A, open B, start P.
9. Use the Memory west stairs to reach the shared valve platform; return to Present and redirect supply to the bridge.
10. Cross in Present. Use the Memory east stairs to reach the upper platform, return to Present and insert the aligned captive load pin.
11. Drop back onto the east landing, return over the bridge and redirect supply to the gate. The mechanical pin keeps the bridge raised.
12. Cross again and leave through the outer exit.

The pressure room uses only existing movement, jumping, Q and E. A running pump supplies useful pressure only with A closed and B open. The distributor can change while unpowered; its selected route and actual supply are shown separately. The pin works only at the bridge upper stop and remains locked. Controls are separated to avoid overlapping E targets; the Memory partition and exit gate remain physical boundaries.

Moving bridges keep their displayed surface synchronized with physics, including boarding them while they rise. Moving mechanisms freeze with pause. A closing gate waits if the player occupies its path. Recovery returns to the fixed W0 pump-room landing, retains valve/distributor/pin positions and safely stops the pump. The room's wide follow-camera framing reveals bridge and gate together at the west valve.

Switching preserves position, velocity, facing and health. A one-second cooldown prevents repeated transitions. Walls, low ceilings and living units block an occupied target; contact with the floor is allowed within a 0.02-pixel tolerance. Switching cancels an active attack. No objects or switches change historical events.

Checkpoints restore full health, zero velocity, Present layer and a safe predefined location, while preserving acquired device/evidence/circuit progress. Enemies reset on checkpoint recovery. Checkpoint recovery is distinct from ordinary layer switching, which never heals the player.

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

`tests/capture.gd` renders the build's own viewport for visual review using a graphical engine process. Create the repository-root `builds/` folder before running it. It requires an available graphics driver; headless dummy rendering does not produce these images.

## Export

The `Windows Desktop` preset uses native official Godot export templates. This checkout stores only the Windows templates in ignored `.tools/templates/`; they are not source dependencies committed to Git. On another machine, install matching official export templates and clear the preset's custom template fields, or place the matching `windows_debug_x86_64.exe` and `windows_release_x86_64.exe` under `.tools/templates/`.

```powershell
New-Item -ItemType Directory -Path builds/EchoesOfContinuance-v0.5.1 -Force
& $godotExe --headless --path game --export-release 'Windows Desktop'
```

The release embeds its data pack into one executable. To verify the actual release, run `EchoesOfContinuance.exe --headless --fixed-fps 60 -- --verify-route`; this executes the same real-input route without touching the player save and exits nonzero on failure. The native release template does not support the editor-only `--script` switch. Tests and this README are excluded. Keep the Godot license with any distributed executable.

## Files

- `player/`: single shared character and procedural idle/run/jump/attack animation.
- `opening/opening.gd`: layer contract, map colliders, interactions, encounter state, checkpoint orchestration.
- `opening/pressure_bridge.gd`: hydraulic rules, moving bridge/gate, three-floor geometry and explanatory placeholders.
- `opening/scenery.gd`: native vector environment drawing; no imported artwork.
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

Game concept and narrative: the existing Echoes of Continuance design. This implementation, temporary vector art and automated checks were created with Codex assistance. Team members listed in the proposal are Jiahui (Xavier) Lyu, Xingjian (Peter) Zhang, Kai (Ken) Chen and Maoyuan (Thomas) Xu; individual contributions have not been assigned or claimed here. Godot Engine is used under its MIT license; see [Godot license and third-party notices](https://godotengine.org/license/).
