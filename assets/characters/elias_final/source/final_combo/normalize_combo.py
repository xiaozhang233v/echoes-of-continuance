"""Offline, measurement-only combo audit. Run with sprite-gen's venv Python.

Only writes combo_scale.json, normalized/*.png and the three consistency files.
Landmarks below are reviewed on 2048-wide previews, converted to native pixels.
They are observations of visible artwork, not inferred hidden weapon geometry.
"""
import hashlib
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[4]
SOURCE = HERE.parent
DESIGN = SOURCE.parent / 'design'
sys.path.insert(0, str(ROOT / 'output/tools/sprite-gen'))
from sprite_gen.frames.extract import connected_components, component_group_image

K = 1306 / 86 * 88 / 120  # pix_rows.K, ELIAS_BH=120; never use 120 / crouched bbox.
ROWS = {'a': range(1, 7), 'b': range(2, 7), 't': range(2, 5), 'c': range(2, 7)}
NAMES = dict(head_h='Head height', head_w='Head width', torso='Shoulder to hip', boot='Boot length',
             length='Weapon length', hub='Hub', blade='Blade thickness', grip='Grip')
TOL = dict(head_h=3, head_w=3, torso=6, boot=6, length=5, hub=5, blade=8)

# head ROI, shoulder->hip, heel->toe, cap->tip, hub diameter, blade band,
# cap->grip receiver. Coordinates are in a 2048-wide preview, NOT equal cells.
# None means genuinely occluded; no completed or invented hidden geometry.
LANDMARKS = {
 'a1': [(145,158,226,241), (113,249,139,379), (56,573,126,576), (37,199,157,88), (104,136,117,160), (115,96,128,112), (37,199,100,154)],
 'a2': [(505,163,581,244), (485,248,466,378), (358,570,423,572), None, (503,161,504,181), (480,127,470,141), None],
 'a3': [(804,177,890,254), (800,259,784,386), (852,568,933,569), None, (874,312,874,339), (931,332,922,348), None],
 'a4': [(1151,203,1237,282), (1188,296,1137,416), (1222,559,1300,561), None, (1302,406,1302,433), (1357,428,1346,445), None],
 'a5': [(1504,192,1593,273), (1480,274,1528,408), (1617,567,1694,568), None, None, (1457,382,1462,398), None],
 'a6': [(1866,188,1956,270), (1935,280,1881,403), (1935,570,2015,571), None, None, (1785,348,1785,372), None],
 'b2': [(476,173,549,246), (470,258,477,368), (491,507,566,509), (477,327,344,366), (415,334,415,357), (378,329,385,346), (477,327,432,341)],
 'b3': [(788,177,863,250), (800,264,777,366), (858,503,930,507), (854,315,999,270), (902,286,925,279), (948,261,951,274), (854,315,900,294)],
 'b4': [(1126,184,1200,252), (1163,268,1137,374), (1217,504,1291,505), (1236,281,1390,276), (1285,275,1307,275), (1358,264,1358,282), (1236,281,1278,282)],
 'b5': [(1487,180,1558,250), (1491,262,1491,367), (1567,501,1637,501), None, (1527,298,1550,285), (1600,280,1600,294), None],
 'b6': [(1845,172,1919,247), (1807,266,1835,371), (1916,502,1985,502), (1807,304,1683,310), (1749,296,1749,316), (1710,286,1713,302), (1807,304,1769,307)],
 't2': [(747,140,858,240), (747,270,793,419), (833,635,951,638), (727,225,575,146), (649,192,676,192), (580,135,597,150), (727,225,681,199)],
 't3': [(1140,142,1245,235), (1211,273,1263,413), (1152,638,1247,641), (1321,290,1276,55), (1282,179,1310,179), (1254,72,1259,93), (1321,290,1301,197)],
 't4': [(1648,141,1754,234), (1719,243,1787,400), (1666,638,1764,640), (1862,155,1632,68), (1754,96,1754,124), (1649,39,1662,60), (1862,155,1771,119)],
 'c2': [(473,194,565,272), (475,252,479,393), (340,569,405,572), (398,245,462,95), (413,171,440,171), (441,97,438,116), (398,245,423,183)],
 'c3': [(781,216,863,288), (790,307,767,399), (839,560,911,561), (877,299,938,124), None, (926,128,920,147), None],
 'c4': [(1165,267,1249,346), (1160,351,1104,435), (1151,560,1222,560), (1176,475,1363,515), (1240,503,1268,503), (1303,491,1296,510), (1176,475,1240,494)],
 'c5': [(1500,232,1587,312), (1497,332,1454,434), (1521,557,1595,557), (1485,476,1675,531), (1549,510,1577,510), (1618,503,1610,524), (1485,476,1552,500)],
 'c6': [(1834,173,1914,254), (1825,285,1829,407), (1874,566,1949,568), (1790,404,1961,450), (1845,432,1872,432), (1908,419,1900,439), (1790,404,1842,424)],
}

