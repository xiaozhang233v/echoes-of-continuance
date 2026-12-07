"""Offline fix16 adapter for the fix15 sprite pipeline; all writes stay here."""
import hashlib
import math
import re
import subprocess
import sys
from copy import deepcopy
from pathlib import Path

sys.dont_write_bytecode = True
OUT = Path(__file__).resolve().parent
HERE = OUT.parent
sys.path.insert(0, str(HERE / 'fix15'))
import build_fix15 as base

old, tone, preview, cm = base.old, base.tone, base.preview, base.cm
np, Image, ROOT = base.np, base.Image, base.ROOT
from PIL import ImageDraw
import compose_combo as cc
import detail_compare

for module in (base, base.prior, base.prior.prior, base.prior.prior.previous, old):
    module.OUT = OUT
read, write, image = base.read, base.write, base.image
D = cm.DENSITY
BG = preview.BG
MARKS = {
    'jr1': dict(head=[302,81,404,178], hip=[302,325], toe=[238,624], grip=[432,246], adj=['L1','L2']),
    'jr2': dict(head=[790,80,890,178], hip=[784,326], toe=[784,539], grip=[912,263], adj=['L2','L3']),
    'ja1': dict(head=[1260,119,1363,215], hip=[1265,371], toe=[1285,578], grip=[1388,307], adj=['L3','F1']),
    'jl2': dict(head=[1760,151,1860,248], hip=[1710,413], toe=[1780,620], grip=[1863,426], adj=['jl','idle0'], foot=[111,157], ref='jl'),
    'dm1b': dict(head=[472,93,602,208], hip=[602,414], toe=[488,732], grip=[430,143], adj=['dm1','d2'], foot=[115,136], ref='dm1', angle=-90,
                 hand=[[408,112],[432,110],[452,120],[462,137],[458,155],[449,171],[430,182],[398,169],[398,140]]),
    'dm2b': dict(head=[1336,116,1468,241], hip=[1361,440], toe=[1293,731], grip=[1464,304], adj=['dm2','d4'], foot=[120,136], ref='d4', angle=-14,
                 hand=[[1441,275],[1460,272],[1480,280],[1489,295],[1488,319],[1478,331],[1454,340],[1432,329],[1426,307]]),
    'rsA': dict(head=[278,93,376,188], hip=[266,338], toe=[220,591], grip=[269,362], adj=['rs1','rs2'], foot=[95,157], ref='rs1'),
    'rsB': dict(head=[780,102,877,196], hip=[746,345], toe=[691,565], grip=[780,340], adj=['rs2','rs3'], foot=[83,157], ref='rs3'),
    'stA': dict(head=[1216,98,1317,191], hip=[1258,352], toe=[1268,591], grip=[1198,374], adj=['st1','st2'], foot=[104,157], ref='st1'),
    'stB': dict(head=[1725,91,1826,183], hip=[1754,343], toe=[1769,591], grip=[1723,374], adj=['st3','idle0'], foot=[102,157], ref='st3'),
}
GROUPS = [('v30/raw/jmid2_body_c1.png', ['jr1','jr2','ja1','jl2']),
          ('v30/raw/dmid2_body_c1.png', ['dm1b','dm2b']),
          ('v30/raw/rmid_body_c2.png', ['rsA','rsB','stA','stB'])]
AIR = {'jr1','jr2','ja1'}
CLOTH = {
 'jr1': [[[281,268],[309,268],[329,255],[343,256],[338,283],[309,289],[278,287]],[[279,310],[317,309],[366,304],[405,309],[399,330],[373,341],[347,354],[318,353],[300,401],[277,428],[257,426],[266,386],[271,347]]],
 'jr2': [[[758,265],[789,268],[816,256],[832,249],[832,277],[802,289],[758,287]],[[757,313],[796,306],[849,302],[896,309],[888,329],[865,339],[837,359],[805,369],[779,358],[759,340]]],
 'ja1': [[[1225,269],[1257,280],[1283,270],[1301,261],[1300,294],[1287,323],[1245,326],[1238,308]],[[1237,351],[1281,350],[1325,362],[1369,389],[1374,396],[1356,408],[1338,410],[1325,397],[1303,412],[1262,401],[1236,381]]],
 'jl2': [[[1711,320],[1735,332],[1764,333],[1779,327],[1790,345],[1777,365],[1749,366],[1717,349]],[[1703,392],[1743,396],[1771,413],[1820,444],[1811,456],[1793,467],[1763,458],[1747,440],[1726,448],[1695,422]]],
 'rsA': [[[260,257],[287,251],[307,236],[315,240],[308,276],[283,291],[257,284]],[[218,329],[250,319],[292,327],[317,361],[345,409],[335,430],[306,431],[294,404],[275,428],[239,425],[226,387]]],
 'rsB': [[[741,266],[771,268],[795,250],[809,253],[806,276],[786,295],[756,290]],[[709,345],[745,330],[776,348],[800,375],[819,400],[801,415],[780,417],[773,403],[744,430],[722,420],[700,391]]],
 'stA': [[[1209,287],[1239,287],[1258,274],[1276,288],[1286,301],[1277,306],[1215,306]],[[1240,357],[1296,341],[1326,378],[1359,404],[1357,417],[1335,431],[1316,431],[1294,409],[1278,430],[1251,419],[1237,388]]],
 'stB': [[[1728,268],[1751,270],[1771,257],[1777,276],[1774,293],[1742,295]],[[1751,342],[1775,331],[1802,324],[1813,350],[1806,404],[1787,419],[1769,409],[1754,434],[1729,424],[1734,380]]],
 'dm1b': [[[518,239],[551,241],[584,261],[611,286],[648,316],[653,350],[620,361],[573,361],[543,340],[516,308]],[[553,399],[601,397],[651,394],[701,415],[743,450],[767,475],[752,499],[727,508],[692,489],[652,461],[632,464],[605,505],[578,514],[542,505],[517,528],[508,517],[528,473]]],
 'dm2b': [[[1298,320],[1314,330],[1332,358],[1364,364],[1397,375],[1396,389],[1319,389],[1296,370]],[[1301,415],[1345,415],[1390,408],[1434,438],[1488,455],[1532,476],[1516,495],[1476,507],[1447,490],[1407,476],[1389,487],[1366,509],[1329,507],[1307,527],[1293,513],[1297,485]]],
}
LEATHER = {
 'dm1b': [[[574,241],[590,253],[594,280],[579,310],[552,331],[538,326],[557,310],[575,277]],[[630,257],[644,273],[651,309],[626,333],[596,352],[571,351],[552,339],[566,337],[595,337],[626,316],[637,292]],[[603,397],[622,407],[569,450],[551,466],[540,456],[551,438]]],
 'dm2b': [[[1354,415],[1371,420],[1339,451],[1323,463],[1302,484],[1293,474],[1307,449],[1329,432]]],
}
for fid, mark in MARKS.items():
    if not fid.startswith('dm'):
        for key in ('head','hip','toe','grip'):
            mark[key] = (np.array(mark[key])*2172/2048).tolist()
