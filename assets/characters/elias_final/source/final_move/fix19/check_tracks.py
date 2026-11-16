"""Small, offline measurements for the fix19 preview; no build side effects.

Knees are actual light, low-chroma connected components, selected by reviewed
image-space seeds. Seeds select pixels; they are never returned as measurements.
Hands use visible glove-colour pixels in reviewed local windows because belt and
gloves share a palette. None means unknown/overlapped, never invented occlusion.
The two labels describe image-space branches; anatomy across occlusion is not
recoverable from colour alone. All limitations remain in the returned audit.
"""
from itertools import permutations
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw


# Reviewed on fix18's 48 images. Coordinates use the 228 x 135 run canvas.
# First seed = right visible pad branch; second = left visible pad branch.
KNEES = [
 ((127,96),(115,102)),((125,96),(114,104)),((124,96),(113,104)),
 ((124,96),(113,105)),((128,94),None),((129,94),None),
 ((130,86),(114,103)),((130,87),(113,104)),((130,88),(113,103)),
 ((130,89),(111,101)),((131,87),(108,101)),((132,84),(105,101)),
 ((132,83),(102,101)),((131,86),(102,100)),((130,91),(100,99)),
 ((129,92),(100,95)),((128,93),(100,97)),((127,93),(101,98)),
 ((126,94),(102,99)),((126,94),(103,98)),((126,94),(105,97)),
 ((126,95),(106,97)),((126,96),(108,98)),((126,96),(111,97)),
 ((125,98),(112,97)),((124,98),(113,96)),((122,97),None),
 ((121,96),None),((124,90),(121,96)),((127,86),(121,97)),
 ((132,84),(111,101)),((132,86),(109,101)),((132,87),(107,101)),
 ((132,88),(105,101)),((132,87),(103,101)),((131,85),(101,101)),
 ((131,83),(100,101)),((130,87),(101,100)),((129,91),(102,100)),
 ((128,93),(103,98)),((127,92),(104,97)),((127,93),(105,98)),
 ((126,94),(106,97)),((126,94),(106,99)),((127,93),(108,98)),
 ((127,94),(109,100)),((126,95),(111,101)),((126,95),(113,102)),
]

# Front glove and the separately visible rear glove. Overlapping glove/torso
# regions are deliberately unknown rather than declared occluded or interpolated.
HANDS = [
 ((139,48),(91,80)),((140,50),None),((141,51),(101,79)),
 ((142,53),(104,82)),((140,58),(102,81)),((141,61),(99,81)),
 ((137,61),(100,81)),((138,60),(102,80)),((139,59),(116,74)),
 ((139,59),(120,75)),((133,65),None),((132,66),None),
 ((130,68),None),((130,66),None),((130,63),(95,74)),
 ((138,58),(93,75)),((137,57),(93,76)),((136,57),(94,77)),
 ((134,58),(93,78)),((134,57),(94,77)),((135,55),(94,77)),
 ((137,53),(94,77)),((138,53),(96,78)),((138,52),(97,78)),
 ((137,53),(98,77)),((136,53),(97,78)),((136,53),(96,78)),
 ((136,53),(96,78)),((135,58),(96,78)),((135,60),(94,76)),
 ((129,69),None),((130,67),None),((131,66),None),
 ((131,66),None),((131,67),None),((131,68),None),
 ((131,68),None),((130,65),None),((130,63),(96,74)),
 ((138,59),(95,76)),((138,59),(96,77)),((138,56),(95,77)),
 ((138,55),(94,78)),((138,53),(96,78)),((139,52),(97,80)),
 ((140,51),(96,81)),((140,50),(95,81)),((140,49),(94,81)),
]

NEW_KNEES = {5:((126,95),(107,101)),6:((131,88),(118,102)),
             28:((119,96),None),29:((126,88),None),30:((133,83),(111,100))}
NEW_HANDS = {5:((140,55),(96,76)),6:((140,54),(95,76)),
             28:((135,56),(102,72)),29:((122,71),(135,59)),30:((129,63),None)}


