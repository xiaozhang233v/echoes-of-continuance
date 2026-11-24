"""Preview Present cold-grade variants without rebuilding: grade the built Present pieces into a scratch kit,
compose the target frame there, and lay the variants side by side with the current frame.

usage: python grade_preview.py OUT_DIR VARIANTS.json
VARIANTS.json: {"name": {"grade": {...cold_grade params...}, "mood": {...light_present mood...}}, ...}
"""
import json
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import compose_frame as C  # noqa: E402
import kitlib as K  # noqa: E402
from PIL import Image  # noqa: E402

SRC = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KIT = os.path.dirname(SRC)


def graded_kit(dst, grade):
    pre = os.path.join(dst, 'present')
    os.makedirs(pre, exist_ok=True)
    for fn in os.listdir(os.path.join(KIT, 'present')):
        src = os.path.join(KIT, 'present', fn)
        if fn.endswith('.png'):
            K.save_png(K.cold_grade(Image.open(src), grade), os.path.join(pre, fn))
        else:
            shutil.copyfile(src, os.path.join(pre, fn))
    if not os.path.exists(os.path.join(dst, 'memory')):
        shutil.copytree(os.path.join(KIT, 'memory'), os.path.join(dst, 'memory'))


def main():
    out, spec = sys.argv[1], json.load(open(sys.argv[2], encoding='utf-8'))
    os.makedirs(out, exist_ok=True)
    frames = [('current', os.path.join(KIT, 'previews', 'pre_target_frame.png'))]
    for name, v in spec.items():
        d = os.path.join(out, name)
        graded_kit(d, v['grade'])
        mood = dict(C.MOOD_DEFAULT)
        mood.update({k: tuple(x) if isinstance(x, list) else x for k, x in v.get('mood', {}).items()})
        f = os.path.join(out, f'frame_{name}.png')
        C.frame(d, 'present', f, mood=mood)
        frames.append((name, f))
    ims = [Image.open(f).convert('RGB') for _, f in frames]
    w, h = ims[0].size
    board = Image.new('RGB', (w * 2 + 8, ((len(ims) + 1) // 2) * (h + 8) - 8), (16, 16, 16))
    for i, im in enumerate(ims):
        board.paste(im, ((i % 2) * (w + 8), (i // 2) * (h + 8)))
    board.save(os.path.join(out, 'variants_board.png'))
    print('board:', [n for n, _ in frames])


if __name__ == '__main__':
    main()