for fid,toe in dict(rsA=[236,628],rsB=[732,603],stA=[1347,628],stB=[1877,628],dm1b=[490,734],dm2b=[1295,734]).items():
    MARKS[fid]['toe']=toe
SEQUENCES = {
    'jump_takeoff': [('j1',2),('jt',1),('L1',2)],
    'jump_rise': [('jr1',3),('L2',5),('jr2',1)],
    'jump_land': [('j6',2),('jl',2),('jl2',2)],
    'deflect': [('d1',2),('dm1',2),('dm1b',2),('d2',3),('d3',3),('dm2',2),('dm2b',2),('d4',3),('d5',7)],
    'run_start': [('rs1',2),('rsA',2),('rs2',2),('rsB',2),('rs3',1)],
    'run_stop': [('st1',2),('stA',2),('st2',2),('st3',1),('stB',1)],
}


def references():
    """Use the saved head calibrations and hip registrations, never new art."""
    refs = {}
    for row in read(HERE/'back_track.json')['frames']:
        c = row['body_calibration']
        hip = (np.array(row['hip'])*c['factor'] + row['body_offset_px'] +
               [0,(row.get('head_adjustment') or {}).get('dy_px',0)])/D
        refs[row['id']] = dict(scale=c['head_after']['scale'], hip=hip.tolist())
    for fid,row in read(HERE/'fix6/move_scale.json')['frames'].items():
        refs.setdefault(fid,{})['scale'] = row['head_after']['scale']
    for fid,row in read(HERE/'fix15/pose-origin.json')['frames'].items():
        refs.setdefault(fid,{})['hip'] = row['hip_art_px']
    for folder in ('fix10','fix15'):
        for fid,row in read(HERE/folder/'build-state.json')['mids'].items():
            refs[fid] = dict(scale=row['record']['body_calibration']['head_after']['scale'], hip=row['hip'])
    report = read(HERE.parent/'final_combo/deflect/compose-report.json')
    for row in report['frames']:
        fid = row['id']
        refs.setdefault(fid,{})['scale'] = row['body_calibration']['head_after']['scale']
        # Deflect pixel canvases are translated by export_godot's crop/pivot.
        refs[fid]['hip'] = {'d2':[132.,82.],'d4':[130.,91.]}.get(fid,[114.,90.])
    # Same idle head template used by compose_move.calibrate (HD target scale).
    refs['idle0'] = dict(scale=read(HERE/'back_track.json')['head_reference']['target_scale'], hip=[101.,98.])
    return refs


def classify(pixel, fid, head, exclude, transform):
    """fix15 saturation rule, frozen before the unchanged tone_correct call."""
    original = tone.head_box
    tone.head_box = lambda im, fid=None, exclude=None: head if fid in MARKS else original(im,fid,exclude)
    try:
        labels = tone.materials(pixel, exclude, fid)
    finally:
        tone.head_box = original
    rgb = np.asarray(pixel)[...,:3].astype(float)
    sat = (rgb.max(-1)-rgb.min(-1))/np.maximum(rgb.max(-1),1)
    threshold = read(HERE/'fix15/material-masks.json')['color_rule']['threshold']
    candidates = np.isin(labels,[1,2])
    labels[candidates] = np.where(sat[candidates]<=threshold,1,2)
    ix=tone.indices(pixel); valid=(ix>=0)&(ix<29)&~np.isin(labels,[6,7])&~exclude
    polygons=[]
    for material,regions in ((1,CLOTH[fid]),(2,LEATHER.get(fid,[]))):
        for polygon in regions:
            native=np.array(polygon)*(1 if fid.startswith('dm') else 2172/2048)
            points=[tuple(transform(p)) for p in native]
            stencil=Image.new('1',pixel.size);ImageDraw.Draw(stencil).polygon(points,fill=1)
            labels[np.asarray(stencil)&valid]=material
            polygons.append(dict(material=material,polygon=points))
    write(f'source/{fid}-material-masks.json',dict(threshold=threshold,frames=polygons))
    return labels


