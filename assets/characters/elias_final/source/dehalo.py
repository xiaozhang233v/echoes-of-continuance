"""Remove the pale halo left where the generator drew a pink glow behind the waist (chroma spill after keying).
Pale connected components between 25% and 55% of the figure height whose colour is neutral (blue - green above -12;
the pads and scarf are warm, about -24) are refilled from the nearest clean pixel, or cleared where they touch the
outside. Prints the removed components per frame."""
import sys, numpy as np
from pathlib import Path
from PIL import Image
from scipy import ndimage

def clean(path, write=True):
    a = np.asarray(Image.open(path).convert('RGBA')).copy(); r, g, b, al = [a[..., k].astype(int) for k in range(4)]
    ys, xs = np.nonzero(al); top, h = ys.min(), ys.max() - ys.min()
    pale = (al > 0) & (r > 190) & (g > 185) & (b > 180)
    lab, n = ndimage.label(pale); m = np.zeros_like(pale); found = []
    for k, sl in enumerate(ndimage.find_objects(lab), 1):
        comp = lab[sl] == k; area = int(comp.sum()); y = (sl[0].start - top) / h
        c = a[sl][comp][:, :3].astype(int); bg = float(np.median(c[:, 2] - c[:, 1]))
        if area >= 15 and 0.25 <= y <= 0.55 and bg > -12:
            m[sl] |= comp; found.append((sl[1].start, sl[0].start, area))
    if found:
        m = ndimage.binary_dilation(m, iterations=1) & (al > 0) & ~(((r + g + b) < 300) & (al > 200))
        good = (al > 200) & ~m & ~pale
        _, (iy, ix) = ndimage.distance_transform_edt(~good, return_indices=True)
        a[m, :3] = a[iy[m], ix[m], :3]
        edge = ndimage.binary_dilation(al == 0, iterations=2) & m
        a[edge, 3] = 0
        if write: Image.fromarray(a).save(path)
    return found

if __name__ == '__main__':
    for p in sys.argv[1:]:
        if p.startswith('--'): continue
        print(Path(p).name, clean(Path(p), write='--dry' not in sys.argv))
