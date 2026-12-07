"""Toggle GIF: the Present capture and each Memory concept look at the same spot.

usage: python scripts/concept_toggle.py ROOM OUT.gif [LOOKS]     (run from kit_v1/source)

Frames alternate Present, look a, Present, look b, ... at the 1280x720 canvas
(one art px per pixel), so the layer switch reads the way it does in game.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

from concept_post import FONT, LOOKS, OUT, REFS, ROOM_NAMES

CROP = (0, 67, 1280, 680)   # canvas rows that hold the level
HOLD_MS = 1100


def label(img, text, font):
    d = ImageDraw.Draw(img)
    x, y = 16, 12
    box = d.textbbox((x, y), text, font=font)
    d.rectangle((box[0] - 8, box[1] - 6, box[2] + 8, box[3] + 6), fill=(12, 12, 14))
    d.text((x, y), text, font=font, fill=(235, 235, 235))
    return img


def main(room, out, looks='abc'):
    font = ImageFont.truetype(FONT, 22)
    present = Image.open(REFS / f'{room}_present_canvas.png').convert('RGB').crop(CROP)
    frames = []
    for k in looks:
        concept = Image.open(OUT / f'mem_{room}_{k}_canvas.png').convert('RGB').crop(CROP)
        frames.append(label(present.copy(), f'{ROOM_NAMES[room]} · Present', font))
        frames.append(label(concept, f'{ROOM_NAMES[room]} · Memory {LOOKS[k]}', font))
    frames[0].save(out, save_all=True, append_images=frames[1:], duration=HOLD_MS, loop=0, optimize=True)
    print(out, len(frames), 'frames')


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2], *(sys.argv[3:4]))
