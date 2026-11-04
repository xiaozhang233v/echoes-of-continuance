"""Put a redrawn key into the original take strip without touching its neighbours: remove only the old figure's
connected components (those centred in the slot), then composite the new figure bottom-aligned at the old figure's
centre. Usage: <venv python> paste_key_v6.py <take png> <key index> <fix png>  -> writes raw/run.png"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage
HERE = Path(__file__).parent; sys.path.insert(0, str(HERE))
from sprite_gen_paths import SPRITE_GEN_ROOT
sys.path.insert(0, str(SPRITE_GEN_ROOT)); D = HERE / (sys.argv[4] if len(sys.argv) > 4 else "v6_run")
from sprite_gen.frames.extract import remove_chroma_background_ycbcr
take, k, fix = Path(sys.argv[1]), int(sys.argv[2]), Path(sys.argv[3])
CH = (255, 0, 255)
strip = Image.open(take).convert('RGBA'); sw = strip.width / 8
al = np.asarray(remove_chroma_background_ycbcr(strip, CH))[..., 3] > 0
lab, n = ndimage.label(al); old = np.zeros_like(al)
for i, sl in enumerate(ndimage.find_objects(lab), 1):
    cx = (sl[1].start + sl[1].stop) / 2
    if int(cx // sw) == k and (sl[0].stop - sl[0].start) * (sl[1].stop - sl[1].start) > 30: old |= lab == i
ys, xs = np.nonzero(old); ocx, obot = (xs.min() + xs.max()) / 2, ys.max()
erase = ndimage.binary_dilation(old, iterations=3) & ~(al & ~old)        # never erase a neighbour's pixels
arr = np.asarray(strip).copy(); arr[erase] = CH + (255,)
fig = remove_chroma_background_ycbcr(Image.open(fix).convert('RGBA'), CH); fig = fig.crop(fig.getbbox())
if len(sys.argv) > 6:                                                  # optional target height (the row's figures are this tall)
    k = int(sys.argv[6]) / fig.height; fig = fig.resize((round(fig.width * k), int(sys.argv[6])), Image.LANCZOS)
out = Image.fromarray(arr); pos = (int(round(ocx - fig.width / 2)), int(obot + 1 - fig.height))
newa = np.zeros_like(al); fa = np.asarray(fig)[..., 3] > 0
newa[pos[1]:pos[1] + fig.height, pos[0]:pos[0] + fig.width] = fa
print('overlap with neighbours (px):', int((newa & al & ~old).sum()), 'old figure', xs.min(), xs.max(), 'new', pos[0], pos[0] + fig.width)
out.alpha_composite(fig, pos); out.convert('RGB').save(sys.argv[5] if len(sys.argv) > 5 else D / 'raw' / 'run.png')