# Visible weapon silhouette polygons; the second list removes the occluding hand.
# These are extraction masks for the diagnostic sheet only, never local edits.
WEAPONS = {
 'a1': ([(27,197),(83,151),(86,111),(130,80),(152,80),(172,101),(180,129),(148,158),(116,178),(99,171),(47,213)], [(56,170),(74,157),(93,161),(97,173),(78,193),(59,192)]),
 'a2': ([(425,146),(432,119),(456,108),(510,146),(500,160),(520,181),(544,198),(534,214),(497,194),(486,183)], [(506,184),(525,186),(539,198),(534,211),(514,208),(500,197)]),
 'a3': ([(816,284),(842,284),(860,299),(880,294),(927,326),(978,357),(976,380),(960,397),(935,403),(900,383),(875,365),(878,349),(854,336)], [(816,290),(835,287),(858,298),(865,309),(850,323),(830,317)]),
 'a4': ([(1268,378),(1290,385),(1309,391),(1354,422),(1395,451),(1384,477),(1363,493),(1341,491),(1303,465),(1305,448),(1283,438),(1277,421)], [(1263,381),(1280,380),(1296,393),(1291,409),(1276,418),(1259,402)]),
 'a5': ([(1417,389),(1458,378),(1495,372),(1491,389),(1493,415),(1430,434),(1417,419)], []),
 'a6': ([(1747,348),(1835,348),(1833,366),(1827,379),(1833,397),(1752,402),(1741,384)], []),
 'b2': ([(342,352),(350,339),(397,325),(417,324),(434,334),(470,319),(479,333),(438,350),(425,370),(372,391),(352,384)], [(433,328),(455,321),(463,337),(444,347),(430,346)]),
 'b3': ([(851,311),(883,294),(899,277),(924,267),(984,252),(999,260),(1001,278),(989,291),(920,307),(901,301),(861,325)], [(861,292),(881,286),(900,292),(903,306),(883,316),(863,311)]),
 'b4': ([(1236,269),(1278,269),(1283,257),(1316,260),(1386,265),(1393,273),(1391,285),(1308,293),(1280,293),(1235,292)], [(1235,272),(1266,270),(1280,277),(1278,290),(1255,298),(1238,291)]),
 'b5': ([(1525,278),(1560,277),(1642,282),(1637,306),(1616,321),(1574,325),(1535,317),(1523,307)], []),
 'b6': ([(1682,312),(1690,294),(1737,280),(1755,287),(1769,299),(1806,296),(1810,309),(1770,320),(1763,329),(1700,340),(1686,333)], [(1769,297),(1785,293),(1799,296),(1800,311),(1781,317),(1771,312)]),
 't2': ([(558,177),(567,150),(589,128),(611,123),(644,139),(669,162),(685,178),(689,193),(734,217),(730,236),(676,214),(655,216)], [(682,191),(702,191),(721,203),(718,224),(698,229),(681,214)]),
 't3': ([(1238,70),(1266,55),(1296,60),(1317,80),(1324,157),(1318,174),(1321,194),(1310,209),(1329,283),(1309,294),(1297,222),(1277,204),(1274,176),(1253,162)], [(1275,204),(1293,191),(1315,201),(1321,216),(1304,234),(1280,226)]),
 't4': ([(1615,88),(1626,55),(1653,29),(1682,26),(1711,40),(1718,55),(1748,72),(1765,91),(1779,106),(1869,143),(1865,166),(1780,135),(1757,142),(1720,132)], [(1758,102),(1772,95),(1802,107),(1810,132),(1779,142),(1754,127),(1812,117),(1832,120),(1852,134),(1845,148),(1820,142)]),
 'c2': ([(390,239),(410,184),(408,169),(405,158),(426,111),(446,94),(469,95),(495,111),(501,125),(491,145),(478,137),(463,167),(443,184),(412,251)], [(401,220),(410,206),(431,216),(431,236),(413,244),(396,234)]),
 'c3': ([(892,128),(910,116),(931,124),(956,135),(971,152),(951,203),(934,224),(919,230),(913,251),(893,245),(899,226),(893,210),(913,160),(906,153)], [(890,231),(900,216),(922,220),(925,234),(913,250),(894,246)]),
 'c4': ([(1196,482),(1238,489),(1250,476),(1285,481),(1366,507),(1362,530),(1346,552),(1326,561),(1294,552),(1265,535),(1239,525),(1233,510),(1199,503)], [(1198,478),(1217,475),(1232,485),(1236,498),(1216,505),(1200,500)]),
 'c5': ([(1516,482),(1550,492),(1562,487),(1593,492),(1681,518),(1678,542),(1660,562),(1633,570),(1591,548),(1567,533),(1550,530),(1542,514),(1518,507)], [(1516,479),(1535,477),(1551,486),(1553,499),(1537,509),(1519,502)]),
 'c6': ([(1787,394),(1829,408),(1842,409),(1862,405),(1896,414),(1969,438),(1965,459),(1950,480),(1926,491),(1891,476),(1862,457),(1844,452),(1838,437),(1790,415)], [(1814,400),(1834,397),(1849,407),(1851,422),(1834,432),(1817,422)]),
}

# Head-only clipping: remove scarf/neck at the rear lower corner of the ROI.
# c2 has a glove above/back of its skull; a2's rear skull is genuinely hidden.
HEAD_CLIP = [(0.10,0),(1,0),(1,1),(.65,1),(.23,.73),(0,.65),(0,.30)]


def head_contour(image, roi, frame_id=None):
    x0,y0,x1,y1 = map(round, roi)
    crop = image.crop((x0,y0,x1,y1))
    mask = Image.new('L',crop.size)
    polygon = HEAD_CLIP
    if frame_id == 'c2':
        polygon = [(.32,.05),(1,.05),(1,1),(.65,1),(.30,.73),(0,.48)]
    ImageDraw.Draw(mask).polygon([(round(x*crop.width),round(y*crop.height)) for x,y in polygon],fill=255)
    alpha = (np.asarray(crop)[...,3] > 127) & (np.asarray(mask)>0)
    ys,xs = np.nonzero(alpha)
    return dict(head_h=float(ys.max()-ys.min()+1),head_w=float(xs.max()-xs.min()+1)), float(y0+ys.min())