def build_frames(refs):
    """Thin adaptation of fix12.build_mids, called through fix15's helpers."""
    source = OUT/'source'; source.mkdir(exist_ok=True)
    (OUT/'frames').mkdir(exist_ok=True)
    marks = {}
    for filename, ids in GROUPS:
        width = image(HERE/filename).width
        for fid in ids:
            m = MARKS[fid]; m['source_width'] = width
            marks[fid] = [np.array(m[k])*2048/width for k in ('head','grip','hip','toe')] + [635*2048/width]
    bodies, records, split = cm.split_rows(GROUPS, marks, source)
    templates = cm.hp.templates(cm.norm)
    master = image(HERE.parent/'final_combo/tool_master.png')
    track = read(HERE/'fix15/build-state.json')['track']
    pad=math.ceil(2*D); top=cm.SIZE[1]+pad-int((cm.SIZE[1]+pad)/D)*D
    sampler_shift=np.array([1.,(pad-top)/D+1])
    crop_bottom=math.floor((round(158*D)-1+pad-top)/D)+3
    back_shift=np.array([0.,(pad-top)/D+159-crop_bottom])
    audit = read(OUT/'build-state.json')['mids'] if '--only' in sys.argv else {}
    for r in records:
        fid=r['id']; m=MARKS[fid]; held=fid.startswith('dm'); airborne=fid in AIR
        if '--only' in sys.argv and fid!=sys.argv[sys.argv.index('--only')+1]:continue
        body=bodies[fid]; origin=np.array(r['body_crop_origin']); local=lambda p:np.array(p)-origin
        roi=np.array(m['head'])-np.tile(origin,2)
        scales=[refs[k]['scale'] for k in m['adj']]; target=sum(scales)/2
        before=cm.norm.head_match(body,roi,templates,(roi[3]-roi[1])/190)
        factor=target/before['scale']
        for _ in range(5):
            scaled=cm.norm.resize_uniform(body,factor)
            after=cm.norm.head_match(scaled,roi*factor,templates,target)
            errors=[100*(after['scale']/s-1) for s in scales]
            if max(map(abs,errors))<=3: break
            factor*=target/after['scale']
        assert max(map(abs,errors))<=3,(fid,errors)
        size=(228,139) if held else (200,175)
        shift=np.array([48,-25] if fid=='dm1b' else [53,-25]) if held else np.array([0,0])
        final_shift=sampler_shift+shift if held else back_shift
        sampler=old.SAMPLER if held else detail_compare.sampler('area_sharp')
        def sample(layer,tool=None):
            p,crop=sampler['combo_pixel'](layer,old.PALETTE,tool)
            canvas=Image.new('RGBA',size)
            if held: at=tuple(np.array(crop[:2])+shift)
            else:
                px,_=old.SAMPLER['combo_point']((100*D,158*D),cm.SIZE,crop)
                at=(round(100-px),158-p.height)
            canvas.alpha_composite(p,at)
            assert np.count_nonzero(np.asarray(canvas)[...,3])==np.count_nonzero(np.asarray(p)[...,3]),(fid,'clipping')
            return canvas
        sole=int(np.nonzero(np.asarray(scaled)[...,3]>127)[0].max())
        if held:
            offset=np.rint([(m['foot'][0]-final_shift[0])*D-local(m['toe'])[0]*factor,
                             (m['foot'][1]-1-final_shift[1])*D-sole]).astype(int)
        else:
            x=100*D-local(m['hip'])[0]*factor if airborne else m['foot'][0]*D-local(m['toe'])[0]*factor
            offset=np.rint([x,158*D-1-sole]).astype(int)
        layer=Image.new('RGBA',cm.SIZE);layer.alpha_composite(scaled,tuple(offset))
        assert np.count_nonzero(np.asarray(layer)[...,3])==np.count_nonzero(np.asarray(scaled)[...,3]),(fid,'HD clipping')
        empty=Image.new('RGBA',cm.SIZE); body_pixel=sample(layer,empty)
        if held:
            offset[1]+=round((m['foot'][1]-(body_pixel.getbbox()[3]-1))*D)
            layer=Image.new('RGBA',cm.SIZE);layer.alpha_composite(scaled,tuple(offset))
            body_pixel=sample(layer,empty)
        x,y,w,h=after['box']
        head=(np.array([x,y,x+w,y+h])+np.tile(offset,2))/D+np.tile(final_shift,2)
        head=tuple(int(v)+(-2 if i<2 else 3) for i,v in enumerate(head))
        r.update(body_calibration=dict(factor=factor,head_before=before,head_after=after,head_error_pct=100*(after['scale']/target-1)),
                 body_offset_px=offset.tolist(),annotations_native=m,angle=m.get('angle',0),
                 layer='front' if held else 'behind',length_scale=1.,width_scale=1.)
        hand_final=np.zeros(size[::-1],dtype=bool); tool_pixel=Image.new('RGBA',size); pixel=body_pixel
        if held:
            grip=local(m['grip'])*factor+offset
            tool,matrix=cc.render_tool(master,track['master']['grip'],r,track['master']['shared_scale'],grip,cm.SIZE,D)
            composed=Image.alpha_composite(layer,tool)
            polygon=[local(p) for p in m['hand']]
            hm=Image.new('L',body.size);ImageDraw.Draw(hm).polygon([tuple(p) for p in polygon],fill=255)
            data=np.array(body);data[...,3]=np.minimum(data[...,3],np.asarray(hm))
            hand=Image.new('RGBA',cm.SIZE);hand.alpha_composite(cm.norm.resize_uniform(Image.fromarray(data),factor),tuple(offset))
            composed.alpha_composite(hand)
            pixel=sample(composed,tool);tool_pixel=sample(tool,tool)
            mask=Image.new('L',size)
            ImageDraw.Draw(mask).polygon([tuple(p*factor/D+offset/D+final_shift) for p in polygon],fill=255)
            hand_final=np.asarray(mask)>0
            r.update(grip=local(m['grip']).tolist(),output_grip_px=grip.tolist(),tool_matrix=matrix.tolist(),
                     grip_art_px=(grip/D+final_shift).tolist())
        excluded=(np.asarray(tool_pixel)[...,3]>0)&~hand_final
        labels=classify(pixel,fid,head,excluded,lambda p:(p-origin)*factor/D+offset/D+final_shift)
        original_head,original_materials=tone.head_box,tone.materials
        tone.head_box=lambda im,fid=None,exclude=None:head if fid in MARKS else original_head(im,fid,exclude)
        tone.materials=lambda im,exclude=None,fid=None:labels.copy() if fid in MARKS else original_materials(im,exclude,fid)
        try:corrected,labels,toned=tone.correct(pixel,fid,exclude=excluded)
        finally:tone.head_box,tone.materials=original_head,original_materials
        corrected.save(source/f'{fid}-body-corrected.png')
        if not held:
            yy,xx=np.nonzero(labels>=6);centroid=np.array([xx.mean(),yy.mean()])
            anchor=np.rint(centroid+[-21,-8]).astype(int)
            candidates=sorted(((dx,dy) for dx in range(-3,4) for dy in range(-3,4)),key=lambda p:(p[0]**2+p[1]**2,abs(p[0])+abs(p[1]),p))
            trials=[]
            for delta in candidates:
                at=anchor+delta
                try:full=cm.place_back_tool(image(HERE/'back_tool_pixel.png'),corrected,r,at.tolist())
                except AssertionError:
                    trials.append(dict(delta=list(delta),record=deepcopy(r)))
                    continue
                corrected=full;break
            else:
                # Rejected diagnostic artwork only: keep original assertions and
                # their failures. --check returns nonzero; never accept this frame.
                best=min(trials,key=lambda t:(len(t['record']['visibility']['failures']),
                    t['record']['visibility']['exposed_cut_end_pixels'],
                    -t['record']['visibility']['lower_half_overlap_pixels'],sum(v*v for v in t['delta'])))
                delta=best['delta'];r=best['record'];at=anchor+delta
                tool=Image.new('RGBA',size);tool.alpha_composite(image(HERE/'back_tool_pixel.png'),tuple(at))
                corrected=Image.alpha_composite(tool,corrected)
                r['rejected_diagnostic']=True
            r['attachment_trials']=[dict(delta=t['delta'],visibility=t['record']['visibility']) for t in trials]
            r.update(hair_centroid_px=centroid.tolist(),back_tool_top_left=at.tolist(),anchor_adjustment_px=list(delta))
        hip=(local(m['hip'])*factor+offset)/D
        lift=float(hip[1]-read(HERE/'fix15/pose-origin.json')['reference_hip_art_y']) if airborne else 0.
        r.update(hip_art_px=(hip if not held else hip+final_shift).tolist(),raw_lift_px=lift,lift_px=lift)
        corrected.save(OUT/'frames'/f'{fid}.png');body_pixel.save(source/f'{fid}-body-pixel.png')
        pixel.save(source/f'{fid}-tone-input.png');tool_pixel.save(source/f'{fid}-weapon.png')
        Image.fromarray(labels).save(source/f'{fid}-material-labels.png')
        toe=(local(m['toe'])*factor+offset)/D+final_shift
        foot=[int(round(toe[0])),body_pixel.getbbox()[3]-1]
        assert foot[1]==(136 if held else 157),(fid,foot)
        if not airborne:assert abs(foot[0]-m['foot'][0])<=1,(fid,foot,m['foot'])
        audit[fid]=dict(record=r,head_box=head,head_neighbor_errors_pct=errors,head_scale=after['scale'],
                        foot=foot,hip=r['hip_art_px'],lift_px=lift,tone=toned)
        write('build-state.json',dict(mids=audit,split=split))
        print(fid,'foot',foot,'head errors',errors,'lift',lift,flush=True)
    write('build-state.json',dict(mids=audit,split=split))
    return audit


