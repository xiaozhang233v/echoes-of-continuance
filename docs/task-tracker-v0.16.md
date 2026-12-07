# Objective completion states and folding v0.16.0

The objective panel remains toward the upper middle of the far left edge at (16, 164), with the scene and camera fixed. Width decreased from 240 to 216 px and text from 18 to 16 px. A near-black backing at 42% opacity, thin gold border, clipped corners and dark text outlines distinguish it from scene signage. The panel grows with text to 416 px and supports scrolling for longer text.

Each entry has a status dot on its left. It starts hollow, then fills and emits a short expanding ring on completion. While parallel objectives remain, the completed entry stays in place at 46% opacity. When all required conditions are satisfied, completed entries hold briefly, fade and slide to the next stage in a total transition of about 0.68 seconds.

Press T to fold or unfold the panel, or click T +/- at the upper right. Folding leaves a 64×28 px tab and takes 0.22 seconds. Objectives continue updating while folded. Reopening shows the latest objective without moving the character or camera. Key repeat cannot toggle repeatedly. The key is ignored while paused or reading a record.

## Connected objective states

The opening follows the existing sequence: find the prototype, restore local power, reach the service shaft, establish hydraulic pressure, secure the bridge, supply the outer gate and leave the facility. Hydraulic supply has three parallel conditions: isolate the broken main, open the bypass and start the pump. Dots and text read existing valve, pump and locking-pin state. They do not grant progress or change puzzle operation.

Reopening the leaking main, closing the bypass or stopping the pump returns objectives to incomplete. Loading stops the pump under existing rules. The panel mirrors the actual state and clears old transitions. Future medical, energy and security threads still require integration with their respective chapters. The current three-branch preview only tests layout capacity.

## Checks and previews

All 308 checks passed: 88 core, 38 character input, 14 cooldown ring, 11 long-text layout, 21 objective state/folding and 136 hydraulics. Coverage includes actual objective updates, waiting opacity, successor transitions, pausing, loading, reversal, rapid consecutive completion/revocation, T and mouse-wheel input.

Independent review found a lingering dot pulse, which was reproduced and fixed. When a new completion or reversal interrupts an old animation, the old ring now resets to zero. Added checks for both consecutive-change cases passed. Screenshot inspection also led to stronger background and text outlines.

previews/task-tracker-flow.webp is an eight-second, 50 FPS native gameplay recording. Starting in the hydraulic checkpoint test scene, real movement and three E interactions complete A/B/P, then two T presses fold and unfold the panel. VERIFICATION.txt records the independent exported-build verification from opening to exit.

Static images: tasks-parallel-active shows three incomplete tasks, tasks-one-complete-waiting shows one complete and waiting, tasks-group-complete shows the whole group complete, tasks-next-objective shows the next stage and tasks-collapsed shows the folded state. hud-three-branches-layout is a layout sample for three future story threads.

## Visual references

The compact objective grouping and borders reference [a The Division 2 objective HUD screenshot](https://www.actugaming.net/soluce-magasin-odea-the-division-2-253435/) and [a Cyberpunk 2077 objective HUD screenshot](https://steamcommunity.com/sharedfiles/filedetails/?id=2980204002). The final shapes, dots and animations are drawn natively in Godot. No image assets from those games were imported.