def components(mask, minimum=3):
    remaining = set(zip(*np.where(mask)))
    groups = []
    while remaining:
        stack = [remaining.pop()]
        points = []
        while stack:
            y, x = stack.pop()
            points.append((x, y))
            for pt in ((y-1,x),(y+1,x),(y,x-1),(y,x+1)):
                if pt in remaining:
                    remaining.remove(pt)
                    stack.append(pt)
        if len(points) >= minimum:
            xy = np.asarray(points)
            groups.append(dict(point=xy.mean(axis=0).tolist(), pixels=len(points),
                               bbox=[*xy.min(axis=0).tolist(), *(xy.max(axis=0)+1).tolist()]))
    return groups


def knee_candidates(im):
    a = np.asarray(im.convert('RGBA'))
    rgb = a[..., :3].astype(float)
    yy = np.indices(a.shape[:2])[0]
    # Fixed threshold is shared by NOW, fix18 and NEW, including failed frames.
    mask = ((a[...,3] > 0) & (rgb @ [.299,.587,.114] > 145)
            & (np.ptp(rgb,axis=2) < 75) & (yy >= 73) & (yy < 109))
    return components(mask)


def choose_knees(im, seeds, absent):
    candidates = knee_candidates(im)
    slots = [i for i,s in enumerate(seeds) if s is not None]
    result = [dict(point=None, state='occluded' if i in absent else 'unknown',
                   reason='visually absent pad' if i in absent else
                   'visible shaded pad fragment not resolved by the fixed brightness/component threshold')
              for i in range(2)]
    if not slots or len(candidates) < len(slots):
        return result, candidates
    choices = min(permutations(range(len(candidates)),len(slots)),
                  key=lambda js: sum(math.dist(seeds[k],candidates[j]['point'])**2 for k,j in zip(slots,js)))
    for k,j in zip(slots,choices):
        if math.dist(seeds[k],candidates[j]['point']) <= 7:
            result[k] = dict(candidates[j],state='visible')
    return result, candidates


def hand_samples(im, seeds):
    a = np.asarray(im.convert('RGBA'))
    rgb = a[..., :3].astype(float)
    yy,xx = np.indices(a.shape[:2])
    lum = rgb @ [.299,.587,.114]
    leather = (a[...,3]>0) & (lum>45) & (lum<145) & (rgb[...,0]-rgb[...,2]>22)
    result=[]
    for seed in seeds:
        if seed is None:
            result.append(dict(point=None,state='unknown',reason='glove overlaps torso/other hand; no reliable separate sample'))
            continue
        x,y=seed
        mask=leather & (abs(xx-x)<=4) & (abs(yy-y)<=4)
        ys,xs=np.where(mask)
        if len(xs)<3:
            result.append(dict(point=None,state='unknown',reason='fewer than three glove-colour pixels in reviewed window'))
        else:
            result.append(dict(point=[float(xs.mean()),float(ys.mean())],state='visible',
                               pixels=len(xs),roi=[x-4,y-4,x+5,y+5],method='glove-colour local centroid'))
    return result