def gray(image):
    a = np.asarray(image.convert('RGBA'), dtype=np.float32) / 255
    return (a[..., :3] * a[..., 3:] + .83 * (1 - a[..., 3:])) @ [.3, .59, .11]


def ncc(source, template):
    """Valid normalized correlation, FFT numerator and summed-area denominator."""
    h, w = template.shape
    if h > source.shape[0] or w > source.shape[1]:
        return -1., (0, 0)
    t = template - template.mean()
    shape = tuple(np.array(source.shape) + np.array(t.shape) - 1)
    corr = np.fft.irfft2(np.fft.rfft2(source, s=shape) *
                        np.fft.rfft2(t[::-1, ::-1], s=shape), s=shape)
    corr = corr[h-1:source.shape[0], w-1:source.shape[1]]
    def area_sum(v):
        s = np.pad(v.cumsum(0).cumsum(1), ((1, 0), (1, 0)))
        return s[h:, w:] - s[:-h, w:] - s[h:, :-w] + s[:-h, :-w]
    variance = area_sum(source * source) - area_sum(source) ** 2 / (h * w)
    score = corr / np.sqrt(np.maximum(variance, 1e-9) * max((t*t).sum(), 1e-9))
    pos = np.unravel_index(score.argmax(), score.shape)
    return float(score[pos]), (int(pos[1]), int(pos[0]))


def head_match(image, roi, templates, k_hint):
    """pix_rows template/rotations, fixscale coarse-to-fine, restricted to head ROI.

    Fit isotropically; anatomical width/height are measured separately below.
    Matching happens at native resolution, including a subpixel .0025 fine grid.
    """
    x0, y0, x1, y1 = roi
    pad = round((y1-y0)*.28)
    box = tuple(map(int, (x0-pad, y0-pad, x1+pad, y1+pad)))
    g = gray(image.crop(box))
    best = (-1., k_hint, 0, (0, 0), (0, 0))
    def search(scales):
        nonlocal best
        for angle, tpl in templates:
            for k in scales:
                size = (max(2, round(tpl.width*k)), max(2, round(tpl.height*k)))
                score, pos = ncc(g, np.asarray(tpl.resize(size, Image.Resampling.BOX)))
                if score > best[0]:
                    best = (score, float(k), angle, pos, size)
    search(np.arange(k_hint*.72, k_hint*1.28 + .001, .01))
    search(np.arange(best[1]-.0125, best[1]+.013, .0025))
    score, k, angle, pos, size = best
    return dict(score=score, scale=k, angle=angle,
                box=[box[0]+pos[0], box[1]+pos[1], size[0], size[1]])


def split_row(row):
    path = HERE / 'rows/raw' / f'combo_{row}_c2.png'
    src = Image.open(path).convert('RGBA')
    assert src.size == (2172,724), 'Review hardcoded landmarks before using different artwork'
    a = np.array(src)
    rgb = a[..., :3].astype(int)
    key = (np.minimum(rgb[..., 0], rgb[..., 2])-rgb[..., 1] > 60) & (rgb[..., 0] > 100) & (rgb[..., 2] > 100)
    cyan = (rgb[..., 1] > rgb[..., 0]+35) & (rgb[..., 2] > rgb[..., 0]+35) & (rgb[..., 1] > 140)
    a[key, 3] = 0
    a[key, :3] = 0
    assert np.all(a[..., 3][cyan] == 255), 'Cyan light lost in keying'
    cut = Image.fromarray(a)
    comps = connected_components(cut)
    large = sorted([c for c in comps if c['area'] > 1000], key=lambda c: c['center_x'])
    assert len(large) == (4 if row == 't' else 6), (row, len(large))
    groups = [[c] for c in large]
    for c in comps:
        if c['area'] > 1000:
            continue
        x0,y0,x1,y1 = c['bbox']
        distances = []
        for b in large:
            bx0,by0,bx1,by1 = b['bbox']
            distances.append(math.hypot(max(bx0-x1,x0-bx1,0), max(by0-y1,y0-by1,0)))
        groups[int(np.argmin(distances))].append(c)
    assert sum(c['area'] for g in groups for c in g) == np.count_nonzero(a[..., 3])
    result = {}
    for i in ROWS[row]:
        g = groups[i-1]
        origin = (min(c['bbox'][0] for c in g), min(c['bbox'][1] for c in g))
        im = component_group_image(cut, g, padding=0)
        result[f'{row}{i}'] = (im, origin, src.width / 2048)
    return result, dict(components=len(large), cyan_pixels=int(cyan.sum()), cyan_lost=0,
                        foreground_pixels=int(np.count_nonzero(a[..., 3])))


def length(points):
    return math.hypot(points[2]-points[0], points[3]-points[1])


def landmarks_local(frame_id, origin, ratio):
    values = []
    for points in LANDMARKS[frame_id]:
        values.append(None if points is None else
                      [float(v*ratio - origin[i % 2]) for i, v in enumerate(points)])
    return values


