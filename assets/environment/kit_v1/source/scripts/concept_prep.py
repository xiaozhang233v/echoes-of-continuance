"""Prepare clean Present captures as references for the Memory concept frames.

usage: python scripts/concept_prep.py            (run from kit_v1/source)

Reads the engine's same-spot captures (1920x1080, canvas x1.5) and writes
concept/refs/<room>_present.png with the HUD and toast rows blanked to the void
colour, plus <room>_present_canvas.png at the native 1280x720 canvas.
"""
from pathlib import Path

import numpy as np
from PIL import Image

EVIDENCE = Path('../../../../production/qa/evidence/vertical-slice-kit')
OUT = Path('concept/refs')
# room: (capture, rows to blank). HUD and toast sit in rows 0..108; R6's level
# content starts at row 110, R2's and R8's at row 174.
ROOMS = {
    'r2': ('04-r2-same-spot-present.png', 170),
    'r6': ('26-r6-hatch-same-spot-present.png', 106),
    'r8': ('28-r8-overlook-same-spot-present.png', 170),
}


def clean(path, rows):
    """Return the capture with its top `rows` filled with row 0 (the void)."""
    a = np.asarray(Image.open(path).convert('RGB')).copy()
    a[:rows] = a[0]
    return Image.fromarray(a)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for room, (name, rows) in ROOMS.items():
        img = clean(EVIDENCE / name, rows)
        img.save(OUT / f'{room}_present.png')
        img.resize((1280, 720), Image.Resampling.BOX).save(OUT / f'{room}_present_canvas.png')
        print(room, img.size)


if __name__ == '__main__':
    main()