def prepare_tone():
    # reference_boxes scans obsolete combo tracks after integration. The idle
    # branch's exact original box is sufficient here and keeps its labels intact.
    idle=image(HERE/'fix15/source/reference-idle.png')
    tone.reference_boxes=lambda:{hashlib.sha256(idle.tobytes()).hexdigest():(106,11,132,36)}
    current,labels=tone.idle_reference()
    assert current.tobytes()==idle.tobytes()
    assert np.array_equal(labels,np.array(Image.open(HERE/'fix15/source/reference-idle-labels.png')))


def new_clips(manifest, mids):
    clips=deepcopy(manifest['clips'])
    prior=read(HERE/'fix15/timing.json')['new_clips']['deflect']
    steps=[d for f in prior['frames'] for d in f['dx_per_tick']]
    for name,sequence in SEQUENCES.items():
        frames=[]; age=0
        for fid,n in sequence:
            step=steps[age:age+n] if name=='deflect' else [0.]*n
            dx=sum(step);vx=dx/n*120
            frames.append(dict(drawing=('deflect_' if name=='deflect' else 'move_')+fid,
                               ticks=n,dx=dx,vx=[vx,vx],dx_per_tick=step,phase='preview'))
            age+=n
        clips[name].update(frames=frames,ticks=age,preview_only=True)
        clips[name].pop('retime',None)
    clips['jump_rise'].update(loop=False,hold_last=True,next=None)
    lifts=base.lift_table(read(HERE/'fix15/build-state.json'))
    clips['jump_fall'].update(frames=[dict(drawing='move_ja1',ticks=2,pose_lift_px=mids['ja1']['lift_px'])]+
        [dict(drawing='move_F1',ticks=1,pose_lift_px=v) for v in lifts]+
        [dict(drawing='move_F2',ticks=6,pose_lift_px=12.)],ticks=14,hold_last=True,loop=False,next=None)
    for name in SEQUENCES.keys()|{'jump_fall'}:
        clips[name]['source_sheet']=clips[name].pop('sheet')
    assert len(steps)==26 and math.isclose(sum(steps),-11)
    assert math.isclose(sum(f['dx'] for f in clips['deflect']['frames']),-11)
    return clips


def frame_at(clip,age):
    if clip.get('loop'):age%=clip['ticks']
    for i,f in enumerate(clip['frames']):
        if age<f['ticks']:return i,f
        age-=f['ticks']
    return len(clip['frames'])-1,clip['frames'][-1]


def physics(manifest):
    """Current player.gd formula and fix4_timelines' 60 Hz Euler integration."""
    scene=(ROOT/'game/player/player_texel1.tscn').read_text(encoding='utf-8')
    values={k:float(re.search(r'^'+k+r' = ([\d.]+)',scene,re.M)[1]) for k in
            ('apex_hang_speed','apex_gravity_scale','apex_compensation_scale','run_decel')}
    values.update(gravity=manifest['physics_reference']['fall_gravity_screen_px_s2']/2,
                  run_speed=manifest['physics_reference']['run_speed']/2,run_accel=1900.,
                  apex_enter_vy=-100.,fall_enter_vy=100.)
    values['jump_speed']=math.sqrt(2*values['gravity']*manifest['physics_reference']['jump_apex_art_px']-
                                  values['apex_hang_speed']**2*values['apex_compensation_scale'])
    assert values['apex_hang_speed']==230 and values['apex_compensation_scale']==.78
    return values


def timelines(manifest, clips, mids):
    ph=physics(manifest); origins=read(HERE/'fix15/pose-origin.json')['frames']
    origins.update({fid:row['record'] for fid,row in mids.items() if fid in AIR})
    result={}
    for side,active in (('NOW',manifest['clips']),('NEW',clips)):
        def tick(name,age,**extra):
            i,f=frame_at(active[name],age)
            fid=f['drawing'].removeprefix('move_').removeprefix('deflect_')
            return dict(clip=name,frame_index=i,id=fid,height_px=0.,root_x=0.,pose_lift_px=0.,**extra)
        idle=lambda n:[tick('idle',i) for i in range(n)]
        jump=idle(12);height=0.;vy=-ph['jump_speed'];segment='';age=0
        for air_tick in range(1,181):
            scale=0. if air_tick==1 else ph['apex_gravity_scale'] if abs(vy)<ph['apex_hang_speed'] else 1.
            vy+=ph['gravity']/60*scale;height=max(0.,height-vy/60)
            if height==0:
                jump.extend(tick('jump_land',i) for i in range(active['jump_land']['ticks']));break
            name='jump_takeoff' if air_tick<=5 else 'jump_rise' if vy<-100 else 'jump_apex' if vy<100 else 'jump_fall'
            age=age+1 if name==segment else 0; segment=name
            row=tick(name,age,air_tick=air_tick,vy=vy,gravity_scale=scale)
            row['height_px']=height
            if side=='NEW':
                row['pose_lift_px']=active[name]['frames'][row['frame_index']].get('pose_lift_px',origins.get(row['id'],{}).get('lift_px',0.))
            jump.append(row)
        else:raise AssertionError('Jump did not land')
        jump+=idle(12)
        run=idle(12);vx=0.;x=0.
        # 9 startup ticks, one current 48-frame running cycle, then release.
        for name,duration in [('run_start',9),('run',48),('run_stop',active['run_stop']['ticks'])]:
            phase=0.
            for age in range(duration):
                vx=max(0.,vx-ph['run_decel']/60) if name=='run_stop' else min(ph['run_speed'],vx+ph['run_accel']/60)
                x+=vx/60
                row=tick(name,int(phase) if name=='run' else age,vx_art_px_s=vx)
                row['root_x']=x;run.append(row)
                phase+=max(.35,min(1.,vx/ph['run_speed'])) if name=='run' else 1.
        # Continue physical braking through idle if it outlasts the animation.
        for row in idle(12):
            vx=max(0.,vx-ph['run_decel']/60);x+=vx/60;row['root_x']=x;row['vx_art_px_s']=vx;run.append(row)
        deflect=[tick('idle_armed',i) for i in range(12)];x=0.
        for age in range(active['deflect']['ticks']):
            row=tick('deflect',age);f=active['deflect']['frames'][row['frame_index']]
            x+=sum(f['vx'])/2/120;row['root_x']=x;deflect.append(row)
        for i in range(12):
            row=tick('idle_armed',i);row['root_x']=x;deflect.append(row)
        assert math.isclose(x,-11.,abs_tol=1e-9)
        result[side]=dict(jump=jump,run=run,deflect=deflect)
    return result,ph