def analyze(frames, variant='fix18', knee_seeds=None, hand_seeds=None, occluded=None):
    """Return rows, real measured distances, failures and unmeasured counts.

    Optional dicts override reviewed seeds by zero-based frame index. A new
    source may reveal a formerly hidden pad, so callers must review the five
    replacements and override both seeds and occlusion claims accordingly.
    """
    assert len(frames)==48
    assert variant in ('fix18','now','new')
    knee_seeds = (NEW_KNEES if variant=='new' else {}) | (knee_seeds or {})
    hand_seeds = (NEW_HANDS if variant=='new' else {}) | (hand_seeds or {})
    if variant=='now':
        head_rows=json.loads((Path(__file__).parent.parent/'fix18/run-head.json').read_text(encoding='utf-8'))['frames']
        for i,r in enumerate(head_rows):
            dx=round(r['before']['x']-r['after']['x']);dy=round(r['before']['y']-r['after']['y'])
            hand_seeds.setdefault(i,tuple(None if s is None else (s[0]+dx,s[1]+dy) for s in HANDS[i]))
    if occluded is None:
        occluded = {4:[1],26:[1],27:[1]} if variant=='new' else {4:[1],5:[1],26:[1],27:[1]}
    rows=[]
    for i,im in enumerate(frames):
        knees,candidates=choose_knees(im,knee_seeds.get(i,KNEES[i]),occluded.get(i,[]))
        rows.append(dict(frame=i,knees=knees,hands=hand_samples(im,hand_seeds.get(i,HANDS[i])),
                         knee_candidates=candidates))
    distances,failures=[],[]
    for kind,limit in [('knees',5),('hands',6)]:
        for i in range(48):
            j=(i+1)%48
            for track in range(2):
                a,b=rows[i][kind][track],rows[j][kind][track]
                if a['point'] is None or b['point'] is None:
                    continue
                d=math.dist(a['point'],b['point'])
                item=dict(kind=kind,track=track,from_frame=i,to_frame=j,distance=d,limit=limit)
                distances.append(item)
                if d>limit:failures.append(item)
    unknown={k:sum(p['state']=='unknown' for r in rows for p in r[k]) for k in ('knees','hands')}
    return dict(rows=rows,distances=distances,failures=failures,unknown_count=sum(unknown.values()),
                unknown_by_kind=unknown,accepted=not failures and not any(unknown.values()),
                maxima={k:max((r['distance'] for r in distances if r['kind']==k),default=0) for k in ('knees','hands')},
                variant=variant,
                method=dict(knees='Y>145, RGB spread<75, four-connected component centroid; reviewed seed selection',
                            hands='visible warm glove pixel centroid inside reviewed 9x9 region; not a full hand segmentation',
                            identity='NEW28-30 hand slots are manually reviewed near/far arms (slot0 near, slot1 far); NEW29 swaps high/low positions. Other hand periods and knee branches have limited anatomical identity across overlap/occlusion.',
                            unknown='Unknown is not occluded and does not count as passed; no interpolated coordinates.'))


def plot(old,new,path):
    """Simple fixed-scale curves; no optional plotting dependency."""
    canvas=Image.new('RGB',(1200,720),'#f5f5f5');d=ImageDraw.Draw(canvas)
    d.text((25,10),'KNEE COMPONENT CENTROIDS | dashed NOW / solid NEW | gaps = unmeasured',fill='black')
    for track in range(2):
        for axis in range(2):
            x0,y0=70+axis*590,65+track*335
            vals=[r['knees'][track]['point'][axis] for data in (old,new) for r in data['rows'] if r['knees'][track]['point'] is not None]
            low,high=math.floor(min(vals))-2,math.ceil(max(vals))+2
            d.text((x0,y0-24),f'Pad branch {track+1} / {"xy"[axis]} [px]',fill='black')
            for tick in np.linspace(low,high,5):
                sy=round(y0+250-(tick-low)/(high-low)*250)
                d.line((x0,sy,x0+520,sy),fill='#dddddd');d.text((x0-35,sy-5),f'{tick:.0f}',fill='black')
            for i in (0,8,16,24,32,40,47):
                sx=round(x0+i/47*520);d.text((sx-6,y0+260),str(i),fill='black')
            for data,color,dashed in ((old,'#a66528',True),(new,'#256ec0',False)):
                last=None
                for i,row in enumerate(data['rows']):
                    point=row['knees'][track]['point']
                    if point is None:last=None;continue
                    here=(round(x0+i/47*520),round(y0+250-(point[axis]-low)/(high-low)*250))
                    if last and (not dashed or i%2):d.line((*last,*here),fill=color,width=2)
                    d.ellipse((here[0]-2,here[1]-2,here[0]+2,here[1]+2),fill=color)
                    last=here
    canvas.save(Path(path))
