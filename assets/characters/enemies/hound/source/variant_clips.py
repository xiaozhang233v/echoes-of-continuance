"""Shared assembly for the hound variants' clips (bulwark, scout, arc, gun): one canvas for every drawing, Godot strips,
the manifest in the hound's schema (echoes-enemy-sprites/2), effect strips and preview GIFs. Each variant's build script
declares its drawings, clips and procedural frames and calls assemble(); build_clips.py stays the patrol hound's own."""
import json
import os

import numpy as np
from PIL import Image, ImageDraw

import enemy_scale as ES


def body_anchor(a, grounded):
    """x anchor: centroid of the lowest 20% of rows for grounded poses (the feet stay put), of the upper 55% (torso) else."""
    ys, xs = np.nonzero(a[..., 3] >= 128)
    top, bot = ys.min(), ys.max()
    sel = ys >= bot - (bot - top) * 0.2 if grounded else ys <= top + (bot - top) * 0.55
    return float(xs[sel].mean())


def strip_gif(path, frames, durs, size, piv, k=3):
    W, H = size; ims = []
    for f in frames:
        im = Image.new('RGBA', (W, H + 4), (52, 44, 38, 255))
        ImageDraw.Draw(im).line((0, piv[1] + 1, W, piv[1] + 1), fill=(138, 122, 102, 255))
        im.alpha_composite(Image.fromarray(f, 'RGBA'), (0, 0))
        ims.append(im.resize((W * k, (H + 4) * k), Image.NEAREST).convert('P', palette=Image.ADAPTIVE))
    ims[0].save(path, save_all=True, append_images=ims[1:], duration=durs, loop=0, disposal=2)


def assemble(enemy, d, clips, grounded, godot_dir, prev_dir, head, shift=None, place=None, fixed=None):
    """d: drawing name -> RGBA array; clips: clip -> dict(frames=[(drawing, ticks, phase)], events, loop/next/note...);
    grounded: drawings anchored on their feet; head: manifest keys after timing_status; shift: drawing -> px moved back;
    place: drawing -> (dx, dy) offset of a drawing from where its anchor puts it (a hop);
    fixed: drawing -> (anchor x, ground row) in the uncropped image, for drawings whose pixels do not show where the body
    stands (pieces of a shattered body flying apart).
    Writes sprites/enemy_<enemy>_<clip>.png, previews and the all-drawings sheet; returns (manifest, canvases, size, pivot)."""
    shift, place, fixed = shift or {}, dict(place or {}), fixed or {}
    crops, anchors = {}, {}
    for n, a in d.items():
        ys, xs = np.nonzero(a[..., 3] > 0)
        crops[n] = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        if n in fixed:
            ax, g = fixed[n]
            anchors[n] = ax - xs.min()
            place[n] = (0, crops[n].shape[0] - 1 - g + ys.min())
        else:
            anchors[n] = body_anchor(crops[n], n in grounded) - shift.get(n, 0)
    left = max(anchors[n] - place.get(n, (0, 0))[0] for n in crops)
    right = max(crops[n].shape[1] - anchors[n] + place.get(n, (0, 0))[0] for n in crops)
    H = max(c.shape[0] - place.get(n, (0, 0))[1] for n, c in crops.items()) + 3
    px, py = 4 + int(np.ceil(left)), H - 1
    W = px + int(np.ceil(right)) + 4
    canvases = {}
    for n, c in crops.items():
        dx, dy = place.get(n, (0, 0))
        cv = np.zeros((H, W, 4), np.uint8); x0 = int(round(px - anchors[n])) + dx; y0 = py - c.shape[0] + dy
        cv[y0:y0 + c.shape[0], x0:x0 + c.shape[1]] = c
        canvases[n] = cv
    os.makedirs(os.path.join(godot_dir, 'sprites'), exist_ok=True); os.makedirs(os.path.join(godot_dir, 'vfx'), exist_ok=True)
    os.makedirs(prev_dir, exist_ok=True)
    manifest = {
        'schema': 'echoes-enemy-sprites/2', 'enemy': enemy, 'tick_rate': 60,
        'art_height_px': int(crops['idle'].shape[0]), 'display_scale': 2, 'texture_filter': 'nearest',
        'facing': 'left (mirror for right)', 'frame_size': [W, H], 'pivot': [px, py], **head,
        'clips': {}, 'source': f'assets/characters/enemies/{enemy}/source (see readme_zh_cn.md)'}
    if ES.SC != 1:
        manifest = ES.for_world_canvas(manifest)
    colours = set()
    for clip, spec in clips.items():
        strip = np.concatenate([canvases[f] for f, _, _ in spec['frames']], axis=1)
        rel = f'sprites/enemy_{enemy}_{clip}.png'
        Image.fromarray(strip, 'RGBA').save(os.path.join(godot_dir, rel))
        colours |= {tuple(c) for c in strip[strip[..., 3] > 0][:, :3].tolist()}
        entry = {'strip': rel, 'frames': [{'drawing': f, 'ticks': t, 'phase': p} for f, t, p in spec['frames']],
                 'ticks': sum(t for _, t, _ in spec['frames']), 'loop': spec.get('loop', False), 'events': spec['events']}
        for k in ('next', 'hold_last', 'note'):
            if k in spec: entry[k] = spec[k]
        manifest['clips'][clip] = entry
        strip_gif(os.path.join(prev_dir, f'{enemy}_{clip}.gif'), [canvases[f] for f, _, _ in spec['frames']],
                  [max(20, round(t / 60 * 1000)) for _, t, _ in spec['frames']], (W, H), (px, py))
    manifest['palette_colours'] = len(colours)
    names = list(canvases); cols = 6
    sheet = Image.new('RGBA', (cols * (W * 3 + 6) + 6, ((len(names) + cols - 1) // cols) * (H * 3 + 6) + 6), (92, 84, 76, 255))
    for i, n in enumerate(names):
        sheet.alpha_composite(Image.fromarray(canvases[n], 'RGBA').resize((W * 3, H * 3), Image.NEAREST),
                              (6 + (i % cols) * (W * 3 + 6), 6 + (i // cols) * (H * 3 + 6)))
    sheet.save(os.path.join(prev_dir, f'{enemy}_all_drawings_x3.png'))
    return manifest, canvases, (W, H), (px, py)


def write_vfx(godot_dir, enemy, name, frames, pivot, frame_ticks, **extra):
    """An effect strip: equal-size RGBA frames side by side, pivot inside a frame; returns its manifest entry."""
    h, w = frames[0].shape[:2]
    rel = f'vfx/vfx_{enemy}_{name}.png'
    Image.fromarray(np.concatenate(frames, axis=1), 'RGBA').save(os.path.join(godot_dir, rel))
    return dict({'strip': rel, 'frame_size': [w, h], 'pivot': list(pivot), 'frame_ticks': list(frame_ticks)}, **extra)


def write_manifest(godot_dir, manifest):
    with open(os.path.join(godot_dir, 'manifest.json'), 'w', encoding='utf-8', newline='\n') as f:
        json.dump(manifest, f, indent=2, ensure_ascii=False); f.write('\n')


def report(manifest):
    print('frame', tuple(manifest['frame_size']), 'pivot', tuple(manifest['pivot']), 'colours', manifest['palette_colours'])
    for clip, e in manifest['clips'].items():
        print(f"{clip:12s} {e['ticks']:3d} ticks  {[fr['drawing'] for fr in e['frames']][:8]}")