def load_art(manifest):
    cells={};drawings={}
    for name in ('idle','idle_armed','run','run_start','run_stop','jump_takeoff','jump_rise','jump_apex','jump_fall','jump_land','deflect'):
        clip=manifest['clips'][name];w,h=clip['frame_size'];strip=image(preview.GAME/clip['sheet'])
        for i,f in enumerate(clip['frames']):
            cell=strip.crop((i*w,0,(i+1)*w,h));cells[name,i]=cell
            fid=f['drawing'].removeprefix('move_').removeprefix('deflect_')
            drawings.setdefault(fid,cell)
    drawings['idle0']=preview.load_drawings(manifest)['idle0']
    for fid in ['L1','L2','L3','F1','F2','j1','jt','j6','jl']:
        p=HERE/'fix15/frames'/f'{fid}.png'
        if p.exists():drawings[fid]=image(p)
        else:drawings[fid]=image(HERE/'fix8/frames'/f'{fid}.png')
    drawings.update({fid:image(OUT/'frames'/f'{fid}.png') for fid in MARKS})
    return cells,drawings


def save_pair(name,frames):
    """Original exact palette codec; explicit task GIF pacing replaces 10ms ticks."""
    colors=sorted({color for frame in frames for _,color in frame.getcolors(256)})
    assert len(colors)<=256
    palette=[v for c in colors for v in c]+[0]*(768-len(colors)*3)
    lookup=np.zeros(1<<24,dtype=np.uint8)
    for i,(r,g,b) in enumerate(colors):lookup[(r<<16)|(g<<8)|b]=i
    encoded=[]
    for frame in frames:
        rgb=np.asarray(frame,dtype=np.uint32);indices=lookup[(rgb[...,0]<<16)|(rgb[...,1]<<8)|rgb[...,2]]
        p=Image.fromarray(indices);p.putpalette(palette);encoded.append(p)
        assert p.convert('RGB').tobytes()==frame.tobytes()
    durations=[30 if i%2==0 else 40 for i in range(len(frames))];durations[-1]+=500
    files=[]
    for factor,suffix in ((1,''),(4,'_slow4')):
        path=OUT/f'{name}{suffix}.gif';delays=[v*factor for v in durations]
        encoded[0].save(path,save_all=True,append_images=encoded[1:],duration=delays,loop=0,optimize=False,disposal=2)
        with Image.open(path) as gif:
            assert gif.n_frames==len(frames)
            for i,frame in enumerate(frames):
                gif.seek(i);assert gif.info['duration']==delays[i]
                assert gif.convert('RGB').tobytes()==frame.tobytes()
        files.append(dict(file=path.name,stored_frames=len(frames),duration_ms=sum(delays),durations_ms=delays,
                          sampled_ticks=list(range(1,2*len(frames)+1,2)),speed_divisor=factor,
                          decoded_rgb_sha256=[hashlib.sha256(frame.tobytes()).hexdigest() for frame in frames]))
    return files


