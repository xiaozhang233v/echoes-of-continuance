# Elias final edition

The final Elias player action set uses Dead Cells-style pixel art and contains 35 game clips. This directory contains the designs, Godot assets and all source files.

**2026-10-26: character height changed from 88 to 120 art pixels.** The lead programmer set a 1280×720 world canvas with one art pixel per canvas pixel. Drawings and durations are unchanged. The same high-resolution originals were resampled at finer resolution, and `godot/` now contains the 120-pixel edition. Rebuild the 88-pixel edition with parameters in the [source guide](source/readme.md).

The final version was set on 2026-10-08 and was called v13 during development:

- **Design:** v6, with all 131 original v6 drawings unchanged.
- **Run:** recursively interpolated from 16 v6 drawings to 48 (16 → 32 → 48), one drawing per tick, eliminating jitter.
- **Other actions:** 243 in-betweens at 81 pose changes, preserving total duration and attack detection timing.

## Directory

| Directory | Size | Contents |
|---|---|---|
| [`godot/`](godot/readme.md) | 2.1 MB | **Assets ready to import into Godot 4.7.2** (120-pixel edition): 41 character strips, 23 effects and bolts, and `manifest.json` |
| [`design/`](design/readme.md) | 32 MB | Design references: identity, key poses, attack concepts, palette, running skeleton, motion board, final GIFs and comparison videos |
| [`source/`](source/readme.md) | About 170 MB | sprite-gen source rows, 48 run drawings, in-betweens, build and export scripts. Rebuild `godot/` from here |

`design/` and `source/` each have a `.gdignore` so Godot only imports `godot/`. `source/out_final/` holds intermediate outputs excluded from Git by `source/.gitignore`.

## Use in Godot

1. Set texture filtering to Nearest and disable mipmaps.
2. Each frame is 228 × 135 pixels with pivot (114, 133) and node scale 1 on a 1280×720 world canvas.
3. Play from `manifest.json`: ticks per frame (60 ticks/second), next clip, events and effects overlays.

See the [Godot guide](godot/readme.md). These assets have yet to be integrated into game code.

## Where to start

- `design/previews/all_moves_v6_vs_final.mp4`: all actions, v6 and final side by side.
- `design/previews/run_v6_vs_32_vs_48.mp4`: three run versions compared.
- `design/previews/clips/`: GIFs of 34 clips (88-pixel edition; motion and timing match the 120-pixel edition).

## Cleanup record

During cleanup, v7–v12 experiments, obsolete exports and previews (17 directories and 20 scripts) were moved to the Windows Recycle Bin and can be restored. See the [cleanup inventory](../../../art/cleanup/2026-10-08-elias-final-cleanup.json).
