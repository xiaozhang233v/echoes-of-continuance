"""Manually mask the exposed shoulder ring from idle frame 0, at native 120 px.

Run offline with sprite-gen's Python -B. No resampling or invented hidden pixels.
"""
import hashlib
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[4]
SOURCE = ROOT / 'game/assets/characters/elias/sprites/char_elias_idle.png'
# Inclusive x spans, traced row by row in the existing sprite. The right edge
# follows the shoulder/scarf occlusion; only the exposed ring is retained.
MASK_ROWS = {
    22: (101, 106), 23: (98, 107), 24: (97, 107), 25: (96, 107),
    26: (96, 107), 27: (96, 107), 28: (95, 106), 29: (95, 104),
    30: (95, 103), 31: (96, 103), 32: (96, 103), 33: (96, 103),
    34: (96, 103), 35: (97, 103), 36: (97, 103), 37: (97, 102),
    38: (98, 101), 39: (99, 100),
}


def extract():
    manifest = json.loads((SOURCE.parents[1] / 'manifest.json').read_text(encoding='utf-8'))
    width, height = manifest['clips']['idle']['frame_size']
    original = Image.open(SOURCE).convert('RGBA').crop((0, 0, width, height))
    mask = Image.new('L', original.size)
    draw = ImageDraw.Draw(mask)
    for y, (left, right) in MASK_ROWS.items():
        draw.line((left, y, right, y), fill=255)
    rgba = np.array(original)
    selected = (np.asarray(mask) > 0) & (rgba[..., 3] > 0)
    rgba[~selected] = 0
    full = Image.fromarray(rgba)
    bounds = full.getbbox()
    tool = full.crop(bounds)
    assert np.array_equal(rgba[selected], np.asarray(original)[selected])
    assert set(np.unique(rgba[..., 3])) == {0, 255}
    tool.save(HERE / 'back_tool_pixel.png')
    anchor = (104, 36)
    data = dict(
        source=SOURCE.relative_to(ROOT).as_posix(), frame=0,
        source_sha256=hashlib.sha256(SOURCE.read_bytes()).hexdigest(),
        frame_size=[width, height], art_height_px=120,
        mask_rows={str(y): list(span) for y, span in MASK_ROWS.items()},
        crop_box=list(bounds), size_px=list(tool.size),
        anchor_source_px=list(anchor),
        anchor_tool_px=[anchor[0] - bounds[0], anchor[1] - bounds[1]],
        opaque_pixels=int(selected.sum()),
        sha256=hashlib.sha256((HERE / 'back_tool_pixel.png').read_bytes()).hexdigest(),
        note='Exact idle frame-0 RGBA pixels; manual exposed-ring mask including cyan; no scaling, recoloring or hidden geometry.',
    )
    (HERE / 'back_tool_pixel_mask.json').write_text(
        json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    review = Image.new('RGB', (720, 360), '#262a32')
    for index, image in enumerate((original, full)):
        crop = image.crop((91, 18, 121, 46)).resize((360, 336), Image.Resampling.NEAREST)
        review.paste(crop, (index * 360, 24), crop)
    label = ImageDraw.Draw(review)
    label.text((8, 6), 'idle frame 0 / 12x', fill='white')
    label.text((368, 6), 'manual mask / exact source pixels', fill='white')
    review.save(HERE / 'back_tool_pixel_check.png')
    print(f'Pixel weapon: {tool.size}, {selected.sum()} exact source pixels.')
    return tool, data


if __name__ == '__main__':
    extract()
