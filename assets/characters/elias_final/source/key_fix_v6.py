"""Redraw one run v6 key as the guided in-between of its two neighbour keys, and paste it into its slot of
raw/run.png (the original take stays in raw/run_<take>.png). Usage: <venv python> key_fix_v6.py <key index> <note>"""
import shutil, sys, tempfile
from pathlib import Path
import numpy as np
from PIL import Image
HERE = Path(__file__).parent; sys.path.insert(0, str(HERE))
import gait_guide as G
from tween_v6 import D, GUIDE_TEXT
from sprite_gen.effects import interpolate as I
from sprite_gen.frames.extract import remove_chroma_background_ycbcr, extract_component_images
from sprite_gen.gen import generate_image
from sprite_gen.spec.layout import raw_rel
from sprite_gen.spec.runio import load_request

k = int(sys.argv[1]); note = sys.argv[2]
request = load_request(D); chroma = tuple(request['chroma_key']['rgb'])
raw = D / raw_rel(request, 'run'); strip = Image.open(raw).convert('RGBA')
a, b = I.aligned_pair_on_chroma(strip, 8, (k - 1) % 8, (k + 1) % 8, chroma)
work = Path(tempfile.mkdtemp(prefix='key6-'))
try:
    a.save(work / 'a.png'); b.save(work / 'b.png'); G.draw_pose(2 * k, a.size).save(work / 'g.png')
    generate_image('codex', I.tween_prompt(request, 0.5) + GUIDE_TEXT + ' ' + note, work / 'mid.png',
                   refs=[work / 'a.png', work / 'b.png', work / 'g.png'])
    mid = I.normalize_tween_scale(Image.open(work / 'mid.png').convert('RGB'), a, b, chroma)
finally:
    shutil.rmtree(work, ignore_errors=True)
mid.save(D / 'raw' / f'key{k}_fix.png')
# paste the figure (chroma removed) into slot k, bottom-aligned with the slot's old figure
fig = remove_chroma_background_ycbcr(mid.convert('RGBA'), chroma); fig = fig.crop(fig.getbbox())
sw = strip.width / 8; x0, x1 = int(round(k * sw)), int(round((k + 1) * sw))
old = remove_chroma_background_ycbcr(strip.crop((x0, 0, x1, strip.height)), chroma); ob = old.getbbox()
slot = Image.new('RGBA', (x1 - x0, strip.height), chroma + (255,))
left = max(2, min(slot.width - fig.width - 2, (ob[0] + ob[2]) // 2 - fig.width // 2))
slot.alpha_composite(fig, (left, ob[3] - fig.height))
out = strip.copy(); out.paste(slot, (x0, 0)); out.convert('RGB').save(raw)
print('key', k, 'replaced; figure', fig.size, 'slot', slot.size)
with open(D / 'qa-notes.md', 'a', encoding='utf-8') as f:
    f.write(f"- run: key {k} redrawn as the guided in-between of keys {(k - 1) % 8} and {(k + 1) % 8} (gait_guide phase {2 * k}; "
            f"note: {note}) and pasted into slot {k} of raw/run.png (key_fix_v6.py; raw/key{k}_fix.png)\n")
