"""Rebuild clips from the exported strips + manifest only (what a Godot loader would do) into GIFs and a sheet.
Usage: python preview_export.py <export dir> <out dir> <clip> [clip ...]"""
import json, sys
from pathlib import Path
from PIL import Image, ImageDraw
E = Path(sys.argv[1]); M = json.load(open(E / 'manifest.json', encoding='utf-8')); OUTD = Path(sys.argv[2]); OUTD.mkdir(exist_ok=True)
CW, CH = M['character_canvas']['size']; PX, PY = M['character_canvas']['pivot']
W, H, GX, GY = 320, 200, 160, 160; Z = 2
def frames_of(path, size):
    im = Image.open(E / path).convert('RGBA'); n = im.width // size[0]
    return [im.crop((i * size[0], 0, (i + 1) * size[0], size[1])) for i in range(n)]
rows = []
for name in sys.argv[3:]:
    c = M['clips'][name]; ch = frames_of(c['sheet'], c['frame_size']); v = c.get('vfx')
    vb = frames_of(v['back'], v['frame_size']) if v and 'back' in v else None
    vf = frames_of(v['front'], v['frame_size']) if v and 'front' in v else None
    # timeline in ticks: character frames, then tail frames for the vfx
    ticks = [f['ticks'] for f in c['frames']]; vt = v['frame_ticks'] if v else ticks
    n = max(len(ticks), len(vt)); out, durs = [], []
    for i in range(n):
        st = Image.new('RGBA', (W, H), (30, 40, 45, 255)); d = ImageDraw.Draw(st); d.line([(0, GY), (W, GY)], fill=(90, 140, 150))
        if v:
            vp = v['pivot']
            if vb and i < len(vb): st.alpha_composite(vb[i], (GX - vp[0], GY - vp[1]))
        if i < len(ch): st.alpha_composite(ch[i], (GX - PX, GY - PY))
        elif ch: st.alpha_composite(ch[-1], (GX - PX, GY - PY)) if c['hold_last'] else None
        if v and vf and i < len(vf): st.alpha_composite(vf[i], (GX - v['pivot'][0], GY - v['pivot'][1]))
        d.text((4, 4), f'{name} {i}', fill=(220, 220, 220))
        out.append(st.convert('RGB').resize((W * Z, H * Z), Image.NEAREST)); durs.append((vt if v else ticks)[i] if i < len(vt if v else ticks) else ticks[-1])
    out[0].save(OUTD / f'{name}.gif', save_all=True, append_images=out[1:], duration=[max(20, round(t * 1000 / 60 / 10) * 10) for t in durs], loop=0)
    rows.append(out)
sheet = Image.new('RGB', (W * Z // 2 * max(len(r) for r in rows), H * Z // 2 * len(rows)))
for r, out in enumerate(rows):
    for i, f in enumerate(out): sheet.paste(f.resize((W, H), Image.NEAREST), (i * W, r * H))
sheet.save(OUTD / 'verify_sheet.png'); print(sheet.size)
