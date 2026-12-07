# Left objective panel and Echo Anchor feedback v0.15.0

The objective panel moved toward the upper middle of the far left edge. At the 1280×720 reference size, its left margin is 16 px, top margin 164 px, and width 240 px (18.75% of the screen). The black backing is down to 10% opacity, retaining 18 px yellow text and a dark outline. The panel overlays the scene without moving the scene, camera or character.

Objectives wrap by entry. The panel grows with the text up to 416 px. Beyond that height, the wheel or thin right scrollbar reveals the rest without permanently clipping the end or encroaching on lower-left health. A short objective shrinks the panel and resets it to the top.

The lower-left cooldown ring radius shrank from 23 px to 20 px and its stroke thickened from 3 px to 5 px. The center now holds the circular Echo Anchor icon matching the device on the workbench, with Q below the ring. The five-segment health bar grew from 115 px to 230 px in total length, with the same health values.

A successful switch retains its subtle expansion and contraction and adds a cyan wave. Over 0.55 seconds its radius grows from 22 px to 46 px as it fades. Pausing freezes scaling, the wave and cooldown. Loading clears old animation. Blocked switches or cooldown refusals cannot trigger the success animation.

## Capacity for three future branches

The HUD supports multiple independent objective texts. previews/hud-three-branches-layout.png shows a sample with three entries. hud-long-objectives-top.png and hud-long-objectives-scrolled.png show either end of an unusually long scrollable entry. These are layout tests. The branches themselves have yet to enter the story.

The existing opening still shows its single current objective. When later branches are connected, replace the world's single-objective update with an array of branch objectives and call set_objectives on the HUD. This pass added no fictional branch progress or objectives.

## Checks

All 151 checks passed: 88 core, 38 character input, 14 ring feedback and 11 objective layout. Layout checks cover mouse-wheel input, scrolling to the end of the third objective, shrinking for short text, and preserving camera/character coordinates across layout operations.

38 static previews cover Present/Memory, opening, transport and power cabinet puzzle, hydraulic puzzle, exit, injury, cooldown, pause and records. The six-second motion preview uses 300 actual gameplay frames and three real Q presses. The WebP is lossless and a GIF is also included.

Independent read-only code and image review found no blocking defects in the current single-storyline HUD. Multi-branch verification covers the panel layout. The three story branches and world objective states will be implemented with their chapters.
