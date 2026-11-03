"""Art-px scale of the enemy pipelines, set by Elias's body height.

ELIAS_BH is Elias's body height in art px (as in elias_final/source/pix_rows.py). The 2026-10-15 enemy sets were made
against the 88 px Elias (displayed x2). On 2026-10-26 the lead moved Elias to 120 px on a 1280x720 world canvas
(1 art px = 1 canvas px), and the enemies follow at the same ratio: they are re-sampled from the same generations at
BH / 88 times the pixel density, with the same colours. Unset (88), nothing here changes anything, so the 2026-10-15
sets rebuild bit for bit.

ELIAS_GODOT: the Elias export the elites and the lineups measure against (default ../../../elias_final/godot). It has
to be an export at ELIAS_BH; to rebuild the 88 sets after godot/ moved to 120, export Elias at 88 to a folder first
(see elias_final/source/readme_zh_cn.md) and pass that folder.
"""
import json
import os

BH = int(os.environ.get('ELIAS_BH', '88'))
SC = 1 if BH == 88 else BH / 88
HERE = os.path.dirname(os.path.abspath(__file__))
ELIAS_GODOT = os.environ.get('ELIAS_GODOT', os.path.join(HERE, '..', '..', '..', 'elias_final', 'godot'))


def sc(v):
    """An art-px length at this scale; v itself at 88."""
    return v if SC == 1 else v * SC


def sci(v):
    """sc() for counts and integer lengths."""
    return v if SC == 1 else int(round(v * SC))


def hound_palette_2026_10_15():
    """The hound colours (outline excluded) the variants' and elites' extra colours were picked against."""
    d = json.load(open(os.path.join(HERE, 'hound_palette_2026-10-15.json'), encoding='utf-8'))
    return sorted(tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) for h in d['colours'])


def elias_idle():
    """Frame 0 of Elias's armed idle strip, cropped to the frame size of the export (checked against ELIAS_BH)."""
    from PIL import Image
    m = json.load(open(os.path.join(ELIAS_GODOT, 'manifest.json'), encoding='utf-8'))
    if m['art_height_px'] != BH:
        raise SystemExit(f"{ELIAS_GODOT} holds Elias at {m['art_height_px']} px, ELIAS_BH is {BH}: "
                         'export Elias at ELIAS_BH first and pass its folder as ELIAS_GODOT')
    w, h = m['character_canvas']['size']
    return Image.open(os.path.join(ELIAS_GODOT, 'sprites', 'char_elias_idle_armed.png')).convert('RGBA').crop((0, 0, w, h))


def for_world_canvas(manifest):
    """Manifest of an enemy set exported at another scale: display_scale 1 on the 1280x720 world canvas, plus where
    the numbers come from. Keys are inserted after display_scale; the 88 manifests are left as they were."""
    out = {}
    for k, v in manifest.items():
        out[k] = 1 if k == 'display_scale' else v
        if k == 'display_scale':
            out['world_canvas'] = {'size': [1280, 720], 'art_px_per_canvas_px': 1,
                                   'note': "node scale 1; the lead's 2026-10-26 look-dev pass"}
            out['scaled_from'] = {'elias_art_height_px': 88, 'elias_art_height_px_now': BH, 'factor': round(SC, 4),
                                  'note': 'the 2026-10-15 set re-sampled from the same generations at this factor, same '
                                          'colours and ticks; ELIAS_BH unset rebuilds the 2026-10-15 set'}
    return out
