"""Offline, preview-only fix9. Run the repository sprite-gen Python with -B.

All writes stay in this directory. Existing artwork and game files are hashed.
"""
import hashlib
import json
import math
import sys
from copy import deepcopy
from pathlib import Path

sys.dont_write_bytecode = True
OUT = Path(__file__).resolve().parent
HERE = OUT.parent
SOURCE = HERE.parent
ROOT = HERE.parents[4]
sys.path[:0] = [str(HERE), str(SOURCE / 'final_combo'), str(SOURCE)]
import numpy as np
from PIL import Image, ImageDraw
import compose_move as cm
import compose_combo as cc
import tone_correct as tone
import make_move_previews as preview
import vfx_combo as vfx
import vfx_airflow as airflow

DENSITY = cm.DENSITY
BG = preview.BG
PALETTE = Image.open(SOURCE / 'final_air/pal_v6.png')
SAMPLER = cm.load_sampler()


def read(path):
    return json.loads(Path(path).read_text(encoding='utf-8'))


def write(name, value):
    (OUT / name).write_text(json.dumps(value, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')


def image(path):
    return Image.open(path).convert('RGBA')


def protected_check():
    baseline = read(OUT / 'baseline.json')
    failures = [p for p, digest in baseline.items()
                if not (ROOT / p).is_file() or hashlib.sha256((ROOT / p).read_bytes()).hexdigest() != digest]
    current_game = {p.relative_to(ROOT).as_posix() for p in (ROOT / 'game').rglob('*') if p.is_file()}
    assert current_game == {p for p in baseline if p.startswith('game/')}, 'game file inventory changed'
    assert not failures, ('Protected inputs changed', failures)
    return dict(protected_files=len(baseline), game_files=len(current_game), all_sha256_unchanged=True)


def contact_sheet(drawings, ids, name, scale, columns):
    w, h = drawings[ids[0]].size
    sheet = Image.new('RGB', (columns * w, math.ceil(len(ids) / columns) * (h + 20)), BG)
    draw = ImageDraw.Draw(sheet)
    draw.fontmode = '1'
    for i, fid in enumerate(ids):
        x, y = (i % columns) * w, (i // columns) * (h + 20)
        draw.text((x + 8, y + 4), fid, fill=preview.TEXT)
        sheet.paste(drawings[fid], (x, y + 20), drawings[fid])
    sheet.resize((sheet.width * scale, sheet.height * scale), Image.Resampling.NEAREST).save(OUT / name)


# ATTACK_BUILD_SECTION

def build_attacks():
    """Use combo's measured head scale, rigid tool placement and original sampler."""
    track = read(SOURCE / 'final_combo/tool_track.json')
    alignment = read(HERE / 'fix3/alignment.json')
    records = {r['id']: r for r in track['frames']}
    master = image(SOURCE / 'final_combo/tool_master.png')
    src_path = HERE / 'v11/raw/amid_body_c1.png'
    src = image(src_path)
    ratio = src.width / 2048
    # Hand-reviewed on a 2048-wide preview; converted to actual 2146x733 pixels.
    annotations = {
        'm1': dict(head_roi=[322,58,425,156], grip=[450,69], hip=[344,334],
                   rear_toe=[289,650], ankle=554, angle=-85,
                   hand_polygons=[[[430,50],[443,41],[454,42],[469,56],[475,72],
                                   [469,88],[454,102],[432,90],[425,75]]]),
        'm2': dict(head_roi=[986,76,1102,182], grip=[1183,142], hip=[975,348],
                   rear_toe=[854,651], ankle=560, angle=-20,
                   hand_polygons=[[[1160,132],[1178,119],[1195,117],[1207,127],
                                   [1209,146],[1200,161],[1180,171],[1163,161]]]),
        'm3': dict(head_roi=[1702,110,1817,220], grip=[1855,441], hip=[1657,377],
                   rear_toe=[1496,650], ankle=552, angle=100,
                   hand_polygons=[[[1826,416],[1843,410],[1860,423],[1880,440],
                                   [1884,451],[1874,466],[1850,468],[1837,456]]]),
    }
    raw = np.array(src)
    rgb = raw[..., :3].astype(int)
    raw[(np.minimum(rgb[...,0],rgb[...,2])-rgb[...,1] > 60)
        & (rgb[...,0] > 100) & (rgb[...,2] > 100)] = 0
    cut = Image.fromarray(raw)
    components = cm.norm.connected_components(cut)
    large = sorted((c for c in components if c['area'] > 1000), key=lambda c:c['center_x'])
    assert len(large) == 3
    groups = [[c] for c in large]
    for c in components:
        if c['area'] <= 1000:
            x0,y0,x1,y1 = c['bbox']
            distances = [math.hypot(max(b['bbox'][0]-x1,x0-b['bbox'][2],0),
                                    max(b['bbox'][1]-y1,y0-b['bbox'][3],0)) for b in large]
            groups[int(np.argmin(distances))].append(c)
    templates = cm.hp.templates(cm.norm)
    # Retain the accepted combo calibration; the current idle_armed atlas has
    # changed since that track was calibrated and gives a 20% larger template.
    prior_calibration = records['a3']['body_calibration']
    target = prior_calibration['head_after']['scale'] / (1+prior_calibration['head_error_pct']/100)
    signature = hashlib.sha256((hashlib.sha256(src_path.read_bytes()).hexdigest()
        + json.dumps(annotations, sort_keys=True) + str(target) + 'scale-fit-2').encode()).hexdigest()
    cached = read(OUT / 'tool_track_m.json') if (OUT / 'tool_track_m.json').exists() else {}
    cache_rows = {r['id']:r for r in cached.get('frames', [])} if cached.get('signature') == signature else {}
    pad = math.ceil(2*DENSITY)
    sample_top = cm.SIZE[1]+pad-int((cm.SIZE[1]+pad)/DENSITY)*DENSITY
    sampler_shift = np.array([1., (pad-sample_top)/DENSITY+1])
    final_shift = sampler_shift + [22+alignment['pad_x'], -13]

    def head_center(fid):
        r = records[fid]
        match = r['body_calibration'].get('head_after')
        if match:
            x,y,w,h = match['box']; center = np.array([x+w/2, y+h/2])
        else:
            # Existing occluded a2 head ROI, the same annotation as tone_correct.
            box = (np.array([505,163,581,244])*(2172/2048)
                   - np.tile(r['body_crop_origin'],2))*r['body_calibration']['factor']
            center = (box[:2]+box[2:])/2
        return ((center+r['body_offset_px']+[0,(r.get('head_adjustment') or {}).get('dy_px',0)])
                /DENSITY+final_shift)

    def sample(layer, tool):
        pixels, crop = SAMPLER['combo_pixel'](layer, PALETTE, tool)
        canvas = Image.new('RGBA', tuple(alignment['frame_size']))
        canvas.alpha_composite(pixels, (crop[0]+22+alignment['pad_x'], crop[1]-13))
        assert np.count_nonzero(np.asarray(canvas)[...,3]) == np.count_nonzero(np.asarray(pixels)[...,3]), 'Attack crop clipped'
        return canvas

    drawings, audit, added = {}, {}, []
    (OUT / 'frames').mkdir(exist_ok=True)
    for (fid, marks), group in zip(annotations.items(), groups):
        origin = [min(c['bbox'][j] for c in group) for j in (0,1)]
        body = cm.norm.component_group_image(cut, group, padding=0)
        local = lambda p: (np.array(p)*ratio-np.array(origin)).tolist()
        roi = (np.array(marks['head_roi'])*ratio-np.tile(origin,2)).tolist()
        if fid in cache_rows:
            calibration = cache_rows[fid]['body_calibration']
        else:
            before = cm.norm.head_match(body,roi,templates,(roi[3]-roi[1])/190)
            factor = target/before['scale']
            for _ in range(4):
                scaled = cm.norm.resize_uniform(body,factor)
                after = cm.norm.head_match(scaled,[v*factor for v in roi],templates,target)
                error = 100*(after['scale']/target-1)
                if abs(error) <= 2:
                    break
                factor *= target/after['scale']
            assert abs(error) <= 2, (fid,error)
            # Small uniform fits stay inside combo's measured 2% head tolerance;
            # this can improve m2/m3 without deforming their source poses.
            fit = factor * {'m1':1.,'m2':1.025,'m3':.98}[fid]
            fitted = cm.norm.head_match(cm.norm.resize_uniform(body,fit),[v*fit for v in roi],templates,target)
            fitted_error = 100*(fitted['scale']/target-1)
            if abs(fitted_error) <= 2:
                factor,after,error = fit,fitted,fitted_error
            calibration = dict(factor=factor,head_before=before,head_after=after,head_error_pct=error)
        factor = calibration['factor']
        scaled = cm.norm.resize_uniform(body,factor)
        r = dict(id=fid,source='../v11/raw/amid_body_c1.png',source_frame=len(added)+1,
                 body_crop_origin=origin,head_roi=roi,grip=local(marks['grip']),
                 body_hip=local(marks['hip']),angle=marks['angle'],length_scale=1.,width_scale=1.,
                 layer='front',hand_polygons=[[local(p) for p in polygon] for polygon in marks['hand_polygons']],
                 body_calibration=calibration,annotations_2048=marks)
        reference = 'a3' if fid in ('m1','m2') else 'a4'
        ref = image(HERE / 'fix3/frames' / ('combo_'+reference+'.png'))
        ref_a = np.asarray(ref)[...,3] > 127
        rear = ref_a.copy(); rear[:140] = False; rear[:,155:] = False
        rear_toe_x = int(np.nonzero(rear)[1].max())
        # Preserve the full-frame sole line, like the existing combo placements.
        sole_y = int(np.nonzero(ref_a)[0].max())
        scaled_sole = int(np.nonzero(np.asarray(scaled)[...,3] > 127)[0].max())
        offset = np.rint([(rear_toe_x-final_shift[0])*DENSITY-local(marks['rear_toe'])[0]*factor,
                         (sole_y-1-final_shift[1])*DENSITY-scaled_sole]).astype(int)
        layer = Image.new('RGBA',cm.SIZE); layer.alpha_composite(scaled,tuple(offset))
        empty = Image.new('RGBA',cm.SIZE)
        base = sample(layer,empty)
        base_a = np.asarray(base)[...,3] > 127
        low = base_a.copy(); low[:sole_y-8] = False; low[:,rear_toe_x+6:] = False
        actual_toe = int(np.nonzero(low)[1].max())
        # Correct only uniform placement for the sampler's one-pixel rim.
        offset += np.rint(np.array([rear_toe_x-actual_toe,sole_y-int(np.nonzero(base_a)[0].max())])*DENSITY).astype(int)
        layer = Image.new('RGBA',cm.SIZE); layer.alpha_composite(scaled,tuple(offset))
        x,y,w,h = calibration['head_after']['box']
        before_center = (np.array([x+w/2,y+h/2])+offset)/DENSITY+final_shift
        neighbours = ('a2','a3') if fid in ('m1','m2') else ('a4','a5')
        adjacent_heads = np.array([head_center(n) for n in neighbours])
        wanted_y = float(adjacent_heads[:,1].mean())
        hip = round(local(marks['hip'])[1]*factor+offset[1])
        ankle = round((marks['ankle']*ratio-origin[1])*factor+offset[1])
        polygons = []
        if fid == 'm3':
            # Keep the descending forearm and fist rigid when leg rows move.
            polygons = [[np.rint(np.array(local(p))*factor+offset).astype(int).tolist()
                         for p in [(1758,290),(1817,312),(1890,428),(1894,478),(1827,480),(1787,398)]]]
        change = cm.hp.adjustment(dict(target_center_y_art_px=float(wanted_y-final_shift[1]),
                                      hip_y_px=hip,ankle_y_px=ankle,upper_body_polygons_px=polygons),
                                  dict(center_y_art_px=float(before_center[1]-final_shift[1])),DENSITY)
        layer = cm.hp.warp_body(layer,change)
        grip = np.array(r['grip'])*factor+offset+[0,change['dy_px']]
        tool,matrix = cc.render_tool(master,track['master']['grip'],r,track['master']['shared_scale'],
                                    grip,cm.SIZE,DENSITY)
        composed = Image.alpha_composite(layer,tool)
        hand_mask = Image.new('L',body.size)
        for polygon in r['hand_polygons']:
            ImageDraw.Draw(hand_mask).polygon([tuple(p) for p in polygon],fill=255)
        hand = np.array(body); hand[...,3] = np.minimum(hand[...,3],np.asarray(hand_mask))
        hand_layer = Image.new('RGBA',cm.SIZE)
        hand_layer.alpha_composite(cm.norm.resize_uniform(Image.fromarray(hand),factor),
                                   tuple(offset+[0,change['dy_px']]))
        composed.alpha_composite(hand_layer)
        pixel = sample(composed,tool)
        tool_pixel = sample(tool,tool)
        hand_final = Image.new('L',pixel.size)
        for polygon in r['hand_polygons']:
            pts = [(np.array(p)*factor+offset+[0,change['dy_px']])/DENSITY+final_shift for p in polygon]
            ImageDraw.Draw(hand_final).polygon([tuple(p) for p in pts],fill=255)
        hand_final = np.asarray(hand_final)>0
        excluded = (np.asarray(tool_pixel)[...,3]>0)&~hand_final
        head_box = ((np.array([x,y,x+w,y+h])+np.tile(offset+[0,change['dy_px']],2))/DENSITY
                    + np.tile(final_shift,2))
        head_box = tuple(int(v)+(-2 if i<2 else 3) for i,v in enumerate(head_box))
        old_head_box = tone.head_box
        tone.head_box = lambda im,fid=None,exclude=None: head_box if fid in annotations else old_head_box(im,fid,exclude)
        try:
            corrected,labels,toned = tone.correct(pixel,fid,exclude=excluded,hand_mask=hand_final)
        finally:
            tone.head_box = old_head_box
        corrected.save(OUT / 'frames' / ('combo_'+fid+'.png'))
        drawings[fid] = corrected
        r.update(output_grip_px=grip.tolist(),body_offset_px=offset.tolist(),tool_matrix=matrix.tolist(),
                 head_adjustment=change)
        hip_final = (np.array(r['body_hip'])*factor+offset+[0,change['dy_px']])/DENSITY+final_shift
        head_final = before_center+[0,change['dy_px']/DENSITY]
        head_error = np.maximum(adjacent_heads.min(axis=0)-head_final,head_final-adjacent_heads.max(axis=0)).clip(0)
        check_body = sample(layer,empty)
        a = np.asarray(check_body)[...,3]>0; low=a.copy();low[:sole_y-8]=False;low[:,rear_toe_x+6:]=False
        foot_x = int(np.nonzero(low)[1].max()); foot_y=int(np.nonzero(a)[0].max())
        audit[fid] = dict(reference=reference,head_center=head_final.tolist(),
                         adjacent_head_centers=adjacent_heads.tolist(),head_interval_error_px=head_error.tolist(),
                         head_within_2px=bool(np.all(head_error<=2)),hip=hip_final.tolist(),
                         rear_toe_x=foot_x,reference_rear_toe_x=rear_toe_x,sole_y=foot_y,reference_sole_y=sole_y,
                         feet_pass=foot_x==rear_toe_x and foot_y==sole_y,
                         tone=toned,head_y_adjustment=change,
                         limitation='Source pose retained; no horizontal torso warp. Rear-foot x and full-frame sole line are fixed; a3 rear sole itself is at y144 while its front sole is y148.')
        alignment['frames']['combo_'+fid] = dict(composed_offset=[22,-13],hip_after_relative=float(hip_final[0]-152))
        added.append(r)
        print(fid,'head',head_final.tolist(),'hip',hip_final.tolist(),'foot',foot_x,foot_y,flush=True)
    track['frames'].extend(added)
    ids=['a1','a2','m1','m2','a3','a4','m3','a5','a6','h1a','c6']
    transitions=[]
    for a,b in zip(ids,ids[1:]):
        delta=abs(alignment['frames']['combo_'+b]['hip_after_relative']-alignment['frames']['combo_'+a]['hip_after_relative'])
        transitions.append(dict(previous=a,current=b,hip_dx_px=delta,passed=delta<=6))
    audit['hip_transitions']=transitions
    audit['head_scale_reference']=dict(id='a3',target_scale=target,method='same head template matcher and iterative uniform body calibration as final_combo')
    write('tool_track_m.json',dict(coordinate_space=track['coordinate_space'],angle_convention=track['angle_convention'],
                                 signature=signature,source_size=list(src.size),annotation_preview_width=2048,
                                 master=track['master'],source_px_per_art_px=DENSITY,output_size_px=list(cm.SIZE),frames=added))
    return drawings,track,alignment,audit


# FLIP_BUILD_SECTION

def build_flip():
    """Reuse the move sampler and tone mapper with reviewed rotated-pose masks."""
    import detail_compare
    sampler = detail_compare.sampler('area_sharp')
    # Coordinates are the original 2172x724 row, independently of preview scaling.
    heads = [(134,225,216,292),(472,301,540,379),(704,377,788,453),(885,393,963,480),
             (1097,371,1176,455),(1376,276,1458,350),(1669,245,1752,323),(1980,220,2061,293)]
    # Head direction follows the source neck, not the specified weapon rotation.
    upright = [0,60,135,180,225,-25,-20,0]
    scarves = [
      [(29,273),(151,273),(181,281),(218,300),(220,318),(182,316),(150,302),(99,323),(29,345)],
      [(389,208),(453,206),(483,253),(485,302),(483,342),(463,383),(446,391),(446,368),(463,329),(457,286),(421,250)],
      [(718,194),(753,223),(776,254),(768,335),(747,380),(714,409),(690,408),(690,389),(728,366),(746,330),(738,265)],
      [(912,364),(952,365),(977,390),(996,414),(1067,476),(1020,499),(973,470),(946,426),(917,406),(896,391)],
      [(1128,356),(1155,357),(1178,396),(1211,427),(1319,463),(1313,484),(1245,487),(1183,455),(1150,419)],
      [(1408,335),(1452,323),(1465,342),(1439,364),(1430,400),(1489,466),(1451,485),(1405,453),(1392,409),(1396,366)],
      [(1683,316),(1738,301),(1764,307),(1759,325),(1720,340),(1704,379),(1725,436),(1744,487),(1713,472),(1688,435),(1673,393)],
      [(1942,282),(2011,283),(2054,298),(2050,317),(2010,311),(1976,318),(1950,351),(1952,396),(1945,456),(1918,423),(1920,373)]
    ]
    boots = [
      [(111,389),(147,384),(186,383),(214,397),(194,447),(166,458),(127,442)],
      [(319,307),(349,306),(373,326),(417,350),(442,380),(421,413),(386,393),(346,389),(320,366)],
      [(581,324),(612,296),(653,291),(677,314),(665,348),(642,380),(615,378)],
      [(907,225),(958,225),(973,252),(968,319),(921,328),(902,299)],
      [(1168,282),(1193,271),(1245,254),(1290,279),(1288,316),(1251,345),(1203,326)],
      [(1472,291),(1519,300),(1563,329),(1595,325),(1594,377),(1569,404),(1529,391),(1481,350)],
      [(1787,353),(1824,367),(1853,357),(1870,381),(1855,410),(1820,424),(1786,400)],
      [(2054,388),(2104,390),(2117,435),(2096,486),(2054,492),(2013,474),(2014,454)]
    ]
    hair = [
      [(133,251),(145,229),(183,225),(204,231),(207,245),(187,253),(180,277),(165,291),(138,281)],
      [(478,319),(495,303),(523,303),(540,328),(535,347),(521,349),(505,333),(486,347),(474,340)],
      [(742,378),(766,380),(786,404),(788,429),(774,452),(748,452),(751,431),(760,409),(738,407)],
      [(918,426),(946,415),(962,435),(956,464),(935,480),(901,476),(887,460),(889,445),(912,452)],
      [(1102,411),(1122,412),(1141,423),(1164,414),(1175,428),(1160,451),(1134,455),(1108,445),(1097,427)],
      [(1376,312),(1385,286),(1410,276),(1437,281),(1448,294),(1430,302),(1417,324),(1414,345),(1390,342)],
      [(1670,282),(1682,258),(1704,245),(1729,251),(1741,264),(1721,270),(1709,292),(1716,312),(1696,323),(1674,308)],
      [(1981,253),(1995,229),(2020,220),(2047,226),(2061,239),(2046,246),(2031,264),(2020,288),(1992,281)]
    ]
    def polygon(size, points, transform=lambda x,y:(x,y)):
        mask = Image.new('L', size)
        ImageDraw.Draw(mask).polygon([tuple(transform(x,y)) for x,y in points], fill=255)
        return np.asarray(mask)>0
    source_dir=OUT/'source'; source_dir.mkdir(exist_ok=True)
    (OUT/'frames').mkdir(exist_ok=True)
    marks={f'R{i+1}': [[v*2048/2172 for v in heads[i]],(0,0),(0,0),(0,0),0] for i in range(8)}
    bodies,records,split=cm.split_rows([('v11/raw/flip_body_c1.png',[f'R{i}' for i in range(1,9)])],marks,source_dir)
    target=read(HERE/'fix6/move_scale.json')['frames']['L3']['head_after']['scale']
    templates=cm.hp.templates(cm.norm)
    ref_y=read(HERE/'fix8/pose-origin.json')['reference_hip_art_y']
    original_materials, original_face, original_idle=tone.materials,tone.face_mask,tone.idle_reference
    idle, idle_labels=tone.idle_reference()
    # The standing back segment is the same open ring, cut before its receiver.
    # Rotate the HD master; the native back_tool_pixel.png is never resampled.
    hd_master=image(SOURCE/'final_combo/tool_master.png')
    segment=hd_master.crop((125,0,hd_master.width,hd_master.height)).transpose(Image.Transpose.ROTATE_90)
    segment_scale=18*DENSITY/segment.height
    drawings, audit={},dict(reference='fix6 L3 head_after scale',target_head_scale=target,
        reference_hip_art_y=ref_y,source='v11/raw/flip_body_c1.png',split=split,
        weapon_master_crop=[125,0,hd_master.width,hd_master.height],standing_weapon_rotation_ccw=90,
        weapon_standing_size_art_px=[segment.width*segment_scale/DENSITY,18],frames={})
    for i,record in enumerate(records):
        fid=record['id']; body=bodies[fid]; origin=np.array(record['body_crop_origin'])
        roi=np.array(heads[i])-np.tile(origin,2)
        patch=body.crop(tuple(roi)).rotate(upright[i],Image.Resampling.BICUBIC,expand=True)
        patch=patch.crop(patch.getbbox())
        guess=min(patch.width/240,patch.height/179)
        before=cm.norm.head_match(patch,(0,0,*patch.size),templates,guess)
        factor=target/before['scale']
        for _ in range(4):
            scaled_patch=cm.norm.resize_uniform(patch,factor)
            after=cm.norm.head_match(scaled_patch,(0,0,*scaled_patch.size),templates,target)
            error=(after['scale']/target-1)*100
            if abs(error)<=3: break
            factor*=target/after['scale']
        assert abs(error)<=3,(fid,'head scale',error)
        scaled=cm.norm.resize_uniform(body,factor)
        sampled,crop=sampler['combo_pixel'](scaled,PALETTE)
        zero=np.array(sampler['combo_point']((0,0),scaled.size,crop))
        to_sample=lambda x,y: tuple((np.array([x,y])-origin)*factor/DENSITY+zero)
        scarf_sample=polygon(sampled.size,scarves[i],to_sample)
        mask=(np.asarray(sampled)[...,3]>0)&~scarf_sample
        yy,xx=np.nonzero(mask);center=np.array([xx.mean(),yy.mean()])
        at=np.rint(np.array([100,ref_y])-center).astype(int)
        canvas=Image.new('RGBA',(200,175));canvas.alpha_composite(sampled,tuple(at))
        convert=lambda x,y:tuple(np.array(to_sample(x,y))+at)
        scarf=polygon(canvas.size,scarves[i],convert)
        boot=polygon(canvas.size,boots[i],convert)
        hair_mask=polygon(canvas.size,hair[i],convert)
        head=polygon(canvas.size,[(heads[i][0],heads[i][1]),(heads[i][2],heads[i][1]),(heads[i][2],heads[i][3]),(heads[i][0],heads[i][3])],convert)
        ix=tone.indices(canvas);valid=(ix>=0)&(ix<29)
        labels=np.zeros(ix.shape,np.uint8)
        labels[valid&np.isin(ix,tone.NEUTRAL)]=1
        labels[valid&np.isin(ix,tone.BROWN)]=2
        labels[valid&boot&np.isin(ix,tone.NEUTRAL+tone.BROWN)]=3
        skin=valid&tone.grow(ix==1,2)&np.isin(ix,tone.RAMPS[5])
        labels[valid&scarf&np.isin(ix,tone.RAMPS[4])&~skin]=4
        labels[skin]=5
        for key,ramp in tone.HAIR_RAMPS.items():
            labels[valid&hair_mask&np.isin(ix,ramp)&~skin]=key
        for key in range(1,8): assert np.any(labels==key),(fid,'empty material',key)
        # Only the masks change for inverted poses; every correction algorithm,
        # palette, histogram target and polish parameter stays in tone_correct.
        tone.idle_reference=lambda: (idle,idle_labels)
        tone.materials=lambda im,exclude=None,fid=None: labels.copy()
        tone.face_mask=lambda im,labs,fid=None,exclude=None: head&skin
        try: corrected,_,tone_audit=tone.correct(canvas)
        finally: tone.materials, tone.face_mask, tone.idle_reference=original_materials,original_face,original_idle
        body_mask=np.asarray(corrected)[...,3]>0
        yy,xx=np.nonzero(body_mask&~scarf);body_center=[float(xx.mean()),float(yy.mean())]
        hy,hx=np.nonzero((labels==6)|(labels==7));hair_center=np.array([hx.mean(),hy.mean()])
        theta=(i+1)*45;angle=math.radians(theta)
        rotation=np.array([[math.cos(angle),-math.sin(angle)],[math.sin(angle),math.cos(angle)]])
        base=hair_center+rotation@np.array([-21.,-8.])
        # Make one HD transform with its origin at the standing segment's top-left.
        hd_size=tuple(math.ceil(v*DENSITY) for v in canvas.size)
        placed=cc.affine(segment,rotation*segment_scale,(0,0),base*DENSITY,hd_size)
        weapon,weapon_crop=sampler['combo_pixel'](placed,PALETTE)
        wp=np.array(sampler['combo_point']((0,0),placed.size,weapon_crop))
        weapon_layer=Image.new('RGBA',canvas.size);weapon_layer.alpha_composite(weapon,tuple(np.rint(-wp).astype(int)))
        # Last two standing art rows are the exposed crop boundary to cover.
        cut_source=Image.new('RGBA',segment.size)
        cut_data=np.array(segment);cut_data[:max(0,segment.height-round(2*DENSITY/segment_scale)),:,3]=0
        cut_source=Image.fromarray(cut_data)
        cut_hd=cc.affine(cut_source,rotation*segment_scale,(0,0),base*DENSITY,hd_size)
        # Sample the cut mask by the same high-resolution coordinate mapping.
        cy,cx=np.indices(canvas.size[::-1]);cut_arr=np.asarray(cut_hd)
        qx=np.clip(np.rint(cx*DENSITY).astype(int),0,hd_size[0]-1)
        qy=np.clip(np.rint(cy*DENSITY).astype(int),0,hd_size[1]-1)
        cut=(cut_arr[qy,qx,3]>127)&(np.asarray(weapon_layer)[...,3]>0)
        possibilities=[]
        for dx in range(-3,4):
            for dy in range(-3,4):
                shifted=Image.new('RGBA',canvas.size);shifted.alpha_composite(weapon_layer,(dx,dy))
                wm=np.asarray(shifted)[...,3]>0
                moved_cut=Image.new('L',canvas.size);moved_cut.paste(Image.fromarray(cut.astype(np.uint8)*255),(dx,dy))
                exposed_cut=int(((np.asarray(moved_cut)>0)&~body_mask).sum())
                overlap=int((wm&body_mask).sum())
                components=cm.component_count(wm|body_mask)
                score=(exposed_cut,components>1,overlap<6,dx*dx+dy*dy,abs(dx)+abs(dy),dx,dy)
                possibilities.append((score,shifted,overlap,components))
        score,weapon_layer,overlap,components=min(possibilities,key=lambda r:r[0])
        dx,dy=score[-2:];output=Image.alpha_composite(weapon_layer,corrected)
        failures=[]
        if score[0]:failures.append('cut_end_exposed')
        if overlap<6:failures.append('overlap_below_6')
        if components>1:failures.append('weapon_detached_or_source_fragment')
        output.save(OUT/'frames'/f'{fid}.png');drawings[fid]=output
        audit['frames'][fid]=dict(source_crop_origin=origin.tolist(),head_roi_raw=list(heads[i]),
            upright_head_rotation_ccw=upright[i],body_calibration=dict(factor=factor,head_before=before,head_after=after,head_error_pct=error),
            head_error_pct=error,body_centroid_px=body_center,hair_centroid_px=hair_center.tolist(),
            clockwise_angle_degrees=theta,local_adjustment_px=[dx,dy],weapon_cut_exposed_pixels=score[0],
            weapon_overlap_pixels=overlap,output_components=components,attachment_problems=failures,
            material_counts={str(k):int((labels==k).sum()) for k in range(1,8)},tone=tone_audit,
            scarf_polygon_raw=scarves[i],hair_polygon_raw=hair[i],boot_polygon_raw=boots[i])
        print(fid,'head error',round(error,3),'center',body_center,'weapon',[dx,dy],failures,flush=True)
    contact_sheet(drawings,list(drawings),'flip-sheet.png',3,4)
    write('flip-audit.json',audit)
    return drawings,audit


DJ_A = [('D1', 1), ('D3', 1), ('D2', 5), ('D3', 5), ('D4', 3), ('D5', 1)]
DJ_B = [(f'R{i}', 2 if i < 7 else 3) for i in range(1, 9)]
ATTACK_NEW = [('a1', 2, 'startup'), ('a2', 2, 'startup'), ('m1', 2, 'startup'),
              ('m2', 1, 'startup'), ('a3', 2, 'startup'), ('a4', 2, 'active'),
              ('m3', 2, 'active'), ('a5', 3, 'recovery'), ('a6', 3, 'recovery'),
              ('h1a', 7, 'hold'), ('c6', 5, 'recovery')]


def jump_timelines(drawings):
    saved = read(HERE / 'fix8/timing.json')
    base = saved['clips']['double_jump']['ticks']
    origins = read(HERE / 'fix8/pose-origin.json')
    hips = {k: v['hip_art_px'][1] for k, v in origins['frames'].items()}
    reference = origins['reference_hip_art_y']
    start = next(i for i, t in enumerate(base) if t.get('impulse') == 'double_jump')
    variants = {name: deepcopy(base) for name in ('NOW', 'A timing', 'B flip')}
    for name, seq in (('A timing', DJ_A), ('B flip', DJ_B)):
        order = [fid for fid, count in seq for _ in range(count)]
        previous, offset = None, 0.0
        for i, tick in enumerate(variants[name]):
            age = i - start
            tick['visual_offset_px'] = 0.0
            if age < 0 or tick['height_px'] == 0:
                continue
            fid = order[age] if age < len(order) else tick['id']
            if len(order) <= age and tick['vy_px_s'] < 100:
                fid = 'D5'
            tick['id'] = fid
            tick['double_jump_tick'] = age + 1
            if age < len(order):
                tick['segment'] = 'double_jump'
            p = tick['height_px'] + preview.PIVOT[1] - reference
            if name == 'A timing':
                box = drawings[fid].getbbox()
                a, b = hips[fid] - box[1], box[3] - 1 - hips[fid]
                if age < len(order):
                    s = max(p, previous[0] + b, previous[1] - a) if previous else p
                    offset = s - p
                else:
                    offset = max(0.0, offset - 1.0)
                    s = p + offset
                foot, head = s - b, s + a
                tick.update(double_age_tick=age + 1, physical_hip_height=p, visual_hip_height=s,
                            head_height=head, foot_height=foot, visual_offset_px=offset,
                            render_height_px=s + hips[fid] - preview.PIVOT[1])
                if previous and age < len(order):
                    assert foot >= previous[0] - 1e-8 and head >= previous[1] - 1e-8
                previous = (foot, head)
            elif fid.startswith('R'):
                # build_flip registers its unscarfed body centroid to this reference.
                tick['render_height_px'] = tick['height_px']
            else:
                tick['render_height_px'] = tick['height_px'] + origins['frames'][fid]['lift_px']
            tick['pose_lift_px'] = tick['render_height_px'] - tick['height_px']
    for name, ticks in variants.items():
        assert len(ticks) == len(base)
        assert all(t['height_px'] == b['height_px'] and t['vy_px_s'] == b['vy_px_s']
                   and t['slide_x_px'] == b['slide_x_px'] for t, b in zip(ticks, base))
        for t in ticks:
            t['vfx'] = None  # Current strip and requested tick-2 spawn supersede stale saved VFX.
    return variants, start, saved['physics']


def jump_previews(drawings):
    variants, start, physics = jump_timelines(drawings)
    cloud_meta = read(HERE / 'fix8/vfx/manifest.json')
    assert tuple(cloud_meta['frame_size']) == airflow.FRAME_SIZE
    strip = image(HERE / 'fix8/vfx' / cloud_meta['file'])
    w, h = cloud_meta['frame_size']
    clouds = [strip.crop((i * w, 0, (i + 1) * w, h)) for i in range(len(cloud_meta['frame_ticks']))]
    cloud_order = [i for i, count in enumerate(cloud_meta['frame_ticks']) for _ in range(count)]
    assert strip.size == (w * len(clouds), h) and len(cloud_order) == 15
    outputs, spawn_records = [], {}
    for running in (False, True):
        width = 720 if running else 320
        spawns = {}
        for name, ticks in variants.items():
            source = variants['NOW'] if name == 'B flip' else ticks
            t = source[start + 1]
            pose = drawings[t['id']]
            alpha = np.asarray(pose)[..., 3] > 0
            sole_y = np.nonzero(alpha)[0].max()
            xs = np.nonzero(alpha[sole_y])[0]
            root = round(t['slide_x_px']) if running else 0
            world = [160 - 100 + root + float(xs.min() + xs.max()) / 2,
                     330 - 158 - round(t['render_height_px']) + int(sole_y) + 1]
            spawns[name] = dict(world_position_px=world, spawn_tick=start + 2,
                                source_pose=t['id'], duration_ticks=len(cloud_order), world_locked=True)
        frames = []
        for i in range(len(variants['NOW'])):
            panels = []
            for name, ticks in variants.items():
                t = ticks[i]
                effect = None
                age = i - start - 1
                if 0 <= age < len(cloud_order):
                    at = tuple(round(spawns[name]['world_position_px'][k] - cloud_meta['pivot'][k]) for k in (0, 1))
                    effect = (clouds[cloud_order[age]], at)
                panel = preview.render_frame(drawings[t['id']], t['render_height_px'],
                                             f"{name} | {t['id']} | tick {i + 1}",
                                             t['slide_x_px'] if running else 0.0,
                                             pixel_text=True, canvas_width=width, vfx=effect)
                if running:
                    # World-fixed ticks, independent in each column; no camera motion.
                    d = ImageDraw.Draw(panel)
                    for x in range(40, width - 20, 40):
                        d.line((x * 2, 662, x * 2, 672), fill=preview.GROUND, width=2)
                panels.append(panel)
            combined = Image.new('RGB', (width * 6, 720), BG)
            for col, panel in enumerate(panels):
                combined.paste(panel, (col * width * 2, 0))
            frames.append(combined)
        name = 'dj_compare_run' if running else 'dj_compare'
        for factor, suffix in ((1, ''), (4, '_slow4')):
            outputs.append(preview.save_gif(name + suffix, frames, factor=factor, output_dir=OUT))
        spawn_records[name] = spawns
        del frames
        print(name, 'rendered and decoded', flush=True)
    return dict(physics=physics, clips=variants, cloud_manifest=cloud_meta,
                cloud_spawns=spawn_records, files=outputs,
                sequence_A=DJ_A, sequence_B=DJ_B, source_timeline='fix8/timing.json')


def attack_previews(new_drawings, track, alignment):
    old = deepcopy(read(ROOT / 'game/assets/characters/elias/manifest.json')['clips']['attack_1'])
    new = deepcopy(old)
    new['frames'] = [dict(drawing='combo_' + fid, ticks=count, phase=phase,
                          dx=count * 12 / 7 if fid in ('a2', 'm1', 'm2', 'a3') else 0,
                          vx=[720 / 7, 720 / 7] if fid in ('a2', 'm1', 'm2', 'a3') else [0, 0], y_ref=0)
                     for fid, count, phase in ATTACK_NEW]
    assert sum(f['ticks'] for f in new['frames']) == 31
    assert sum(f['ticks'] for f in new['frames'] if f['phase'] == 'startup') == 9
    assert sum(f['ticks'] for f in new['frames'] if f['phase'] == 'active') == 4
    assert new['events'] == old['events'] and abs(sum(f['dx'] for f in new['frames']) - 12) < 1e-9
    drawings = {f['drawing'].removeprefix('combo_'): image(HERE / 'fix3/frames' / (f['drawing'] + '.png'))
                for f in old['frames']}
    drawings.update(new_drawings)
    rows, master = vfx.tool_points(track, alignment)
    heads = vfx.head_boxes(track, alignment, master)
    vfx.SWINGS['attack_1'] = {'m1', 'm2', 'a3', 'a4', 'm3', 'a5'}
    vfx.OUT = OUT / 'vfx'
    vfx.OUT.mkdir(exist_ok=True)
    # Keep pose-age decay, seeds and all VFX parameters; only evaluate the current
    # pose's actual root at each tick so a moving tail does not slide in world space.
    new_fx, new_ticks = [], []
    root = 0.0
    for i, f in enumerate(new['frames']):
        for j in range(f['ticks']):
            root += f['dx'] / f['ticks']
            partial = deepcopy(new)
            partial['frames'][i]['dx'] *= (j + 1) / f['ticks']
            layer = vfx.attack_frames('attack_1', partial, rows, master, heads)['front'][i]
            new_fx.append(layer)
            new_ticks.append(dict(id=f['drawing'].removeprefix('combo_'), root_x=root, phase=f['phase'], frame_index=i))
    meta = vfx.save_clip('attack_1', {'front': new_fx}, dict(frame_ticks=[1] * 31, ticks=31, tail_frames=0))
    new['vfx'] = meta
    write('vfx/manifest.json', dict(clips={'attack_1': meta}, scope='Only attack_1 regenerated; original attack_2 and attack_3 untouched.'))
    old_meta = read(HERE / 'fix3/vfx/manifest.json')['clips']['attack_1']
    old_strip = image(HERE / 'fix3' / old_meta['front'])
    ow, oh = old_meta['frame_size']
    old_fx = [old_strip.crop((i * ow, 0, (i + 1) * ow, oh)) for i in range(len(old['frames']))]
    old_ticks, root = [], 0.0
    for i, f in enumerate(old['frames']):
        for _ in range(f['ticks']):
            root += f['dx'] / f['ticks']
            old_ticks.append(dict(id=f['drawing'].removeprefix('combo_'), root_x=root, phase=f['phase'], frame_index=i))
    rendered = []
    for tick, (before, after) in enumerate(zip(old_ticks, new_ticks)):
        pair = Image.new('RGB', (768, 360), BG)
        for col, (label, t) in enumerate((('NOW', before), ('NEW', after))):
            panel = Image.new('RGBA', (384, 360), (*BG, 255))
            d = ImageDraw.Draw(panel)
            d.fontmode = '1'
            d.text((12, 12), f"{label} | {t['id']} | tick {tick + 1} | {t['phase']}", fill=preview.TEXT)
            d.line((20, 281, 364, 281), fill=preview.GROUND)
            anchor = np.array([180 + round(t['root_x']), 280])
            panel.alpha_composite(drawings[t['id']], tuple(anchor - [152, 149]))
            effect, pivot = (old_fx[t['frame_index']], old_meta['pivot']) if col == 0 else (new_fx[tick], vfx.ORIGIN.astype(int))
            panel.alpha_composite(effect, tuple(anchor - pivot))
            pair.paste(panel.convert('RGB'), (col * 384, 0))
        rendered.append(pair.resize((1536, 720), Image.Resampling.NEAREST))
    files = [preview.save_gif('attack_compare' + suffix, rendered, factor=factor, output_dir=OUT)
             for factor, suffix in ((1, ''), (4, '_slow4'), (8, '_slow8'))]
    contact_sheet(drawings, [fid for fid, _, _ in ATTACK_NEW], 'attack-sheet.png', 2, 4)
    plot = Image.new('RGBA', vfx.SIZE, (*BG, 255))
    plot.alpha_composite(drawings['a3'], tuple(vfx.ORIGIN.astype(int) + [12, 0] - [152, 149]))
    d = ImageDraw.Draw(plot)
    d.fontmode = '1'
    tracks = {}
    for label, clip, color in (('NOW', old, (255, 171, 99)), ('NEW', new, (100, 224, 255))):
        points, root = [], 0.0
        track_rows = []
        for frame_index, f in enumerate(clip['frames']):
            root += f['dx']
            fid = f['drawing'].removeprefix('combo_')
            tip = rows[fid]['tip'] + [root, 0]
            p = tuple(np.rint(tip + vfx.ORIGIN).astype(int))
            points.append(p)
            track_rows.append(dict(id=fid, tip_world_px=tip.tolist(), angle=rows[fid]['angle'], root_x=root))
            d.ellipse((p[0] - 2, p[1] - 2, p[0] + 2, p[1] + 2), fill=color)
            # Separate callout columns keep coincident recovery tips legible.
            x = 105 if label == 'NOW' else 440
            y = 85 + frame_index * 25
            end = (x + 45, y + 5) if label == 'NOW' else (x - 6, y + 5)
            d.line((p, end), fill=tuple(int(c * .45) for c in color), width=1)
            d.text((x, y), label + ' ' + fid, fill=color)
        d.line(points, fill=color, width=2 if label == 'NOW' else 1)
        tracks[label] = track_rows
    d.text((15, 15), 'NOW orange | NEW cyan | pose-end root positions | all attack_1 tips', fill=preview.TEXT)
    plot.convert('RGB').resize((1280, 880), Image.Resampling.NEAREST).save(OUT / 'attack_tip_track.png')
    swing = ['a2', 'm1', 'm2', 'a3', 'a4', 'm3', 'a5']
    deltas = [(rows[b]['angle'] - rows[a]['angle'] + 180) % 360 - 180 for a, b in zip(swing, swing[1:])]
    assert all(0 <= d <= 70 for d in deltas), deltas
    print('attack_compare rendered and decoded', flush=True)
    return dict(old_clip=old, new_clip=new, old_ticks=old_ticks, new_ticks=new_ticks, files=files,
                tip_tracks=tracks, swing_angle_deltas=deltas,
                vfx_sampling='31 tick cells; original pose-age algorithm and seeds; actual current tick root',
                vfx_head_occlusion='Original head_boxes exclusion, including new calibrated boxes')


def write_report(timing):
    checks = timing['integrity']
    jump, attack = timing['double_jump'], timing['attack']
    a_ticks = [t for t in jump['clips']['A timing'] if 'double_age_tick' in t]
    attack_geometry, flip_geometry = timing['attack_geometry'], timing['flip_geometry']
    attack_table = ['| 帧 | 后脚x / 目标 | 脚底y / 目标 | 头中心(x,y) | 头偏离区间(x,y) | 胯x | 头≤2px |',
                    '|---|---|---|---|---|---:|---|']
    for fid in ('m1', 'm2', 'm3'):
        row = attack_geometry[fid]
        point = lambda values: ', '.join(f'{v:.3f}' for v in values)
        attack_table.append(f"| {fid} | {row['rear_toe_x']} / {row['reference_rear_toe_x']} | {row['sole_y']} / {row['reference_sole_y']} | {point(row['head_center'])} | {point(row['head_interval_error_px'])} | {row['hip'][0]:.3f} | {'通过' if row['head_within_2px'] else '未通过'} |")
    attack_table += ['', '| 相邻帧 | 胯x变化 | ≤6px |', '|---|---:|---|']
    for row in attack_geometry['hip_transitions']:
        attack_table.append(f"| {row['previous']}→{row['current']} | {row['hip_dx_px']:.3f} | {'通过' if row['passed'] else '未通过'} |")
    flip_table = ['| 帧 | 头比例误差 | 身体质心(x,y) | 顺时针角 | 武器微调(dx,dy) | 截断端外露像素 | 贴合 |',
                  '|---|---:|---|---:|---|---:|---|']
    for fid, row in flip_geometry['frames'].items():
        flip_table.append(f"| {fid} | {row['head_error_pct']:+.3f}% | {point(row['body_centroid_px'])} | {row['clockwise_angle_degrees']}° | {point(row['local_adjustment_px'])} | {row['weapon_cut_exposed_pixels']} | {'未通过' if row['attachment_problems'] else '通过'} |")
    lines = ['# 二段跳与第一击离线预览 — fix9', '',
             '本轮只生成预览，没有接入游戏。全部结果来自任务指定的两张原图；没有联网、调用图像生成、使用浏览器或 computer-use。没有提交、推送、切换分支。', '',
             '## 时序与物理', '',
             '- 三列共用 fix8 已保存的 91 tick 物理轨迹，包含起跳、首个顶点后二跳、落地与前后待机；原地版只关闭水平位移。重力、速度、触发点、接地 tick 均相同。',
             '- NOW：D1×2、D2×3、D3×3、D4×2、D5×2，共12 tick，然后 D5 保持9 tick。',
             '- A：D1×1、D3×1、D2×5、D3×5、D4×3、D5×1，共16 tick，然后 D5 保持5 tick。',
             '- B：R1–R6 各2 tick、R7/R8各3 tick，共18 tick，然后 D5 保持3 tick。',
             '- 三列二跳第22 tick达到 vy≥100，接 L4×6、L5直至落地，j6×5。A的16 tick内头脚均只升不降；之后视觉偏移每tick减1px至零。',
             '- 原型只复用帧序与 max 公式。物理沿用 fix8，包括首跳首tick跳过重力；物理胯高采用 height + 158 − 90.40323237942081，避免原型硬编码58造成整体错位。', '',
             '## 云团', '',
             '- 直接读取 fix8/vfx/ 当前5格条图，持续15 tick；旧timing内嵌的7格元数据已过期，不使用。',
             '- 二跳第2 tick（完整片第35 tick）在脚底世界位置出生。A使用自己的D3脚底；B使用NOW同tick的D1脚底。位置固定，跑动版不会随角色漂移。', '',
             '## A逐tick高度', '',
             '单位 art px，向上为正；头脚取完整不透明范围与 pose-origin 胯点。连续值在光栅显示时统一取整。', '',
             '| 二跳tick | 帧 | 物理胯高p | 显示胯高s | 头高 | 脚高 | s−p |',
             '|---:|---|---:|---:|---:|---:|---:|']
    for t in a_ticks:
        lines.append(f"| {t['double_age_tick']} | {t['id']} | {t['physical_hip_height']:.3f} | {t['visual_hip_height']:.3f} | {t['head_height']:.3f} | {t['foot_height']:.3f} | {t['visual_offset_px']:.3f} |")
    lines += ['', '## 第一击与电弧', '',
              '- 新序列：a1×2、a2×2、m1×2、m2×1、a3×2、a4×2、m3×2、a5×3、a6×3、h1a×7、c6×5；共31 tick。',
              '- hit事件仍为零基tick9、持续4 tick。a4与m3构成active，各2 tick。a2/m1/m2/a3的7 tick每tick前进12/7 art px，总量12。',
              '- 电弧只重新生成第一击，运行时SWINGS={m1,m2,a3,a4,m3,a5}。复用vfx_combo的segment、weapon_arcs、随机种子、颜色、线宽、分叉、衰减和遮头规则。',
              '- 第一击VFX保存为31个逐tick格；保留按姿势计龄，只用当前tick真实前冲位置评估原函数，避免尾迹随root平移。第2、3击条图未写入。',
              '- 武器方向 a2→m1→m2→a3→a4→m3→a5 依次 -140、-85、-20、37、38、100、168°，从身后经头顶到身前，再经身下到身后。',
              '- 相邻挥击角变化：' + ', '.join(f'{v:.1f}°' for v in attack['swing_angle_deltas']) + '。轨迹图同时标出全部新旧姿势刀尖（含准备与收招）。', '',
              '## 新帧几何与武器微调', '',
              '完整原图标注、缩放、脚/头/胯检查与失败项写入 `tool_track_m.json`、`build-state.json`；不是以通过标记替代测量。', '',
              '### 第一击检查数据', '', '\n'.join(attack_table), '',
              '后脚x采用后侧靴尖；脚底线采用全帧脚底y148。现有a3后侧靴底本身在y144，前侧靴底在y148；不能把两种脚底定义混为一谈。头部参考a3原有body_calibration目标，避免当前idle_armed变化造成头部放大。', '',
              '### 翻滚检查数据', '', '\n'.join(flip_table), '',
              '质心只统计身体不含围巾，目标(100,90.403232)，整数像素放置引入每轴不足0.5px误差。7类材质全部调用tone_correct完整算法；倒置姿势的头发、靴子、围巾采用原图人工掩膜，完整映射与统计在flip-audit.json。',
              '背武器从tool_master.png同一高清段截取，先转为直立段，再绕头发质心将偏移(-21,-8)和武器一起旋转45–360°，之后才采样；未旋转back_tool_pixel.png。', '',
              '## 逐帧审阅与仍不理想处', '',
              '- 已逐格审阅原地二跳第1–91 tick、第一击第1–31 tick，以及全部11张新帧；review/保存分帧审阅图。',
              '- m1来源的站姿与a3支撑脚/头/胯相对关系不同。锁定指定脚点后，无法只靠统一缩放平移同时保证全部头胯阈值；具体失败数值见上文。没有擅自换图或新造身体变形。',
              '- m1→m2的头和躯干前跳在实际预览中可见，“人物不左右闪现”这一项未通过。m2头部x超限0.669px。m1/m2/m3的手与武器保持连接。',
              '- R1原图接近直立，而武器规定转45°；固定旋转与±3px平移未必能同时遮住截断端。翻滚未通过的贴合项逐帧列出，不作为已通过交付。',
              '- R1武器偏到头顶，R3贴在后脑右侧，R4大部分被身体遮住；三列跳跃中未见整体水平闪现。',
              '- R8接D5仍有抱膝到展开的轮廓跳变；身体质心的物理轨迹平稳不等同于轮廓连续。',
              '- A完全使用物理胯点，L5时与NOW/B保留的旧lift上限有约1px的垂直差异；接地与落地收尾仍同步。',
              '- NOW仍保留现有D2背武器问题；其他旧帧保持原始字节。',
              '- 本报告仅描述离线逐帧画面、轨迹和文件校验，未运行游戏，未确认实际手感。', '',
              '## 文件与完整性', '',
              f"- game/ 共{checks['game_files']}个文件，文件集合与每个SHA-256均与本轮开始一致。包括原有未提交改动。",
              f"- 全部受保护源文件共{checks['protected_files']}个，哈希不变。只新增fix9内预览与构建材料。",
              '- 所有GIF为2倍最近邻、深灰背景、英文顶部标签。保存时逐帧解码核对RGB及累计时长，正常速采用60Hz的GIF百分秒累计舍入。', '',
              '| GIF | 逻辑tick | GIF时长ms | 倍率 |', '|---|---:|---:|---:|']
    for f in jump['files'] + attack['files']:
        lines.append(f"| {f['file']} | {f['tick_count']} | {f['duration_ms']} | {f['speed_divisor']} |")
    lines += ['', '## 复现', '',
              '在仓库根运行：', '',
              '```powershell',
              '& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix9/build_fix9.py',
              '```', '',
              '`--previews` 复用本轮保存的新帧和几何信息重建预览；`--check` 只检查已有输出与受保护文件。所有文件留在fix9。', '']
    (OUT / 'report.md').write_text('\n'.join(lines), encoding='utf-8')


def check_outputs():
    protected = protected_check()
    timing = read(OUT / 'timing.json')
    for f in timing['double_jump']['files'] + timing['attack']['files']:
        with Image.open(OUT / f['file']) as gif:
            elapsed = 0
            for i in range(gif.n_frames):
                gif.seek(i)
                gif.load()
                elapsed += gif.info['duration']
            assert elapsed == f['duration_ms'] and gif.height == 720
    for fid in [f'R{i}' for i in range(1, 9)] + [f'combo_m{i}' for i in range(1, 4)]:
        im = image(OUT / 'frames' / (fid + '.png'))
        assert im.size == ((200, 175) if fid.startswith('R') else (304, 151))
        assert set(np.unique(np.asarray(im)[..., 3])) == {0, 255}
    print(json.dumps(protected | dict(gifs=7, new_frames=11, note='Integrity checks; geometry exceptions remain in report.'), ensure_ascii=True))


def main():
    if '--check' in sys.argv:
        check_outputs()
        return
    protected_check()
    (OUT / 'frames').mkdir(exist_ok=True)
    if '--previews' in sys.argv:
        state = read(OUT / 'build-state.json')
        new = {f'm{i}': image(OUT / 'frames' / f'combo_m{i}.png') for i in range(1, 4)}
        flips = {f'R{i}': image(OUT / 'frames' / f'R{i}.png') for i in range(1, 9)}
        track, alignment = state['track'], state['alignment']
        attack_audit, flip_audit = state['attack_audit'], state['flip_audit']
    else:
        new, track, alignment, attack_audit = build_attacks()
        flips, flip_audit = build_flip()
        write('build-state.json', dict(track=track, alignment=alignment,
                                       attack_audit=attack_audit, flip_audit=flip_audit))
    contact_sheet(flips, list(flips), 'flip-sheet.png', 3, 4)
    manifest = read(ROOT / 'game/assets/characters/elias/manifest.json')
    drawings = preview.load_drawings(manifest)
    drawings.update({p.stem: image(p) for p in (HERE / 'fix8/frames').glob('*.png')})
    drawings.update(flips)
    jump = jump_previews(drawings)
    attack = attack_previews(new, track, alignment)
    timing = dict(tick_rate=60, double_jump=jump, attack=attack,
                  flip_geometry=flip_audit, attack_geometry=attack_audit, integrity=protected_check())
    write('timing.json', timing)
    write_report(timing)
    check_outputs()


if __name__ == '__main__':
    main()