def measure(image, points, templates, k_hint, frame_id=None):
    head = head_match(image, points[0], templates, k_hint)
    # Visible hair-top/chin and occiput/nose extents; scan only the reviewed ROI.
    # ROI lower edge is the chin boundary (neck/scarf are excluded by annotation).
    metrics, head['contour_top'] = head_contour(image, points[0], frame_id)
    for name, p in zip(('torso','boot','length','hub','blade','grip'), points[1:]):
        metrics[name] = None if p is None else length(p)
    return metrics, head


def resize_uniform(image, factor):
    # One scalar inverse transform, NOT separate rounded width/height factors.
    return image.transform((math.ceil(image.width*factor), math.ceil(image.height*factor)),
                           Image.Transform.AFFINE, (1/factor,0,0,0,1/factor,0),
                           resample=Image.Resampling.BICUBIC)


def self_check():
    rng = np.random.default_rng(17)
    a = rng.normal(size=(30, 34))
    score, xy = ncc(a, a[8:17, 12:23])
    assert xy == (12, 8) and abs(score-1) < 1e-8
    # Components whose x extents overlap must remain separate and lossless.
    test = Image.new('RGBA', (20,20))
    d = ImageDraw.Draw(test)
    d.rectangle((1,1,12,3),fill='cyan'); d.rectangle((6,10,18,13),fill='white')
    cs = connected_components(test)
    assert len(cs) == 2 and sum(c['area'] for c in cs) == 88
    print('self-check: NCC location and overlapping-x components passed', flush=True)


