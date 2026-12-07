#!/bin/sh
# Rebuild derived/run16 for run v6: interleave keys + in-betweens, match sizes, set key 8 by its contact height, clear halos.
set -e
cd "$(dirname "$0")"
PYTHONIOENCODING=utf-8 PYTHONUTF8=1 python make_cycle16.py v6_run run
python relscale.py v6_run/derived/run16 8 --apply | tail -1
python - <<'PY'
import json
from PIL import Image
d = 'v6_run/derived/run16'; got = json.load(open(f'{d}/relscale.json'))['relscale'].get('8', 1.0); k = 1.06 / got
p = f'{d}/frame-8.png'; im = Image.open(p).convert('RGBA'); b = im.getbbox(); c = im.crop(b)
c = c.resize((round(c.width * k), round(c.height * k)), Image.LANCZOS); cell = Image.new('RGBA', im.size)
cell.paste(c, ((b[0] + b[2]) // 2 - c.width // 2, b[3] - c.height), c); cell.save(p); print('key 8 net x1.06')
PY
python dehalo.py v6_run/derived/run16/frame-*.png > /dev/null