def previews(manifest,clips,mids):
    ticks,ph=timelines(manifest,clips,mids);cells,drawings=load_art(manifest);files=[]
    (OUT/'review').mkdir(exist_ok=True)
    for name in ('jump','run','deflect'):
        width=640 if name=='run' else 320
        count=max(len(ticks[side][name]) for side in ('NOW','NEW'));renders=[]
        for i in range(count):
            pair=Image.new('RGB',(width*4,720),BG)
            for col,side in enumerate(('NOW','NEW')):
                row=ticks[side][name][min(i,len(ticks[side][name])-1)]
                current=manifest['clips'][row['clip']];fid=row['id']
                use_new=side=='NEW' and (row['clip'] in SEQUENCES or row['clip'].startswith('jump'))
                im=drawings[fid] if use_new else cells[row['clip'],row['frame_index']]
                pivot=([114,137] if row['clip']=='deflect' else [100,158]) if use_new else current.get('pivot',manifest['character_canvas']['pivot'])
                previous_pivot=preview.PIVOT;preview.PIVOT=tuple(pivot)
                rejection=' | ATTACHMENT FAIL' if side=='NEW' and mids.get(fid,{}).get('record',{}).get('rejected_diagnostic') else ''
                try:frame=preview.render_frame(im,row['height_px']+row['pose_lift_px'],f'{side} | {fid} | tick {i+1}{rejection}',
                                                row['root_x'],pixel_text=True,canvas_width=width)
                finally:preview.PIVOT=previous_pivot
                pair.paste(frame,(col*width*2,0))
            renders.append(pair)
        files+=save_pair(name+'_compare',renders[::2])
        # Every tick remains available for offline visual review, including omitted GIF ticks.
        for start in range(0,count,8):
            page=Image.new('RGB',(width*4,360*4),BG)
            for j,frame in enumerate(renders[start:start+8]):
                page.paste(frame.resize((width*2,360),Image.Resampling.NEAREST),((j%2)*width*2,(j//2)*360))
            page.save(OUT/'review'/f'{name}-{start+1:03}.png')
    sheet=Image.new('RGB',(228*3,195*10),BG);draw=ImageDraw.Draw(sheet)
    for row,(fid,m) in enumerate(MARKS.items()):
        for col,k in enumerate([m['adj'][0],fid,m['adj'][1]]):
            im=drawings[k];pivot=(114,137) if k in ('d2','d4','dm1','dm2','dm1b','dm2b') else (100,158)
            at=(col*228+114-pivot[0],row*195+20+158-pivot[1]);sheet.paste(im,at,im)
            label=k+(' [ATTACHMENT FAIL]' if mids.get(k,{}).get('record',{}).get('rejected_diagnostic') else '')
            draw.text((col*228+8,row*195+4),label,fill=preview.TEXT)
    sheet.resize((sheet.width*3,sheet.height*3),Image.Resampling.NEAREST).save(OUT/'new-frames.png')
    return dict(tick_rate=60,old_clips={k:manifest['clips'][k] for k in SEQUENCES.keys()|{'jump_apex','jump_fall'}},
                new_clips={k:clips[k] for k in SEQUENCES.keys()|{'jump_apex','jump_fall'}},
                physics=ph,timelines=ticks,files=files,mids=mids)


def acceptance(timing):
    manifest=read(preview.GAME/'manifest.json');_,drawings=load_art(manifest);refs=references()
    result=dict(frames={},pelvis={},failures=[])
    mean=lambda im:float((np.asarray(im)[...,:3]@tone.LUMA)[np.asarray(im)[...,3]>0].mean())
    for fid,m in MARKS.items():
        row=timing['mids'][fid];r=row['record'];im=drawings[fid]
        neighbors=[mean(drawings[k]) for k in m['adj']];target=sum(neighbors)/2;actual=mean(im)
        hip_x=row['hip'][0]-(114 if fid.startswith('dm') else 100)
        neighboring_x=[refs[k]['hip'][0]-(114 if k in ('dm1','dm2','d2','d4') else 100) for k in m['adj']]
        attachment=r.get('visibility',{}).get('failures',[])
        values=dict(mean_luma=actual,neighbor_luma=neighbors,target_luma=target,luma_error=actual-target,
                    head_neighbor_errors_pct=row['head_neighbor_errors_pct'],head_scale=row['head_scale'],
                    foot=row['foot'],foot_reference=m.get('ref'),lift_px=row['lift_px'],hip_x_relative_pivot=hip_x,
                    hip_neighbor_x_relative_pivot=neighboring_x,hip_x_steps=[hip_x-neighboring_x[0],neighboring_x[1]-hip_x],
                    weapon_position=r.get('back_tool_top_left',r.get('grip_art_px')),weapon_angle=r.get('angle',0),
                    anchor_delta=r.get('anchor_adjustment_px'),attachment_failures=attachment)
        result['frames'][fid]=values
        if abs(actual-target)>4+1e-9:result['failures'].append(f'{fid}: brightness delta {actual-target:+.6f} exceeds 4')
        if max(map(abs,row['head_neighbor_errors_pct']))>3+1e-9:result['failures'].append(f'{fid}: head difference exceeds 3%')
        if attachment:result['failures'].append(f'{fid}: attachment failed: '+', '.join(attachment))
    origins=read(HERE/'fix15/pose-origin.json');reference=origins['reference_hip_art_y']
    origins['frames']['ja1']=timing['mids']['ja1']['record'];rows=[]
    for i,t in enumerate(timing['timelines']['NEW']['jump']):
        if t['id'] not in ('ja1','F1','F2'):continue
        hip=origins['frames'][t['id']]['hip_art_px'][1]
        offset=hip-t['pose_lift_px']-reference
        raster=hip-round(t['height_px']+t['pose_lift_px'])+t['height_px']-reference
        rows.append(dict(tick=i+1,id=t['id'],lift_px=t['pose_lift_px'],offset_px=offset,
                         delta_px=offset-rows[-1]['offset_px'] if rows else 0.,raster_offset_px=raster,
                         raster_delta_px=raster-rows[-1]['raster_offset_px'] if rows else 0.))
    maximum=max(abs(r['delta_px']) for r in rows)
    result['pelvis']=dict(rows=rows,max_per_tick_px=maximum,max_raster_per_tick_px=max(abs(r['raster_delta_px']) for r in rows))
    if maximum>1.5+1e-9:result['failures'].append('ja1/F1/F2: continuous pelvis step exceeds 1.5 px')
    return result


def check_outputs():
    timing=read(OUT/'timing.json');mids=timing['mids'];manifest=read(preview.GAME/'manifest.json')
    assert set(mids)==set(MARKS)
    integrity=old.protected_check()
    paths={p.relative_to(ROOT).as_posix() for directory in (ROOT/'game',HERE) for p in directory.rglob('*')
           if p.is_file() and not p.is_relative_to(OUT)}
    assert paths==set(read(OUT/'baseline.json')),'Protected inventory changed'
    for key,args in [('branch',['branch','--show-current']),('head',['rev-parse','HEAD'])]:
        assert subprocess.check_output(['git',*args],cwd=ROOT,encoding='utf-8').strip()==(OUT/f'initial-{key}.txt').read_text(encoding='utf-8').strip()
    for name,seq in SEQUENCES.items():
        clip=timing['new_clips'][name]
        assert [(f['drawing'].removeprefix('move_').removeprefix('deflect_'),f['ticks']) for f in clip['frames']]==seq
        assert clip['ticks']==sum(n for _,n in seq)
    rise=timing['new_clips']['jump_rise'];assert rise['hold_last'] and not rise['loop'] and rise['next'] is None
    for name,clip in timing['old_clips'].items():assert clip==manifest['clips'][name]
    f=timing['new_clips']['jump_fall'];assert f['hold_last'] and not f['loop'] and f['frames'][0]['ticks']==2
    assert [r['pose_lift_px'] for r in f['frames'][1:7]]==base.lift_table(read(HERE/'fix15/build-state.json'))
    steps=[d for f in timing['new_clips']['deflect']['frames'] for d in f['dx_per_tick']]
    assert np.allclose(steps,[-1.]*8+[-.6]*5+[0.]*13)
    for f in timing['new_clips']['deflect']['frames']:
        assert math.isclose(f['dx'],sum(f['dx_per_tick']),abs_tol=1e-9)
        assert all(math.isclose(v,f['dx']/f['ticks']*120,abs_tol=1e-9) for v in f['vx'])
    for side in ('NOW','NEW'):
        rows=timing['timelines'][side]
        assert math.isclose(rows['deflect'][-1]['root_x'],-11.,abs_tol=1e-9)
        assert len({t['root_x'] for t in rows['run'][-12:]})==1,'Post-stop drift'
        air=[t for t in rows['jump'] if t['height_px']>0]
        assert len(air)==44 and math.isclose(max(t['height_px'] for t in air),113.7562521267,abs_tol=1e-7)
    assert timing['physics']==physics(manifest)
    for source,ids in GROUPS:
        for index,fid in enumerate(ids,1):
            r=mids[fid]['record'];im=image(OUT/'frames'/f'{fid}.png')
            assert r['source']==source and r['source_frame']==index
            assert im.size==((228,139) if fid.startswith('dm') else (200,175))
            assert set(np.unique(np.asarray(im)[...,3]))=={0,255}
            tone.indices(im)
            if fid.startswith('dm'):
                assert r['angle']==MARKS[fid]['angle'] and r['layer']=='front'
                assert abs(r['raster_length_art_px']-46)<=.5
            else:
                assert max(map(abs,r['anchor_adjustment_px']))<=3
                assert (np.rint(np.array(r['hair_centroid_px'])+[-21,-8]).astype(int)+r['anchor_adjustment_px']).tolist()==r['back_tool_top_left']
                saved=image(OUT/'source'/f'{fid}-body-corrected.png');trial=deepcopy(r)
                try:composed=cm.place_back_tool(image(HERE/'back_tool_pixel.png'),saved,trial,r['back_tool_top_left'])
                except AssertionError:
                    assert r.get('rejected_diagnostic') and trial['visibility']['failures']==r['visibility']['failures']
                    layer=Image.new('RGBA',im.size);layer.alpha_composite(image(HERE/'back_tool_pixel.png'),tuple(r['back_tool_top_left']))
                    composed=Image.alpha_composite(layer,saved)
                assert composed.tobytes()==im.tobytes()
            assert mids[fid]['foot'][1]==(136 if fid.startswith('dm') else 157)
            if fid in AIR:
                assert math.isclose(r['hip_art_px'][1]-r['lift_px'],read(HERE/'fix15/pose-origin.json')['reference_hip_art_y'],abs_tol=1e-9)
    assert Image.open(OUT/'new-frames.png').size==(2052,5850)
    for meta in timing['files']:
        factor=meta['speed_divisor'];expected=[(30 if i%2==0 else 40)*factor for i in range(meta['stored_frames'])];expected[-1]+=500*factor
        assert meta['durations_ms']==expected and meta['duration_ms']==sum(expected)
        with Image.open(OUT/meta['file']) as gif:
            assert gif.n_frames==meta['stored_frames'] and gif.info['loop']==0
            for i,delay in enumerate(expected):
                gif.seek(i);assert gif.info['duration']==delay
                assert hashlib.sha256(gif.convert('RGB').tobytes()).hexdigest()==meta['decoded_rgb_sha256'][i]
    actual=acceptance(timing)
    assert actual==timing['acceptance']
    result=dict(integrity=integrity,structural_checks='passed',acceptance=actual,accepted=not actual['failures'])
    write('verification.json',result)
    print(__import__('json').dumps(dict(structural_checks='passed',integrity=integrity,acceptance_failures=actual['failures']),ensure_ascii=True),flush=True)
    return result


def report(timing,verification):
    a=timing['acceptance'];integrity=verification['integrity']
    status='Preview generated; acceptance failed.' if a['failures'] else 'Preview generated; numerical acceptance passed.'
    lines=['# Movement in-between preview fix16','', f'**{status}**', '',
      'Offline flat-ground animation comparison only. No game integration, execution or confirmation of feel. Outputs stay in fix16/. Only build_fix16.py was added. Existing scripts, art and frames are unchanged. No network, image generation, computer-use, browser, commits, pushes or branch switches.', '',
      '## Failed checks','']
    lines += ['- '+s for s in a['failures']]
    lines += ['', 'stA/stB are rejected diagnostic frames marked ATTACHMENT FAIL to show conflicts between the selected art and fixed back weapon anchor. The original cm.place_back_tool assertions ran on every candidate at unchanged thresholds. Where no candidate passed, the build saved the failures and least-defective candidate. Final --check returns nonzero; diagnostic outputs do not pass acceptance.', '',
      'For stA about 30 requested head scales were tested; for stB, 6 targeted probes. Candidates had to match measured head scale within ≤3% of both neighbors. Every ±3 px grid was checked. None passed every attachment assertion. This bounded test does not prove infeasibility over continuous parameters. Delivery uses the standard mean neighboring head target rather than a trial scale chosen for attachment.', '',
      'Dark frames keep the default tone_correct process. Read-only comparisons of existing polish=False / skip_dark=True options still failed ±4 on three airborne frames. Clothing was not relabeled as leather and no global brightening was added to force results.', '',
      '## Reused code and coordinates','',
      'Import original splitting, head template calibration, final_combo weapon composition, area_sharp/original combined 120 px sampling, tone_correct.correct and attachment assertions via fix15/build_fix15.py. fix16 adapts only the specified 10 annotations, source groups, ground foot positions and timing. The six F1 lift values call fix15.lift_table directly.', '',
      'Jump/run originals are 2172×724. Annotations convert from 2048 display coordinates to native size. Dodge originals are 1983×793. source/ stores component crops, sampling inputs, material labels/polygons, weapon layers and corrected art. build-state.json records native annotations and full measurements. Existing frames are read as supplied.', '',
      'Use the fix15 saturation threshold 0.247311828 to separate gray clothing and brown leather. Annotated jacket/trouser interior polygons then enforce dark cloth, and belt/cross-body strap/leg strap polygons restore leather. Freeze masks before recoloring. Exclude transparency, outlines, cyan, hair and weapon pixels. Existing armor/skin/boot proxy limitations remain.', '',
      'Additional attack frames in the current manifest break the old all-action scan in tone.reference_boxes. Supply only the original idle head box (106,11,132,36), checking current idle pixels and reclassified labels against saved fix15 references pixel by pixel. The color target is unchanged.', '',
      '## Individual new frames','',
      'Brightness uses all alpha>0 pixels including the weapon, Y=0.299R+0.587G+0.114B. Target is the mean of the two specified neighbor frame means, tolerance ±4. Compare head scale to each neighbor individually, tolerance ±3%.', '',
      '| Frame | Brightness | Neighbor mean target | Difference | Head error before/after | Weapon position | lift px | Foot/reference |',
      '|---|---:|---:|---:|---|---|---:|---|']
    for fid,v in a['frames'].items():
        errors='/'.join(f'{x:+.3f}%' for x in v['head_neighbor_errors_pct'])
        pos=', '.join(f'{x:.2f}' for x in v['weapon_position'])
        lines.append(f"| {fid} | {v['mean_luma']:.4f} | {v['target_luma']:.4f} | {v['luma_error']:+.4f} | {errors} | ({pos}) | {v['lift_px']:.6f} | {v['foot']} / {v['foot_reference'] or 'airborne'} |")
    lines += ['', 'Back weapon positions are top-left coordinates. dm1b/dm2b give grip points with angles −90°/−14°, front layer and original 46 px weapon length. Start at rounded hair centroid +(−21,−8). Adjustments and checks for each frame follow.', '',
              '| Frame | Anchor adjustment | Overlap/lower overlap | Exposed cut pixels | Result |','|---|---|---|---:|---|']
    for fid,row in timing['mids'].items():
        r=row['record']
        if 'visibility' in r:
            v=r['visibility'];lines.append(f"| {fid} | {r['anchor_adjustment_px']} | {v['overlap_pixels']}/{v['lower_half_overlap_pixels']} | {v['exposed_cut_end_pixels']} | {', '.join(v['failures']) or 'Pass'} |")
    lines += ['', '## Adjacent hip x changes','',
      'Compare hip_x−pivot_x to remove the 200/228 canvas difference. The table gives previous→new and new→next, excluding root motion from local pose differences. d2/d4/idle hips were marked on current pixel art, x uncertainty about ±1 px. Others reuse saved source annotations and transforms.', '',
      '| New frame | Local hip x before/new/after | Both changes in px |','|---|---|---|']
    for fid,v in a['frames'].items():
        xs=[v['hip_neighbor_x_relative_pivot'][0],v['hip_x_relative_pivot'],v['hip_neighbor_x_relative_pivot'][1]]
        lines.append(f"| {fid} | {' / '.join(f'{x:+.3f}' for x in xs)} | {' / '.join(f'{x:+.3f}' for x in v['hip_x_steps'])} |")
    lines += ['', '## Timing and physics','',
      'NOW reads (clip, frame_index) from current game/manifest and strips, keeping six F1 cells with different baked lifts and adding only physical height. For NEW, look up existing art by drawing name, insert requested poses and timing, and apply pose_origin lift to unbaked airborne sources.', '',
      '| Clip | NEW sequence | Ticks |','|---|---|---:|']
    for name,clip in timing['new_clips'].items():
        seq=', '.join(f"{f['drawing'].removeprefix('move_').removeprefix('deflect_')}×{f['ticks']}" for f in clip['frames'])
        lines.append(f"| {name} | {seq} | {clip['ticks']} |")
    lines += ['', 'jump_rise is non-looping with hold_last. jr2 takes the minimum 1 tick to enter the held frame and stays until velocity switches clips. jump_apex keeps current L3. jump_fall starts with ja1×2, plays six one-tick F1 cells, then holds F2. Normal takeoff5/rise12/apex10/fall17; landing begins at air tick45 and the new landing lasts 6 ticks.', '',
      f"Current parameters: g={timing['physics']['gravity']:.6f} art px/s², jump speed {timing['physics']['jump_speed']:.9f}. Half-gravity window 230, multiplier 0.5, compensation 0.78, visual phase threshold ±100. Skip gravity on tick 1, then choose gravity from pre-integration vy, 60 Hz semi-implicit Euler. Peak 113.756252127 px. Run acceleration 1900, speed 368.18, braking 4500. Start/stop follow fixed animation beats; loop follows speed.",
      '', 'Regroup fix15 dodge displacements [-1]×8 + [-0.6]×5 + [0]×13. Use mean vx per new frame and retain original dx_per_tick for audit.', '',
      '| Frame | Tick | dx | vx (manifest units) |','|---|---:|---:|---:|']
    for f in timing['new_clips']['deflect']['frames']:
        lines.append(f"| {f['drawing']} | {f['ticks']} | {f['dx']:.4f} | {f['vx'][0]:.4f} |")
    lines += ['', '26 ticks in total, 11 art px backward; vx=dx/ticks×120. NOW moves at the current manifest mean velocities. Local root curves differ slightly but total displacement matches.', '',
      '## Hip check at ja1 to F1','',
      f"Continuous offset relative to physics=hip_art_y−lift−90.40323237942081. Maximum per-tick change {a['pelvis']['max_per_tick_px']:.9f} px, meeting ≤1.5. Rounded raster maximum {a['pelvis']['max_raster_per_tick_px']:.9f} px is reported separately and cannot replace the continuous check.", '',
      '| Tick | Frame | Lift | Relative offset | Change per tick |','|---|---|---:|---:|---:|']
    for r in a['pelvis']['rows']:
        lines.append(f"| {r['tick']} | {r['id']} | {r['lift_px']:.9f} | {r['offset_px']:.9f} | {r['delta_px']:.9f} |")
    lines += ['', '## Outputs and recheck','',
      'Three paired NOW/NEW GIFs: jump_compare, run_compare, deflect_compare, each with _slow4. Normal takes exactly one frame per 2 ticks, alternating 30/40 ms and adding 500 ms to the last frame. slow4 uses identical images with all durations ×4 (final pause 2 seconds). The specified 30/40 cadence averages 35 ms per two ticks, slightly slower than the precise 60 Hz 33.33 ms.', '',
      'new-frames.png has 10 rows of previous/new/next at nearest-neighbor 3×. review/ has offline sheets for all ticks including those omitted in GIFs. Every decoded GIF frame was checked for RGB SHA256 and duration.', '',
      f"Full SHA256 comparison: {integrity['game_files']} game/ files and {integrity['protected_files']} total protected files including existing final_move files had unchanged contents and inventories. Branch and HEAD stayed fixed. The actual starting files, including uncommitted edits, formed the baseline; none of those edits were reverted.", '',
      'Recheck from the root:', '',
      '```powershell', '& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix16/build_fix16.py --check', '```', '',
      'Expected exit 1: structure, timing, GIF and source integrity checks passed, but the brightness/attachment criteria above failed. verification.json records structural results and failures without marking the pass successful.', '',
      '## Frame inspection and remaining issues','',
      'Inspected original art, new frames and all preview pages. No disappearing characters or canvas clipping. All 8 weapons passing connection checks touch the body/hand. stA/stB did not pass attachment. Sole lines match adjacent frames, and rear foot x comes from a similar stance. The raised rear foot in rsB kept its height; only rear-foot x and the overall ground-contact sole line were aligned.', '',
      'Outstanding: jr1/jr2/ja1/rsA/rsB/stA are darker than neighbors. stA/stB expose weapon ends. rsA leans forward and rsB pulls the hips back before rs3, leaving some start-up sway. jl2→idle on ticks 62→63 has a clear step up; stB→idle changes scarf silhouette and straightens the torso. Original poses were preserved. Static alignment and offline path checks do not establish zero foot sliding or improved in-game feel.', '']
    (OUT/'report.md').write_text('\n'.join(lines),encoding='utf-8')


def main():
    old.protected_check();prepare_tone()
    if '--check' in sys.argv:
        result=check_outputs();report(read(OUT/'timing.json'),result);return result['accepted']
    mids=read(OUT/'build-state.json')['mids'] if '--preview' in sys.argv else build_frames(references())
    manifest=read(preview.GAME/'manifest.json');clips=new_clips(manifest,mids)
    timing=previews(manifest,clips,mids);timing['acceptance']=acceptance(timing);write('timing.json',timing)
    result=check_outputs();report(timing,result)
    print('Previews saved; acceptance='+str(result['accepted']),flush=True)
    return result['accepted']


if __name__ == '__main__':
    sys.exit(0 if main() else 1)
