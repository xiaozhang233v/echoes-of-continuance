# Action in-betweens (final)

This directory contains pose-change in-betweens for every action except the run loop. The 131 original v6 drawings are unchanged; transitions were added between them.

## Counts

- **89 pose changes:**
  - 81 transitions gained a total of 243 in-betweens.
  - 8 retain direct v6 cuts (`mid` = `none (v6 snap kept)` in `transitions.json`).
- **Transitions into active hit frames always cut directly**, preserving contact timing.

## Production method

1. **Find pose changes:** traverse the final timeline. Adjacent differing drawings form a transition named `<A>__<B>`. Add `__flip` for a facing reversal.
2. **Align:** scale both high-resolution originals to the smaller scale, center the torso and align the lowest point to the ground. Mirror B if facing changes.
3. **Midpoint drawing (m at 1/2):** three sources.
   - **RIFE (63 transitions):** sprite-gen optical-flow interpolation without redrawing.
   - **codex redraws (7 transitions):** for large pose changes that blur in RIFE, use sprite-gen generative interpolation (`tween_prompt`, with A and B as references and a pose note per transition in `codex_notes.json`). Calibrate size with the key A head template.
   - **Reused v7 redraws (11 transitions):** see `v7_reused/`.
4. **Thirds (1 and 2 at 1/3 and 2/3):** RIFE adds one drawing between A and the midpoint and another between the midpoint and B.
5. **Pixelation:** same method as v6. Scale to 88 pixels high at the scale of A, apply the v6 29-color palette and a 1-pixel outline.
6. **Anchors:** follow A. Torso-anchored rows use the torso; grounded rows use the rear heel.

## Insert into the timeline (`insert` in `../actions_final.py`)

- In-betweens occupy existing ticks, preserving action duration and hit timing.
- Normally borrow the last few ticks of the preceding pose. If it is an active hit frame or a one-tick run frame, borrow the first ticks of the following pose instead.
- A pose gives up at most 1/3 of its ticks (up to 4) and keeps at least 2:
  - 1 available tick: use the midpoint.
  - 2–3 available ticks: use both thirds for 1 tick each.
  - 4 available ticks: use both thirds for 2 ticks each.
- Replaced ticks keep their original position, height, speed and effects.

## File

| Path | Contents |
|---|---|
| `px/tw_<A>__<B>_<k>.png` | 243 pixel frames. `k` is `m` (midpoint), `1` (1/3) or `2` (2/3). `build_all.py` copies them to `out_final/frames/` |
| `anchors.json` | Frame anchors read by `register.py` |
| `made.json` | Frames used for each transition |
| `transitions.json` | 89 transitions: A, B, facing flip, actions using them, scale, RIFE blur, midpoint source and whether thirds exist |
| `hires/` | High-resolution in-betweens cropped to the character, with crop positions in `crops.json` |
| `codex/` | 7 codex-redrawn midpoints. `_raw` is the generated original; the other file has the background removed and size corrected |
| `codex_notes.json` | Pose note supplied for each redraw |
| `v7_reused/` | 11 reused v7 redraws, originals, `index.json` and the original generation script `tween_x.py` |
| `scripts/` | Archived generation scripts. Their paths still use the old locations (`art/character_2d/elias/source`, `actions_v13`), so they cannot be run directly |

Scripts in `scripts/`:

- `moves13.py`: find transitions and generate midpoints with RIFE.
- `moves13_codex.py`: redraw with codex.
- `fixscale.py`: calibrate size with the head template.
- `moves13_build.py`: generate thirds, pixelate, calculate anchors and insert into the timeline.