def weapon_mask(frame_id, image, origin, ratio):
    mask = Image.new('L', image.size)
    draw = ImageDraw.Draw(mask)
    for polygon, color in zip(WEAPONS[frame_id], (255, 0)):
        if polygon:
            draw.polygon([(round(x*ratio-origin[0]), round(y*ratio-origin[1])) for x,y in polygon], fill=color)
    caps = {'c3':[(879,277),(896,279),(889,305),(871,301)],
            'c4':[(1171,471),(1197,475),(1200,489),(1180,484)],
            'c5':[(1481,471),(1506,477),(1509,489),(1485,484)]}
    if frame_id in caps:
        draw.polygon([(round(x*ratio-origin[0]),round(y*ratio-origin[1])) for x,y in caps[frame_id]],fill=255)
    a = np.array(image)
    a[..., 3] = np.minimum(a[..., 3], np.asarray(mask))
    # Discard only diagnostic-mask specks; normalized full frames stay lossless.
    visible = Image.fromarray(a)
    for comp in connected_components(visible):
        if comp['area'] < 30:
            ix = np.asarray(comp['pixels'])
            a[ix//image.width, ix%image.width, 3] = 0
    return Image.fromarray(a)


def draw_sheets(records, idle, density):
    """Shared art density, feet registration and hub registration, no pose-height fit."""
    font_path = Path('C:/Windows/Fonts/msyh.ttc')
    font = ImageFont.truetype(str(font_path), 16) if font_path.exists() else ImageFont.load_default()
    small = ImageFont.truetype(str(font_path), 13) if font_path.exists() else font
    z, cw, ch = 2, 320, 410
    sheet = Image.new('RGB', (cw*7, ch*4+70), '#202c35')
    d = ImageDraw.Draw(sheet)
    d.text((12,8), '120 px art density · 2× display · green=120px standing line · yellow=current crown · blue=soles',font=font,fill='white')
    d.text((12,32), 'Single scale across the image. Crouches retain their height. Head box=template match. Cyan=shoulder-to-hip/boot landmarks.',font=small,fill='#c4d2df')
    weapons = Image.new('RGB', (cw*7, 280*4+70), '#202c35')
    wd = ImageDraw.Draw(weapons)
    wd.text((12,8),'Visible weapon areas · 120 px art density / 2× display · cross=hub center · original orientation',font=font,fill='white')
    wd.text((12,32),'P=perspective: length/grip excluded from deviation checks. O=occlusion. O*=hidden hub, approximated from the receiver and excluded from center comparisons.',font=small,fill='#c4d2df')
    for row_index, row in enumerate(ROWS):
        ground = 70+row_index*ch+ch-24
        # Manifest frames include generous transparent margins; crop for display.
        ibox = idle.getbbox()
        ref = idle.crop(ibox).resize(((ibox[2]-ibox[0])*z,(ibox[3]-ibox[1])*z),Image.Resampling.NEAREST)
        sheet.paste(ref, ((cw-ref.width)//2,ground-ref.height),ref)
        d.text((10,70+row_index*ch+6),'idle_armed baseline',font=font,fill='white')
        d.line((0,ground-120*z,cw,ground-120*z),fill='#65d998',width=2)
        d.line((0,ground,cw,ground),fill='#81b3e6',width=2)
        # Existing idle weapon only, clipped above the hip/hand by a reviewed polygon.
        mask = Image.new('L',idle.size)
        ImageDraw.Draw(mask).polygon([(105,76),(116,79),(120,79),(145,87),(145,93),(139,99),(125,94),(119,90),(116,85),(105,81)],fill=255)
        ia = np.array(idle); ia[...,3] = np.minimum(ia[...,3],np.asarray(mask))
        wi = Image.fromarray(ia).resize((idle.width*z,idle.height*z),Image.Resampling.NEAREST)
        center = (cw//2,70+row_index*280+145)
        weapons.paste(wi,(center[0]-122*z,center[1]-84*z),wi)
        wd.text((10,70+row_index*280+5),'idle_armed',font=font,fill='white')
        wd.line((center[0]-7,center[1],center[0]+7,center[1]),fill='#fae282')
        wd.line((center[0],center[1]-7,center[0],center[1]+7),fill='#fae282')
        for col, r in enumerate([r for r in records if r['id'][0] == row],1):
            im = Image.open(HERE/r['output']).convert('RGBA')
            f = z/density
            mini = resize_uniform(im,f)
            left = col*cw+(cw-mini.width)//2
            top = ground-mini.height
            sheet.paste(mini,(left,top),mini)
            d.line((col*cw,ground-120*z,(col+1)*cw,ground-120*z),fill='#65d998',width=1)
            d.line((col*cw,ground,(col+1)*cw,ground),fill='#81b3e6',width=1)
            points = r['landmarks_after']
            head_top = top+round(r['head_after']['contour_top']*f)
            d.line((col*cw+8,head_top,(col+1)*cw-8,head_top),fill='#fae282',width=1)
            box = r['head_after']['box']
            d.rectangle((left+box[0]*f,top+box[1]*f,left+(box[0]+box[2])*f,top+(box[1]+box[3])*f),outline='#e3bfef')
            for p in points[1:3]:
                d.line((left+p[0]*f,top+p[1]*f,left+p[2]*f,top+p[3]*f),fill='#7cffff',width=2)
            flag = (' P' if r['perspective'] else '')+(' O' if r['occluded'] else '')
            label = f"{r['id']}{flag}  ×{r['factor']:.3f}"
            d.text((col*cw+10,70+row_index*ch+6),label,font=font,fill='white')
            d.text((col*cw+10,70+row_index*ch+28),f"Head template error {r['head_error_pct']:+.2f}%",font=small,fill='#c4d2df')
            orig, origin, ratio = r['_source']
            weapon = weapon_mask(r['id'],orig,origin,ratio)
            weapon = resize_uniform(weapon,r['factor']*z/density)
            p = r['landmarks_before'][4]
            hidden = p is None
            if hidden:
                # Explicitly approximate; no fabricated measured hub diameter.
                x,y = {'a5':(1491,396),'a6':(1830,373),'c3':(909,217)}[r['id']]
                cx,cy = x*ratio-origin[0],y*ratio-origin[1]
            else:
                cx,cy = (p[0]+p[2])/2,(p[1]+p[3])/2
            center=(col*cw+cw//2,70+row_index*280+145)
            wf = r['factor']*z/density
            weapons.paste(weapon,(round(center[0]-cx*wf),round(center[1]-cy*wf)),weapon)
            wd.text((col*cw+10,70+row_index*280+5),r['id']+(' P' if r['perspective'] else '')+(' O*' if hidden else ' O' if r['occluded'] else ''),font=font,fill='white')
            wd.line((center[0]-8,center[1],center[0]+8,center[1]),fill='#fae282')
            wd.line((center[0],center[1]-8,center[0],center[1]+8),fill='#fae282')
    sheet.save(HERE/'consistency-sheet.png')
    weapons.save(HERE/'consistency-weapon.png')


def deviation(value, baseline):
    return (value/baseline-1)*100


def violations(record, baseline, density):
    result = {}
    for name, tolerance in TOL.items():
        value = record['after'][name]
        if value is None or name in record['excluded_metrics'] or (name == 'length' and record['perspective']):
            continue
        delta = deviation(value/density,baseline[name])
        if abs(delta) > tolerance:
            result[name] = delta
    return result


def recommendation(r):
    bad = r['violations']
    if r['id'] == 'a2':
        return 'The hand obscures the head and the scale is provisional. Check against an unobscured head or adjacent pose before deciding whether to regenerate the character and weapon.'
    if any(n in bad for n in ('head_h','head_w','torso','boot')):
        return 'The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them.'
    if r['occluded']:
        return 'Occluded measurements cannot pass. Add a reference of the same pose with a visible hub/grip before deciding whether to rescale locally or regenerate.'
    weapon = [deviation(r['after'][n]/r['_density'],r['_baseline'][n]) for n in ('length','hub','blade')
              if r['after'][n] is not None and not(n == 'length' and r['perspective'])]
    if bad and weapon and max(weapon)-min(weapon) <= 8:
        return 'Weapon dimensions deviate in similar directions. Try uniform local weapon scaling about the grip point, then remeasure.'
    if weapon:
        return 'Weapon proportions differ internally. Uniform local scaling is insufficient. Regenerate this frame using the same weapon reference.'
    return 'Measured dimensions are within tolerance. Recheck perspective and obscured grips.'


def write_report(records, baseline, density, calibration, split_stats, source_hashes):
    lines = ['# Three-hit attack size and shape consistency check', '',
             'This pass only split, measured and uniformly scaled whole frames. No drawings were redrawn, weapons scaled independently or files written to `game/`.', '',
             '## Measurement method and reproduction', '',
             '`output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_combo/normalize_combo.py`', '',
             '- 19 frames: a1–a6, b2–b6, t2–t4 and c2–c6, all from the specified c2 original artwork. sprite-gen split connected components, sorted by center from left to right and retained small components. Uniform-width slicing was avoided.',
             '- Magenta was removed using the difference between red/blue and green. Pixel comparison before and after keying found no loss of cyan light-strip pixels.',
             f'- Reused the key-A `[103:282,400:640]` head template from pix_rows, five rotation angles and the 0.0025 fine search from fixscale_final. Search was restricted to manually checked head ROIs. Existing Pillow/NumPy and sprite-gen were sufficient, without downloads or installation.',
             f'- `K={K:.9f}` key-A high-resolution pixels/art pixel. In `scale_final_v3.json` stow={calibration["stow_scale"]:.9f}, giving a common review density D={density:.9f} high-resolution pixels/art pixel. Uncorrected measurements also use D and describe sizes before normalization, not in-game sizes.',
             '- The target is the head-template match scale in game idle_armed frame 0. Pose differences preclude forcing every bounding box to 120px tall. Each frame uses one scalar and bicubic affine resampling, without independent width and height fitting.',
             '- Head-template scale drives the overall correction. Head height and width are measured separately from the alpha bounds of the manual head ROI, crown to chin and rear skull to nose, including hair tips. A polygon excludes the scarf/neck below and behind. The 179×240 template is a matching window, not a head-size measurement. The hand obscures the back of the head in a2, so its width is only a visible lower bound, excluded from deviation checks. Its entire scale is provisional.',
             '- Shoulder-to-hip length is the projected straight-line distance from the visible near shoulder joint to the estimated hip joint. Boot length runs from heel to toe on the clearer boot along its sole, excluding shaft height. Torso rotation changes 2D projection, so excessive deviation flags a review rather than proving a change in 3D bone length.',
             '- Weapon length runs from the center of the end cap to the farthest cutter tip. Hub size is the largest visible diameter of the outer ring. Blade thickness is the distance between the marked inner and outer edges of the solid blade band, excluding the whole-weapon bounds and unobservable 3D plate thickness. Grip length spans the cap to the receiver, including the portion under the hand, and is measured only when both ends are visible.',
             '- b2–b5 show perspective: total length and grip are recorded as projections, with **no total-length deviation judgment**. Compare only the hub and visible blade thickness. The cap/receiver is obscured in a2–a6 and b5, and the hub in a5/a6/c3. Uncertain measurements are N/A. Both ends remain visible in c3, allowing total length to be measured.',
             '- Body and weapon endpoints are manually annotated and available in LANDMARKS and the JSON. Typical endpoint uncertainty is about ±2 preview pixels, shoulder/hip about ±4, and the curved cutter tip about ±2–4. For thin blades and small hubs the uncertainty can exceed tolerance. A ±1 art-pixel head box error is about 5%. Percentages are nominal and borderline items need visual review. The script assumes this fixed set of originals; new art needs its annotations rechecked.',
             '- After correction, reopen each output PNG, repeat head-template matching and scan the silhouette again. Recalculate the remaining distances after mapping the endpoints through the same transform. This remeasures geometry with the existing joint and weapon annotations.', '',
             '## Baseline', '',
             '| Item | Primary idle/key-A baseline (art px) | Tolerance |', '|---|---:|---:|']
    for n,v in baseline.items():
        lines.append(f'| {NAMES[n]} | {v:.3f} | {"±"+str(TOL[n])+"%" if n in TOL else "Unspecified in task; recorded only"} |')
    lines += ['', f'Game idle_armed frame: 228×135. Head-template correlation: {calibration["idle_match"]["score"]:.3f}. Target template scale: {calibration["target_scale"]:.6f}.',
              'The primary body and weapon baselines use clear key-A endpoints divided by K. Game pixel outlines have a 1px stroke and quantization. Separate idle/stow measurements show the quantization differences without treating them as precise deformations.', '',
              '### Game pixel baseline check', '',
              '| Asset | Head height | Head width | Shoulder to hip | Boot length | Weapon length | Hub | Blade thickness | Grip |',
              '|---|---:|---:|---:|---:|---:|---:|---:|---|']
    for name, data in calibration['game_checks'].items():
        lines.append('| '+name+' | '+' | '.join(f'{data[n]:.2f}' if data[n] is not None else 'Occluded' for n in NAMES)+' |')
    lines += ['', 'Units are art px. The head uses an independent silhouette scan. Other measurements use manual endpoints on enlarged game frames, with roughly ±1px uncertainty for head/boot/weapon endpoints and ±2px for joints. Frame 2 of stow (zero-based) is stow_0; the first two are transitions. A 7–8px hub cannot resolve a 5% error, so pixel edges provide no precise hub threshold for the high-resolution art.', '',
              '### S2 design shape differences', '',
              'The separate S2 weapon art has no character scale. Match its 184px outer ring to the 72px key-A hub. S2 length is about 1300px → 45.68 art px, compared with about 39.69 for key-A (S2 about +15.1%). The upper S2 blade branch is about 90.4px → 3.18 art px, versus about 4.50 for key-A (about −29.5%). These reference shapes differ. Combining individual dimensions would create a nonexistent standard. The report uses key-A, the actual game source, as its primary reference and S2 as a design cross-check.', '',
              '## Normalization results', '',
              '| Frame | Factor | Template correlation before → after | Corrected template scale error | Status |', '|---|---:|---:|---:|---|']
    for r in records:
        status=('Perspective ' if r['perspective'] else '')+('Occluded ' if r['occluded'] else '')+('Head confidence low, provisional' if r['id']=='a2' else '')
        lines.append(f'| {r["id"]} | {r["factor"]:.6f} | {r["head_before"]["score"]:.3f} → {r["head_after"]["score"]:.3f} | {r["head_error_pct"]:+.2f}% | {status or "Side / oblique view"} |')
    lines += ['', 'Each cell gives **before: high-res px / art px (deviation) → after: high-res px / art px (deviation)**. Red 🔴 indicates nominal tolerance exceeded. There is no task threshold for grip length.', '']
    for title, cols in [('Head and body',('head_h','head_w','torso','boot')),('Weapon',('length','hub','blade','grip'))]:
        lines += [f'## {title}', '', '| Frame | '+' | '.join(NAMES[n] for n in cols)+' |', '|---|'+'---|'*len(cols)]
        for r in records:
            cells=[]
            for n in cols:
                vals=[]
                for stage in ('before','after'):
                    value=r[stage][n]
                    if value is None:
                        vals.append('N/A (Occluded)'); continue
                    art=value/density
                    if n in r['excluded_metrics']:
                        vals.append(f'{value:.1f} / {art:.2f} (occluded, visible lower bound)'); continue
                    if r['perspective'] and n in ('length','grip'):
                        vals.append(f'{value:.1f} / {art:.2f} (perspective, deviation excluded)'); continue
                    delta=deviation(art,baseline[n])
                    label=f'{value:.1f} / {art:.2f} ({delta:+.1f}%)'
                    if n in TOL and abs(delta)>TOL[n]:
                        label=f'<span style="color:#d1242f">🔴 {label}</span>'
                    vals.append(label)
                cells.append(' → '.join(vals))
            lines.append('| '+r['id']+' | '+' | '.join(cells)+' |')
        lines.append('')
    ranked=sorted(records,key=lambda r:max((abs(v)/TOL[n] for n,v in r['violations'].items()),default=0),reverse=True)
    lines += ['## Frames still outside tolerance and suggested follow-up', '',
              'Ranked by the maximum "absolute deviation / tolerance for that metric". This measures deviation and carries no aesthetic score. Thin-blade results are particularly sensitive to annotation error and viewing angle.', '',
              '| Frame | Metrics still outside tolerance | Recommendation |','|---|---|---|']
    for r in ranked:
        bad='; '.join(f'{NAMES[n]} {v:+.1f}%' for n,v in r['violations'].items()) or 'No measured tolerance exceeded'
        lines.append(f'| {r["id"]} | {bad} | {recommendation(r)} |')
    lines += ['', '## Five worst frames', '']
    for r in ranked[:5]:
        lines.append(f'- **{r["id"]}**: '+ '; '.join(f'{NAMES[n]} {v:+.1f}%' for n,v in r['violations'].items())+'.'+recommendation(r))
    max_error=max(abs(r['head_error_pct']) for r in records)
    lines += ['', '## Overall results and validation', '',
              f'- Across 19 frames, maximum residual after head-template normalization was {max_error:.2f}%. Numerical target ±2%: {"met" if max_error <= 2 else "not met by all frames; see normalization results"}. Occlusion makes a2 provisional. Template agreement does not verify its hidden head. Independent head height and width still differ, so actual head sizes are not all confirmed within ±2%.',
              f'- {sum(bool(r["violations"]) for r in records)}/19 frames still exceed at least one measured tolerance. Uniform whole-frame scaling corrects overall size, leaving internal body and weapon proportions unchanged. The weapon received no independent reshaping.',
              '- Self-checks covered NCC at a known position, connected components with overlapping x ranges, selection of 19 frames, cyan retention, single-scalar affine transforms and reopened output. Input SHA256 hashes matched before and after.',
              '- `consistency-sheet.png` groups actions in four rows, with idle first in each row. All frames use the same 120px density. Overlays mark the 120px standing line, crown, soles and template box.',
              '- `consistency-weapon.png` uses manual masks to isolate visible weapons and exclude hands, without rotating or filling the art. Visible hubs align by center. For a5/a6/c3, O* marks approximate receiver-based positions unsuitable for precise center comparisons. Normal exports omit these diagnostic masks.',
              '- Visual check: open both PNGs after generating them. Append review notes to the end of this report if needed. Rerunning overwrites the notes.', '',
              '### Component extraction', '', '| Row | Main components | Cyan pixels kept | Cyan pixels lost to keying |','|---|---:|---:|---:|']
    for row,s in split_stats.items():
        lines.append(f'| {row} | {s["components"]} | {s["cyan_pixels"]} | {s["cyan_lost"]} |')
    lines += ['', '### Input verification', '']
    for p,h in source_hashes.items():
        lines.append(f'- `{p}`: `{h}`')
    (HERE/'consistency-report.md').write_text('\n'.join(lines)+'\n',encoding='utf-8')
    return [r['id'] for r in ranked[:5]]


def main():
    self_check()
    source_paths = [HERE/'rows/raw'/f'combo_{r}_c2.png' for r in ROWS]
    source_paths += [DESIGN/'identity/key_A_cut.png',DESIGN/'keys/S2_arc_cutter.png',
                     SOURCE/'scale_final_v3.json', ROOT/'game/assets/characters/elias/manifest.json']
    manifest=json.loads(source_paths[-1].read_text(encoding='utf-8'))
    game_dir=ROOT/'game/assets/characters/elias'
    source_paths += [game_dir/manifest['clips'][n]['sheet'] for n in ('idle_armed','stow')]
    hashes={str(p.relative_to(ROOT)).replace('\\','/'):hashlib.sha256(p.read_bytes()).hexdigest() for p in source_paths}
    stow_scale=json.loads((SOURCE/'scale_final_v3.json').read_text())['stow']
    density=K*stow_scale
    key=Image.open(DESIGN/'identity/key_A_cut.png').convert('RGBA')
    tpl=Image.fromarray(gray(key)[103:282,400:640].astype(np.float32))
    templates=[(angle,tpl.rotate(angle,Image.Resampling.BICUBIC,fillcolor=.83)) for angle in (-24,-12,0,12,24)]
    clip=manifest['clips']['idle_armed']
    w,h=clip['frame_size']
    idle=Image.open(game_dir/clip['sheet']).convert('RGBA').crop((0,0,w,h))
    idle_roi=(108,14,128,33)
    idle_match=head_match(idle.resize((w*8,h*8),Image.Resampling.NEAREST),[v*8 for v in idle_roi],templates,8/K)
    target=idle_match['scale']/8*density
    game_checks={}
    for name,index,roi in [('idle_armed',0,idle_roi),('stow_0',2,(112,24,132,41))]:
        c=manifest['clips']['idle_armed' if name=='idle_armed' else 'stow']
        sheet=Image.open(game_dir/c['sheet']).convert('RGBA')
        frame=sheet.crop((index*w,0,(index+1)*w,h))
        alpha=np.asarray(frame.crop(roi))[...,3]>127
        ys,xs=np.nonzero(alpha)
        game_checks[name]=dict(head_h=float(ys.max()-ys.min()+1),head_w=float(xs.max()-xs.min()+1))
    game_checks['idle_armed'].update(torso=length((111.5,40.5,115.5,72.5)),boot=20,
                                    length=length((106.5,75.5,144,85)),hub=7,
                                    blade=length((134,81.5,132,86)),grip=None)
    game_checks['stow_0'].update(torso=length((114.5,48.5,119.5,77.5)),boot=21,
                                length=length((110.5,80.5,150,91)),hub=8,
                                blade=length((138,87.5,136,92)),grip=None)
    # Clear key-A landmarks are less quantized than the ~6px game hub.
    baseline=dict(head_h=game_checks['idle_armed']['head_h'],head_w=game_checks['idle_armed']['head_w'],
                  torso=length((458,390,486,718))/K,boot=length((302,1382,521,1385))/K,
                  length=length((394,775,820,893))/K,hub=72/K,
                  blade=length((680,830,660,876))/K,grip=length((394,775,536,824))/K)
    calibration=dict(stow_scale=stow_scale,idle_match=idle_match,target_scale=target,game_checks=game_checks)
    records=[]; split_stats={}
    (HERE/'normalized').mkdir(exist_ok=True)
    for row in ROWS:
        frames,split_stats[row]=split_row(row)
        for frame_id,(im,origin,ratio) in frames.items():
            points=landmarks_local(frame_id,origin,ratio)
            before,head_before=measure(im,points,templates,(points[0][3]-points[0][1])/190,frame_id)
            factor=target/head_before['scale']
            # Re-measure actual raster; compensate matching/raster quantization once.
            for attempt in range(3):
                output=resize_uniform(im,factor)
                scaled=[[v*factor for v in p] if p else None for p in points]
                output_path=HERE/'normalized'/f'{frame_id}.png'
                output.save(output_path)
                reread=Image.open(output_path).convert('RGBA')
                after,head_after=measure(reread,scaled,templates,target,frame_id)
                error=deviation(head_after['scale'],target)
                if abs(error)<=2 or attempt==2:
                    break
                factor *= target/head_after['scale']
            r=dict(id=frame_id,source=f'rows/raw/combo_{row}_c2.png',source_frame=int(frame_id[1:]),
                   crop_origin=list(origin),output=f'normalized/{frame_id}.png',factor=factor,
                   inverse_affine=[1/factor,0,0,0,1/factor,0],before=before,after=after,
                   head_before=head_before,head_after=head_after,head_error_pct=error,
                   landmarks_before=points,landmarks_after=scaled,
                   perspective=frame_id in ('b2','b3','b4','b5'),occluded=any(p is None for p in points),
                   excluded_metrics=['head_w'] if frame_id=='a2' else [],
                   confidence='provisional_occluded_head' if frame_id=='a2' else 'manual_landmark_estimate',
                   _source=(im,origin,ratio),_density=density,_baseline=baseline)
            r['violations']=violations(r,baseline,density)
            records.append(r)
            print(f"{frame_id}: factor={factor:.5f} head={head_before['score']:.3f}->{head_after['score']:.3f} error={error:+.2f}%",flush=True)
    assert len(records)==19 and [r['id'] for r in records]==list(LANDMARKS)
    draw_sheets(records,idle,density)
    for p in source_paths:
        assert hashlib.sha256(p.read_bytes()).hexdigest()==hashes[str(p.relative_to(ROOT)).replace('\\','/')]
    worst=write_report(records,baseline,density,calibration,split_stats,hashes)
    clean=[{k:v for k,v in r.items() if not k.startswith('_')} for r in records]
    data=dict(schema_version=1,art_height_px=120,annotation_preview_width=2048,source_px_per_art_px=density,
              calibration=calibration,baseline_art_px=baseline,source_sha256=hashes,
              extraction=split_stats,frames=clean,worst_five=worst)
    (HERE/'combo_scale.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print('Done; worst five: '+', '.join(worst),flush=True)


if __name__ == '__main__':
    main()
