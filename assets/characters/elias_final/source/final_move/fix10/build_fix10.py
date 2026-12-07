"""Preview-only fix10; run with sprite-gen Python -B. All writes stay here."""
import hashlib
import json
import math
import shutil
import sys
from copy import deepcopy
from pathlib import Path

sys.dont_write_bytecode = True
OUT = Path(__file__).resolve().parent
HERE = OUT.parent
sys.path.insert(0, str(HERE / 'fix9'))
import build_fix9 as old
from build_fix9 import np, Image, ImageDraw, cm, cc, tone, preview, vfx

SOURCE, ROOT, DENSITY, BG = old.SOURCE, old.ROOT, old.DENSITY, old.BG
old.OUT = OUT
read, write, image = old.read, old.write, old.image

SEQUENCES = {
    'attack_1': [('a1',2),('a2',2),('m1',2),('m2',1),('a3',2),('a4',2),('m3',2),('a5',3),('a6',4),('h1a',14),('r1',3),('c6',8)],
    'attack_2': [('b2',2),('bm1',1),('b3',2),('b4',2),('b5',2),('bm2',2),('b6',3),('h2a',13),('r1',3),('c6',8)],
    'attack_3': [('t2',3),('t3',3),('t4',6),('c2',4),('c3',1),('cm1',1),('c4',6),('c5',8),('c6',9)],
    'deflect': [('d1',2),('dm1',2),('d2',4),('d3',4),('dm2',3),('d4',4),('d5',7)],
    'jump_takeoff': [('j1',2),('jt',1),('L1',2)],
    'jump_land': [('j6',3),('jl',2)],
}


def make_clips(manifest):
    clips = deepcopy(manifest['clips'])
    for name, sequence in SEQUENCES.items():
        prior, frames, age = manifest['clips'][name], [], 0
        prefix = 'combo_' if name.startswith('attack') else 'deflect_' if name == 'deflect' else 'move_'
        for fid, count in sequence:
            dx, vx = 0., 0.
            phase = 'recovery'
            if name.startswith('attack'):
                event = prior['events'][0]
                phase = 'startup' if age < event['tick'] else 'active' if age < event['tick'] + event['ticks'] else 'hold' if fid.startswith('h') else 'recovery'
                if name == 'attack_1' and fid in ('m1','m2','a3'):
                    dx, vx = count * 2.4, 288.
                elif name == 'attack_2' and fid in ('b3','b4'):
                    dx, vx = 5., 300.
                elif name == 'attack_3' and fid in ('c2','c3','cm1'):
                    dx, vx = (9.33 if fid == 'c2' else 4.67/2), 280.
            elif name == 'deflect':
                # Preserve the original per-tick root curve despite new pose boundaries.
                prior_steps = [f['dx']/f['ticks'] for f in prior['frames'] for _ in range(f['ticks'])]
                prior_vx = [f['vx'][0] for f in prior['frames'] for _ in range(f['ticks'])]
                dx = sum(prior_steps[age:age+count])
                vx = prior_vx[age]
            frames.append(dict(drawing=prefix+fid,ticks=count,phase=phase,dx=dx,vx=[vx,vx],y_ref=0,
                               **({'dx_per_tick':prior_steps[age:age+count],
                                   'vx_per_tick':prior_vx[age:age+count]} if name=='deflect' else {})))
            age += count
        clips[name].update(frames=frames,ticks=age)
        clips[name]['source_sheet'] = clips[name].pop('sheet')
        clips[name]['preview_only'] = True
        clips[name].pop('retime', None)
        clips[name]['frame_files'] = [('frames/'+f['drawing']+'.png') for f in frames]
    clips['attack_1']['chain_from'] = 34
    clips['attack_2']['chain_from'] = 27
    clips['double_jump'] = dict(ticks=18,frame_size=[200,175],pivot=[100,158],preview_only=True,
        frames=[dict(drawing='move_'+fid,ticks=n,dx=0,vx=[0,0],phase='hold',y_ref=0) for fid,n in old.DJ_B],
        frame_files=['frames/'+fid+'.png' for fid,n in old.DJ_B],
        hold_after=dict(drawing='move_D5',until='vy >= 100'),fall=[['L4',6],['L5','until landing']],
        physics_source='fix8/timing.json double_jump ticks; frame dx/vx do not replace trajectory')
    for name in vfx.ATTACKS:
        assert clips[name]['events'] == manifest['clips'][name]['events']
        assert math.isclose(sum(f['dx'] for f in clips[name]['frames']),sum(f['dx'] for f in manifest['clips'][name]['frames']))
    return clips


def ticks_for(clip):
    ticks, root = [], 0.
    for index, f in enumerate(clip['frames']):
        for j in range(f['ticks']):
            root += f.get('dx_per_tick',[f['dx']/f['ticks']]*f['ticks'])[j]
            ticks.append(dict(id=f['drawing'],root_x=root,frame_index=index,phase=f['phase']))
    return ticks


def generate_vfx(clips, track, alignment):
    rows, master = vfx.tool_points(track, alignment)
    heads = vfx.head_boxes(track, alignment, master)
    vfx.OUT = OUT / 'vfx'
    vfx.OUT.mkdir(exist_ok=True)
    vfx.SWINGS = dict(attack_1={'m1','m2','a3','a4','m3','a5'},
                     attack_2={'bm1','b3','b4','b5'},attack_3={'c3','cm1','c4'})
    layers, metas = {}, {}
    for name in vfx.ATTACKS:
        clip = clips[name]
        layers[name] = {'front': [], **({'back': []} if name == 'attack_3' else {})}
        for i, f in enumerate(clip['frames']):
            for j in range(f['ticks']):
                partial = deepcopy(clip)
                partial['frames'][i]['dx'] *= (j+1)/f['ticks']
                current = vfx.attack_frames(name, partial, rows, master, heads)
                for side in layers[name]:
                    layers[name][side].append(current[side][i])
        metas[name] = vfx.save_clip(name, layers[name],dict(frame_ticks=[1]*clip['ticks'],ticks=clip['ticks'],tail_frames=0))
        clips[name]['vfx'] = metas[name]
    write('vfx/manifest.json',dict(clips=metas,swings={k:sorted(v) for k,v in vfx.SWINGS.items()},
          algorithm='Unchanged vfx_combo; fix9 per-tick current-root evaluation.'))
    return layers, rows


def stored_vfx(clips):
    layers = {}
    for name in vfx.ATTACKS:
        meta = clips[name]['vfx']; w,h = meta['frame_size']
        layers[name] = {}
        for side in ('back','front'):
            if side not in meta:
                continue
            strip = image(ROOT / 'game/assets/characters/elias' / meta[side])
            layers[name][side] = [strip.crop((i*w,0,(i+1)*w,h))
                for i,count in enumerate(meta['frame_ticks']) for _ in range(count)]
    return layers


def combo_ticks(clips):
    ticks, hits, root = [], [], 0.
    for name in vfx.ATTACKS:
        clip = clips[name]
        hits.append(len(ticks)+clip['events'][0]['tick'])
        part = ticks_for(clip)[:clip.get('chain_from',clip['ticks'])]
        for i,t in enumerate(part):
            t.update(clip=name,clip_tick=i,root_x=t['root_x']+root)
        ticks.extend(part)
        root = part[-1]['root_x']
    return dict(ticks=ticks,hit_ticks=hits,hit_intervals=np.diff(hits).tolist())


def save_pair(name, frames):
    return [preview.save_gif(name+suffix,frames,factor=factor,output_dir=OUT)
            for factor,suffix in ((1,''),(4,'_slow4'))]


def review_pages(name, frames):
    """Lossless, numbered snapshots of every rendered tick for offline review."""
    folder = OUT/'review';folder.mkdir(exist_ok=True)
    for start in range(0,len(frames),12):
        small = [f.resize((f.width//2,360),Image.Resampling.NEAREST) for f in frames[start:start+12]]
        width = small[0].width
        sheet = Image.new('RGB',(width*3,360*4),BG)
        for i,f in enumerate(small): sheet.paste(f,((i%3)*width,(i//3)*360))
        sheet.save(folder/f'{name}-{start+1:03}-{min(start+12,len(frames)):03}.png')


def ground_previews(manifest, clips, drawings, effects):
    combos = {label:combo_ticks(c) for label,c in (('NOW',manifest['clips']),('NEW',clips))}
    files = []
    for name in ('combo_compare','deflect_compare'):
        tracks = {label:(combos[label]['ticks'] if name.startswith('combo') else ticks_for(c['deflect']))
                  for label,c in (('NOW',manifest['clips']),('NEW',clips))}
        frames = []
        for i in range(max(map(len,tracks.values()))+18):
            pair = Image.new('RGB',(768,360),BG)
            for col,label in enumerate(('NOW','NEW')):
                ticks = tracks[label]; t = ticks[min(i,len(ticks)-1)]
                done = i >= len(ticks)
                fid = 'idle_armed' if done else t['id']
                im = drawings[fid]
                pivot = manifest['clips']['idle_armed']['pivot'] if done else [152,149] if name.startswith('combo') else [114,137]
                panel = Image.new('RGBA',(384,360),(*BG,255))
                d=ImageDraw.Draw(panel);d.fontmode='1'
                d.text((10,10),f'{label} | {fid} | tick {i+1}',fill=preview.TEXT)
                d.line((20,281,364,281),fill=preview.GROUND)
                # Deflect poses already encode recoil (see final_combo/deflect/tool_track).
                anchor = np.array([160+round(t['root_x']) if name.startswith('combo') else 180,280])
                fx = effects[label].get(t.get('clip')) if not done and name.startswith('combo') else None
                fx_pivot = (vfx.ORIGIN.astype(int) if label=='NEW' else manifest['clips'][t['clip']]['vfx']['pivot']) if fx else None
                if fx and 'back' in fx: panel.alpha_composite(fx['back'][t['clip_tick']],tuple(anchor-fx_pivot))
                panel.alpha_composite(im,tuple(anchor-pivot))
                if fx: panel.alpha_composite(fx['front'][t['clip_tick']],tuple(anchor-fx_pivot))
                pair.paste(panel.convert('RGB'),(col*384,0))
            frames.append(pair.resize((1536,720),Image.Resampling.NEAREST))
        files += save_pair(name,frames)
        review_pages(name,frames)
        print(name,'rendered and decoded',flush=True)
    return combos, files


def jump_previews(drawings):
    saved = read(HERE/'fix8/timing.json')
    now = deepcopy(saved['clips']['stand_jump']['ticks'])
    variants, start, physics = old.jump_timelines(drawings)
    dj = variants['B flip']
    new = deepcopy(now)
    for ticks in (new,dj):
        take = [i for i,t in enumerate(ticks) if t['segment']=='jump_takeoff']
        land = [i for i,t in enumerate(ticks) if t['segment']=='jump_land']
        assert len(take)==5 and len(land)==5,(take,land)
        for indices,seq in ((take,SEQUENCES['jump_takeoff']),(land,SEQUENCES['jump_land'])):
            for i,fid in zip(indices,[fid for fid,n in seq for _ in range(n)]):
                ticks[i]['id']=fid
                if fid in ('jt','jl'):
                    ticks[i]['render_height_px']=ticks[i]['height_px']
                    ticks[i]['pose_lift_px']=0.
    cloud = read(HERE/'fix8/vfx/manifest.json')
    strip=image(HERE/'fix8/vfx'/cloud['file']);w,h=cloud['frame_size']
    clouds=[strip.crop((i*w,0,(i+1)*w,h)) for i,n in enumerate(cloud['frame_ticks']) for _ in range(n)]
    source=variants['NOW'][start+1]; pose=drawings[source['id']]
    yy,xx=np.nonzero(np.asarray(pose)[...,3]>0);sole=int(yy.max()); xs=xx[yy==sole]
    spawn=[60+round(source['slide_x_px'])+float(xs.min()+xs.max())/2,
           172-round(source['render_height_px'])+sole+1]
    files=[]
    for name,panels in (('jump_compare',{'NOW':now,'NEW':new}),('dj_final',{'NEW':dj})):
        frames=[]; running=name=='dj_final';width=720 if running else 320
        for i in range(len(next(iter(panels.values())))):
            pair=Image.new('RGB',(width*2*len(panels),720),BG)
            for col,(label,ticks) in enumerate(panels.items()):
                t=ticks[i];effect=None
                age=i-start-1
                if running and 0<=age<len(clouds):
                    effect=(clouds[age],tuple(round(spawn[k]-cloud['pivot'][k]) for k in (0,1)))
                panel=preview.render_frame(drawings[t['id']],t['render_height_px'],
                    f'{label} | {t["id"]} | tick {i+1}',t['slide_x_px'] if running else 0,
                    pixel_text=True,canvas_width=width,vfx=effect)
                pair.paste(panel,(col*width*2,0))
            frames.append(pair)
        files+=save_pair(name,frames);review_pages(name,frames)
        print(name,'rendered and decoded',flush=True)
    for ticks,base in ((new,now),(dj,saved['clips']['double_jump']['ticks'])):
        assert all(all(t[k]==b[k] for k in ('height_px','vy_px_s','slide_x_px')) for t,b in zip(ticks,base))
    return dict(NOW=now,NEW=new,double_jump=dj,physics=physics,
                cloud=dict(spawn_tick=start+2,world_position_px=spawn,world_locked=True,duration_ticks=15)),files


# Hand-reviewed coordinates in the native 1983x793 selected source rows.
MARKS = {
    'bm1': dict(row='b',head=[566,64,695,195],grip=[546,132],hip=[550,375],toe=[415,729],angle=-95,ref='b3',foot=[136,148],adj=['b2','b3'],hand=[[514,126],[532,108],[551,110],[564,124],[565,148],[551,166],[530,175],[513,160]]),
    'bm2': dict(row='b',head=[1347,66,1479,194],grip=[1498,397],hip=[1388,377],toe=[1234,729],angle=90,ref='b5',foot=[143,148],adj=['b5','b6'],hand=[[1468,377],[1487,367],[1515,370],[1528,387],[1528,412],[1508,427],[1485,420],[1467,404]]),
    'cm1': dict(row='c',head=[532,156,667,282],grip=[731,381],hip=[481,434],toe=[375,724],angle=-28,ref='c3',foot=[144,148],adj=['c3','c4'],hand=[[688,365],[709,351],[739,350],[757,366],[759,388],[746,404],[716,411],[691,397]]),
    'r1': dict(row='c',head=[1475,122,1606,245],grip=[1538,492],hip=[1416,424],toe=[1327,724],angle=100,ref='c6',foot=[155,148],adj=['h1a','c6'],hand=[[1496,469],[1520,448],[1548,452],[1570,477],[1572,504],[1558,526],[1530,535],[1508,516]]),
    'dm1': dict(row='d',head=[443,127,563,233],grip=[626,164],hip=[533,428],toe=[404,711],angle=-60,ref='d1',foot=[115,136],adj=['d1','d2'],hand=[[595,148],[614,136],[637,138],[656,155],[653,178],[636,197],[622,212],[594,203],[590,180]]),
    'dm2': dict(row='d',head=[1391,127,1517,242],grip=[1543,289],hip=[1418,436],toe=[1372,713],angle=-60,ref='d4',foot=[120,136],adj=['d3','d4'],hand=[[1507,277],[1527,260],[1549,263],[1569,281],[1574,301],[1557,321],[1536,332],[1516,320],[1499,302]]),
    'jt': dict(row='j',head=[554,66,687,195],grip=[539,221],hip=[505,358],toe=[500,731],ref='j1',foot=[105,157],adj=['j1','L1']),
    'jl': dict(row='j',head=[1473,141,1607,271],grip=[1460,295],hip=[1404,433],toe=[1478,734],ref='j6',foot=[111,157],adj=['j6','idle']),
}


def build_mids():
    import detail_compare
    state = read(HERE/'fix9/build-state.json')
    track, alignment = deepcopy(state['track']), deepcopy(state['alignment'])
    records = {r['id']:r for r in track['frames']}
    refcal = records['a3']['body_calibration']
    target_attack = refcal['head_after']['scale']/(1+refcal['head_error_pct']/100)
    target_jump = read(HERE/'fix6/move_scale.json')['frames']['L3']['head_after']['scale']
    source = OUT/'source';source.mkdir(exist_ok=True)
    templates=cm.hp.templates(cm.norm);master=image(SOURCE/'final_combo/tool_master.png')
    marks = {fid:[np.array(m['head'])*2048/1983,np.array(m['grip'])*2048/1983,
                 np.array(m['hip'])*2048/1983,np.array(m['toe'])*2048/1983,635*2048/1983] for fid,m in MARKS.items()}
    groups=[('v12/raw/'+r+'mid_body_c1.png',[k for k,m in MARKS.items() if m['row']==r]) for r in 'bcdj']
    bodies, split_records, split = cm.split_rows(groups,marks,source)
    pad=math.ceil(2*DENSITY);top=cm.SIZE[1]+pad-int((cm.SIZE[1]+pad)/DENSITY)*DENSITY
    sampler_shift=np.array([1.,(pad-top)/DENSITY+1])
    drawings,audit={},{}
    for r in split_records:
        fid=r['id'];m=MARKS[fid];jump=m['row']=='j';deflect=m['row']=='d'
        body=bodies[fid];origin=np.array(r['body_crop_origin'])
        local=lambda p: np.array(p)-origin
        roi=np.array(m['head'])-np.tile(origin,2)
        target=target_jump if jump else target_attack
        before=cm.norm.head_match(body,roi,templates,(roi[3]-roi[1])/190)
        factor=target/before['scale']
        for _ in range(5):
            scaled=cm.norm.resize_uniform(body,factor)
            after=cm.norm.head_match(scaled,roi*factor,templates,target)
            error=100*(after['scale']/target-1)
            if abs(error)<=2: break
            factor*=target/after['scale']
        assert abs(error)<=2,(fid,error)
        calibration=dict(factor=factor,head_before=before,head_after=after,head_error_pct=error)
        size=(200,175) if jump else (228,139) if deflect else (304,151)
        shift=np.array([0,0] if jump else [48 if fid=='dm1' else 53,-25] if deflect else [22+alignment['pad_x'],-13])
        final_shift=sampler_shift+shift
        sampler=detail_compare.sampler('area_sharp') if jump else old.SAMPLER
        def sample(layer,tool=None):
            p,crop=sampler['combo_pixel'](layer,old.PALETTE,tool)
            canvas=Image.new('RGBA',size);canvas.alpha_composite(p,tuple(np.array(crop[:2])+shift))
            assert np.count_nonzero(np.asarray(canvas)[...,3])==np.count_nonzero(np.asarray(p)[...,3]),(fid,'clipping')
            return canvas
        sole=int(np.nonzero(np.asarray(scaled)[...,3]>127)[0].max())
        offset=np.rint([(m['foot'][0]-final_shift[0])*DENSITY-local(m['toe'])[0]*factor,
                        (m['foot'][1]-1-final_shift[1])*DENSITY-sole]).astype(int)
        empty=Image.new('RGBA',cm.SIZE)
        def body_layer():
            result=Image.new('RGBA',cm.SIZE);result.alpha_composite(scaled,tuple(offset));return result
        layer=body_layer();base=sample(layer,empty)
        # Inspect a small region around the annotated rear toe; excludes the front boot.
        def foot(im):
            alpha=np.asarray(im)[...,3]>0;yy,xx=np.nonzero(alpha)
            if jump:
                # Touching boots cannot be split by an arbitrary x cutoff. Use
                # the reviewed source rear-toe marker, registered like the hip.
                return np.array([round(local(m['toe'])[0]*factor/DENSITY+offset[0]/DENSITY+final_shift[0]),yy.max()])
            rear=alpha.copy();rear[:m['foot'][1]-8]=False;rear[:,m['foot'][0]+7:]=False
            return np.array([np.nonzero(rear)[1].max(),yy.max()])
        offset+=np.rint((np.array(m['foot'])-foot(base))*DENSITY).astype(int)
        layer=body_layer();base=sample(layer,empty)
        x,y,w,h=after['box']
        head=(np.array([x,y,x+w,y+h])+np.tile(offset,2))/DENSITY+np.tile(final_shift,2)
        head=tuple(int(v)+(-2 if i<2 else 3) for i,v in enumerate(head))
        r.update(body_calibration=calibration,body_offset_px=offset.tolist(),head_adjustment=None,
                 angle=m.get('angle',0),layer='front' if not jump else 'behind',length_scale=1.,width_scale=1.,
                 annotations_native=m,body_hip=local(m['hip']).tolist())
        hand_final=np.zeros(size[::-1],dtype=bool);tool_pixel=Image.new('RGBA',size)
        if not jump:
            grip=local(m['grip'])*factor+offset
            tool,matrix=cc.render_tool(master,track['master']['grip'],r,track['master']['shared_scale'],grip,cm.SIZE,DENSITY)
            composed=Image.alpha_composite(layer,tool)
            polygon=[local(p) for p in m['hand']]
            hm=Image.new('L',body.size);ImageDraw.Draw(hm).polygon([tuple(p) for p in polygon],fill=255)
            data=np.array(body);data[...,3]=np.minimum(data[...,3],np.asarray(hm))
            hand=Image.new('RGBA',cm.SIZE);hand.alpha_composite(cm.norm.resize_uniform(Image.fromarray(data),factor),tuple(offset))
            composed.alpha_composite(hand)
            pixel=sample(composed,tool);tool_pixel=sample(tool,tool)
            mask=Image.new('L',size)
            ImageDraw.Draw(mask).polygon([tuple(p*factor/DENSITY+offset/DENSITY+final_shift) for p in polygon],fill=255)
            hand_final=np.asarray(mask)>0
            r.update(grip=local(m['grip']).tolist(),output_grip_px=grip.tolist(),tool_matrix=matrix.tolist(),hand_polygons=[np.array(polygon).tolist()])
        else:
            pixel=base
        excluded=(np.asarray(tool_pixel)[...,3]>0)&~hand_final
        original=tone.head_box
        tone.head_box=lambda im,fid=None,exclude=None:head if fid in MARKS else original(im,fid,exclude)
        try: corrected,labels,toned=tone.correct(pixel,fid,exclude=excluded,hand_mask=hand_final if not jump else None)
        finally: tone.head_box=original
        if jump:
            yy,xx=np.nonzero(labels>=6);centroid=np.array([xx.mean(),yy.mean()])
            at=np.rint(centroid+[-21,-8]).astype(int)
            back=image(HERE/'back_tool_pixel.png')
            try:
                corrected=cm.place_back_tool(back,corrected,r,at.tolist())
            except AssertionError:
                # The task fixes this anchor exactly. Preserve the supplied
                # pose and report an exposed cut instead of silently moving it.
                assert r.get('visibility',{}).get('failures')==['cut_end_hidden'],r
                weapon=Image.new('RGBA',size);weapon.alpha_composite(back,tuple(at))
                corrected=Image.alpha_composite(weapon,corrected)
                r['reported_limitation']='Fixed requested anchor exposes cut end; not repaired outside scope.'
            r.update(hair_centroid_px=centroid.tolist(),back_tool_top_left=at.tolist(),lift_px=0)
        outid=fid if jump else ('deflect_' if deflect else 'combo_')+fid
        corrected.save(OUT/'frames'/(outid+'.png'));drawings[outid]=corrected
        base.save(source/(fid+'-body-pixel.png'))
        hip=local(m['hip'])*factor/DENSITY+offset/DENSITY+final_shift
        audit[fid]=dict(reference=m['ref'],foot=foot(base).tolist(),target_foot=m['foot'],hip=hip.tolist(),
                        head_error_pct=error,tone=toned,record=r,head_box=head)
        assert audit[fid]['foot']==m['foot'],(fid,audit[fid]['foot'],m['foot'])
        if not jump and not deflect:
            track['frames'].append(r)
            alignment['frames'][outid]=dict(composed_offset=[22,-13],hip_after_relative=float(hip[0]-152))
        print(fid,'foot',audit[fid]['foot'],'hip',hip.tolist(),'head error',error,flush=True)
    for fid in ('m1','m2','m3'):
        filename='combo_'+fid+'.png'
        shutil.copyfile(HERE/'fix9/frames'/filename,OUT/'frames'/filename)
        drawings['combo_'+fid]=image(OUT/'frames'/filename)
    write('mid-audit.json',dict(frames=audit,split=split))
    return drawings,track,alignment,audit


def build_roll():
    import detail_compare
    bodies=[]
    original=tone.correct
    def capture(*args,**kwargs):
        result=original(*args,**kwargs)
        if kwargs.get('polish',True): bodies.append(result[0].copy())
        return result
    tone.correct=capture
    try: _,audit=old.build_flip()
    finally: tone.correct=original
    assert len(bodies)==8
    sampler=detail_compare.sampler('area_sharp')
    hd_master=image(SOURCE/'final_combo/tool_master.png')
    segment=hd_master.crop((125,0,hd_master.width,hd_master.height)).transpose(Image.Transpose.ROTATE_90)
    scale=18*DENSITY/segment.height
    cut_data=np.array(segment);cut_data[:max(0,segment.height-round(2*DENSITY/scale)),:,3]=0
    cut_source=Image.fromarray(cut_data)
    drawings={}
    for i,(body,theta) in enumerate(zip(bodies,[15,90,135,180,225,270,315,0]),1):
        fid=f'R{i}';row=audit['frames'][fid];bm=np.asarray(body)[...,3]>0
        assert np.array_equal(np.asarray(body)[bm],np.asarray(image(HERE/'fix9/frames'/(fid+'.png')))[bm]),fid
        body.save(OUT/'source'/(fid+'-body.png'))
        angle=math.radians(theta);rotation=np.array([[math.cos(angle),-math.sin(angle)],[math.sin(angle),math.cos(angle)]])
        base=np.array(row['hair_centroid_px'])+rotation@[-21.,-8.]
        hd_size=tuple(math.ceil(v*DENSITY) for v in body.size)
        placed=cc.affine(segment,rotation*scale,(0,0),base*DENSITY,hd_size)
        weapon,crop=sampler['combo_pixel'](placed,old.PALETTE)
        wp=np.array(sampler['combo_point']((0,0),placed.size,crop))
        layer=Image.new('RGBA',body.size);layer.alpha_composite(weapon,tuple(np.rint(-wp).astype(int)))
        cut_hd=cc.affine(cut_source,rotation*scale,(0,0),base*DENSITY,hd_size)
        cy,cx=np.indices(body.size[::-1]);a=np.asarray(cut_hd)
        cut=(a[np.clip(np.rint(cy*DENSITY).astype(int),0,hd_size[1]-1),np.clip(np.rint(cx*DENSITY).astype(int),0,hd_size[0]-1),3]>127)&(np.asarray(layer)[...,3]>0)
        choices=[]
        for dx in range(-6,7):
            for dy in range(-6,7):
                shifted=Image.new('RGBA',body.size);shifted.alpha_composite(layer,(dx,dy))
                wm=np.asarray(shifted)[...,3]>0
                moved=Image.new('L',body.size);moved.paste(Image.fromarray(cut.astype(np.uint8)*255),(dx,dy))
                exposed=(np.asarray(moved)>0)&~bm
                overlap=int((wm&bm).sum());components=cm.component_count(wm|bm)
                score=(int(exposed.sum()),components>1,overlap<6,dx*dx+dy*dy,abs(dx)+abs(dy),dx,dy)
                choices.append((score,shifted,exposed,overlap))
        score,layer,exposed,overlap=min(choices,key=lambda x:x[0])
        data=np.array(layer);data[exposed]=0;layer=Image.fromarray(data)
        wm=data[...,3]>0;connected=cm.component_count(wm|bm)==1 and overlap>=6
        output=Image.alpha_composite(layer,body)
        assert not np.any(wm&exposed) and connected
        assert np.array_equal(np.asarray(output)[bm],np.asarray(body)[bm])
        output.save(OUT/'frames'/(fid+'.png'));layer.save(OUT/'source'/(fid+'-weapon.png'))
        drawings[fid]=output
        row.update(clockwise_angle_degrees=theta,local_adjustment_px=list(score[-2:]),
                   weapon_cut_exposed_before_clip=score[0],cut_pixels_removed=score[0],weapon_cut_exposed_pixels=0,
                   weapon_overlap_pixels=overlap,output_components=cm.component_count(wm|bm),
                   weapon_connected=connected,attachment_problems=[],body_pixels_equal_fix9=True)
        print(fid,'repaired',list(score[-2:]),'cut pixels removed',score[0],flush=True)
    write('roll-audit.json',audit)
    write('flip-audit.json',audit)
    old.contact_sheet(drawings,list(drawings),'flip-sheet.png',2,4)
    return drawings,audit


def motion_audit(manifest,clips,rows,alignment,mids,drawings,jumps,roll):
    tracks={};transitions=[]
    sheet=Image.new('RGB',(1280,1320),BG)
    for col,(label,source) in enumerate((('NOW',manifest['clips']),('NEW',clips))):
        tracks[label]={}
        for j,name in enumerate(vfx.ATTACKS):
            panel=Image.new('RGB',(640,440),BG);d=ImageDraw.Draw(panel);d.fontmode='1'
            d.text((12,12),f'{label} | {name} | pose-end world tips',fill=preview.TEXT)
            points=[];root=0.;records=[]
            for i,f in enumerate(source[name]['frames']):
                root+=f['dx'];fid=f['drawing'].removeprefix('combo_');r=rows[fid]
                tip=r['tip']+[root,0];p=tuple(np.rint(tip+vfx.ORIGIN).astype(int));points.append(p)
                d.ellipse((p[0]-2,p[1]-2,p[0]+2,p[1]+2),fill=(120,236,255))
                y=45+i*26;x=20 if i%2==0 else 480
                d.line((p,(x+35,y+5)),fill=(70,95,106));d.text((x,y),fid,fill=preview.TEXT)
                records.append(dict(id=fid,angle=r['angle'],tip=tip.tolist(),root_x=root))
            d.line(points,fill=(120,236,255),width=1)
            for i,(a,b) in enumerate(zip(records,records[1:]),1):
                f=source[name]['frames'][i]
                first_tip=np.array(b['tip'])-[f['dx']*(1-1/f['ticks']),0]
                angle=abs((b['angle']-a['angle']+180)%360-180);distance=float(np.linalg.norm(first_tip-a['tip']))
                transitions.append(dict(version=label,clip=name,previous=a['id'],current=b['id'],
                                        angle_degrees=angle,tip_distance_px=distance,over=angle>90 or distance>75))
            tracks[label][name]=records;sheet.paste(panel,(col*640,j*440))
    sheet.resize((2560,2640),Image.Resampling.NEAREST).save(OUT/'motion-audit.png')
    # Deflect uses the same tool transform; its fixed sampler offsets differ.
    dt=read(SOURCE/'final_combo/deflect/compose-report.json')
    dr=deepcopy(dt['frames'])+[mids[k]['record'] for k in ('dm1','dm2')]
    offsets={r['id'].removeprefix('deflect_'):r['sampler_offset'] for r in alignment['deflect']['rows']}
    offsets.update(dm1=[48,-25],dm2=[53,-25])
    dalign=dict(pad_x=0,pivot=[114,137],frames={'combo_'+k:dict(composed_offset=v) for k,v in offsets.items()})
    drows,_=vfx.tool_points(dict(dt,frames=dr),dalign)
    for label,source in (('NOW',manifest['clips']),('NEW',clips)):
        ids=[f['drawing'].removeprefix('deflect_') for f in source['deflect']['frames']]
        for a,b in zip(ids,ids[1:]):
            angle=abs((drows[b]['angle']-drows[a]['angle']+180)%360-180)
            dist=float(np.linalg.norm(drows[b]['tip']-drows[a]['tip']))
            transitions.append(dict(version=label,clip='deflect',previous=a,current=b,angle_degrees=angle,tip_distance_px=dist,over=angle>90 or dist>75))
    hips={k.removeprefix('combo_'):v['hip_after_relative'] for k,v in alignment['frames'].items()}
    # Non-combo reference hips are reviewed pixel landmarks / existing body tracks.
    hips.update(d1=144.223282-114,d2=129.911607-114,d3=124.323181-114,d4=127.303852-114,
                j1=99.955864-100,L1=100.053969-100,j6=100.023606-100,idle=3.)
    hip_checks=[]
    for fid,m in MARKS.items():
        pivot=100 if m['row']=='j' else 114 if m['row']=='d' else 152
        mid=mids[fid]['hip'][0]-pivot
        pairs=[m['adj']]+([['h2a','c6']] if fid=='r1' else [])
        for a,b in pairs:
            original=abs(hips[b]-hips[a]);left=abs(mid-hips[a]);right=abs(hips[b]-mid)
            hip_checks.append(dict(id=fid,previous=a,next=b,old_delta=original,before_delta=left,after_delta=right,
                                   within_original=max(left,right)<=original+1e-8))
    # Every actual tick (including holds and cross-attack chain transitions).
    tick_rows=[]
    def audit_ticks(label,name,points):
        for a,b in zip(points,points[1:]):
            if a['tip'] is None or b['tip'] is None: continue
            angle=abs((b['angle']-a['angle']+180)%360-180)
            dist=float(np.linalg.norm(np.array(b['tip'])-a['tip']))
            record=dict(version=label,clip=name,previous=a['id'],current=b['id'],
                        from_tick=a['tick'],to_tick=b['tick'],angle_degrees=angle,tip_distance_px=dist,
                        over=angle>90 or dist>75)
            tick_rows.append(record)
            if a['id']!=b['id'] and (name in ('jump','double_jump') or a.get('attack')!=b.get('attack')):
                transitions.append(record)
    for label,source in (('NOW',manifest['clips']),('NEW',clips)):
        pts=[]
        for i,t in enumerate(combo_ticks(source)['ticks'],1):
            fid=t['id'].removeprefix('combo_');r=rows[fid]
            pts.append(dict(tick=i,id=fid,tip=(r['tip']+[t['root_x'],0]).tolist(),angle=r['angle'],attack=t['clip']))
        audit_ticks(label,'combo_chain',pts)
        pts=[]
        for i,t in enumerate(ticks_for(source['deflect']),1):
            fid=t['id'].removeprefix('deflect_');r=drows[fid]
            pts.append(dict(tick=i,id=fid,tip=r['tip'].tolist(),angle=r['angle']))
        audit_ticks(label,'deflect',pts)
    # Back tools have no straight blade endpoint: track their C-head top edge.
    back=np.asarray(image(HERE/'back_tool_pixel.png'));by,bx=np.nonzero(back[...,3]>0)
    backtip=np.array([float(bx[by==by.min()].mean()),float(by.min())])
    positions=read(HERE/'fix8/back_track.json')['back_tool_positions']
    positions.update({k:mids[k]['record']['back_tool_top_left'] for k in ('jt','jl')})
    tips={k:np.array(p)+backtip for k,p in positions.items()}
    angles={k:0 for k in tips}
    hd=image(SOURCE/'final_combo/tool_master.png')
    segment=hd.crop((125,0,hd.width,hd.height)).transpose(Image.Transpose.ROTATE_90)
    sy,sx=np.nonzero(np.asarray(segment)[...,3]>127)
    segment_tip=np.array([float(sx[sy==sy.min()].mean()),float(sy.min())])*18/segment.height
    for fid,r in roll['frames'].items():
        angle=math.radians(r['clockwise_angle_degrees']);rot=np.array([[math.cos(angle),-math.sin(angle)],[math.sin(angle),math.cos(angle)]])
        tips[fid]=np.array(r['hair_centroid_px'])+rot@(np.array([-21.,-8.])+segment_tip)+r['local_adjustment_px']
        angles[fid]=r['clockwise_angle_degrees']
    for label,name,ticks in (('NOW','jump',jumps['NOW']),('NEW','jump',jumps['NEW']),('NEW','double_jump',jumps['double_jump'])):
        pts=[]
        for i,t in enumerate(ticks,1):
            fid=t['id'];point=(tips[fid]+[t['slide_x_px'],-t['render_height_px']]).tolist() if fid in tips else None
            pts.append(dict(tick=i,id=fid,tip=point,angle=angles.get(fid,0)))
        audit_ticks(label,name,pts)
    result=dict(tracks=tracks,transitions=transitions,tick_transitions=tick_rows,hips=hip_checks,
                back_tip_definition='Top C-head edge, same master; geometric rotation before sampling; idle has no weapon and no comparable tip.')
    write('motion-audit.json',result)
    return result


def new_sheet(drawings):
    ids=['combo_m1','combo_m2','combo_m3','combo_bm1','combo_bm2','combo_cm1','combo_r1','deflect_dm1','deflect_dm2','jt','jl']+[f'R{i}' for i in range(1,9)]
    normalized={}
    for fid in ids:
        canvas=Image.new('RGBA',(304,190));im=drawings[fid]
        canvas.alpha_composite(im,((304-im.width)//2,190-im.height));normalized[fid]=canvas
    old.contact_sheet(normalized,ids,'new-frames.png',2,4)


def report(timing):
    integrity=timing['integrity'];audit=timing['motion']
    lines=['# Roll, in-betweens and slower combo preview — fix10','',
        'Offline previews only. No game integration or confirmation of actual feel. No network, image generation, browser, computer-use, commits, pushes or branch switches.',
        'The only new script is fix10/build_fix10.py. It reuses fix9, compose_move, tone_correct, vfx_combo and final_combo placement functions. All outputs are under fix10.','',
        '## Comparison method and timing','',
        'NOW uses the game/manifest actions and existing arcs at the start of this pass. NEW uses the requested frame order. m1/m2/m3 are byte-identical copies from fix9.',
        'The columns start together. The first two strikes chain at chain_from. The last strike plays fully, then enters idle_armed. The shorter NOW column is padded with idle_armed.','',
        '| Action | NOW ticks | NEW ticks | NEW chain_from | cancel_from |','|---|---:|---:|---:|---:|']
    for name in SEQUENCES:
        c=timing['new_clips'][name]
        lines.append(f"| {name} | {timing['old_clips'][name]['ticks']} | {c['ticks']} | {c.get('chain_from','—')} | {c.get('cancel_from','—')} |")
    lines+=['','- NOW hits on ticks 9, 31, 63 with gaps 22, 32. NEW hits on 9, 39, 79 with gaps 30, 40 (all zero-based).',
        '- New strikes one and two last 45 and 38 ticks. Input windows were extended as requested. These are preview settings; game input tests were not run.',
        '- First strike: a2 advances 0, m1/m2/a3 advance 4.8/2.4/4.8 at vx288, total 12. Second strike: b3/b4 advance 5 each. Third: c3/cm1 advance 2.335 each, total lunge 14.',
        '- Dodge retains 26 ticks and the original per-tick displacement. The older pose art already includes the backward step, so the preview applies no additional backward root displacement.',
        '- Takeoff j1×2, jt×1, L1×2; landing j6×3, jl×2. Single- and double-jump per-tick height, vy and horizontal positions come from fix8 with identical physics.',
        '- Double jump uses R1–R6 for 2 each, R7/R8 for 3 each, then holds D5 until vy≥100, then L4×6 and L5 until landing. Reuse the fix9 running jump path and its 15-tick cloud spawned on tick 2 at fixed world coordinates.',
        '- Only SWINGS changed for arcs. Seeds, shape, colors, width, branches, decay and head occlusion remain intact. Evaluate actual root motion per tick as in fix9.','',
        '## Foot points, head proportion and full color correction for new frames','',
        'mid-audit.json records source annotations, head match, grip, hand mask, weapon matrix and color statistics. For attack/dodge, the rear foot x is the rightmost rear toe and y the lowest sole on the body. Jump boots overlap, so use the source rear-foot landmark. In reference j1/j6 at y154 the left alpha segment ends at x105/111, with about ±1px uncertainty at the silhouette boundary.',
        '| Frame | Reference | Rear foot x / sole y | Head scale error |','|---|---|---|---:|']
    for fid,row in timing['mids'].items():
        lines.append(f"| {fid} | {row['reference']} | {row['foot']} | {row['head_error_pct']:+.3f}% |")
    lines+=['','Place the jt/jl back weapon at hair centroid +(-21,-8), rounded to the nearest integer, lift_px=0. At this fixed position jl still exposes 1 cut-end pixel but passes connectivity. Keep the specified position and report the exposure as unmet.','',
        '## Roll weapon checks','',
        '| Frame | Clockwise angle | Translation | Exposed cut pixels removed | Still exposed | Connected | Body pixels |','|---|---:|---|---:|---:|---|---|']
    for fid,row in timing['roll']['frames'].items():
        lines.append(f"| {fid} | {row['clockwise_angle_degrees']} | {row['local_adjustment_px']} | {row['cut_pixels_removed']} | {row['weapon_cut_exposed_pixels']} | {'Pass' if row['weapon_connected'] else 'Fail'} | Same as fix9 |")
    lines+=['','## Weapon rotation and tip movement between poses','',
        'All pose transitions and combo boundaries below measure from the previous final tick to the next first tick, including world-space forward motion. motion-audit.json also records all ticks including holds. Dodge uses the backward step already in the art. For the back weapon track the same upper edge of the C-shaped head; rolls use rotated master geometry. Idle has no weapon and tip metrics do not apply. motion-audit.png shows the three strike paths at pose endpoints. Values over 90° or 75px are flagged. Specified original frames remain as supplied.',
        '| Version | Action | Adjacent frames | Rotation ° | Tip distance px | Target |','|---|---|---|---:|---:|---|']
    for r in audit['transitions']:
        lines.append(f"| {r['version']} | {r['clip']} | {r['previous']}→{r['current']} | {r['angle_degrees']:.3f} | {r['tip_distance_px']:.3f} | {'Over limit' if r['over'] else 'Within limit'} |")
    lines+=['','## Hip x observations','',
        'Use local hip x with a common pivot. Compare each side of the new frame with the old direct jump as an observation only. Attack hip points come from existing alignment and d1 from the existing pelvis mark. d2/d3/d4 and unarmed idle hips were visually marked on source art (about ±2px). Existing jump transforms introduce at most 1px sampling error.',
        '| Insert | Original adjacent frames | Original jump | Previous→new | New→next | Within original |','|---|---|---:|---:|---:|---|']
    for r in audit['hips']:
        lines.append(f"| {r['id']} | {r['previous']}→{r['next']} | {r['old_delta']:.3f} | {r['before_delta']:.3f} | {r['after_delta']:.3f} | {'Yes' if r['within_original'] else 'No'} |")
    lines+=['','## Frame review and outstanding issues','',
        'Per-tick sheets are in review/. new-frames.png covers all new/reused in-betweens and R1–R8 with corrected weapons.',
        'The prescribed original and intermediate frames still exceed some transition limits, as listed above. Smoothness and game feel remain unconfirmed.','',
        '## File integrity and reproduction','',
        f"The set of {integrity['game_files']} game/ files and their SHA-256 match the start of the pass. All {integrity['protected_files']} protected inputs and previous fix9 outputs retain their hashes.",
        'GIFs use 2× nearest-neighbor, dark gray backgrounds and English top labels. Saving decodes all frames to compare RGB and cumulative duration. Normal playback rounds cumulative 60Hz timing to 10ms GIF units. slow4 lasts exactly four times as long.','',
        '| GIF | Logical ticks | Duration ms |','|---|---:|---:|']
    for f in timing['files']:lines.append(f"| {f['file']} | {f['tick_count']} | {f['duration_ms']} |")
    lines+=['','```powershell','& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix10/build_fix10.py','```',
            '`--previews` rebuilds previews from saved frames/measurements. `--check` validates existing outputs.','']
    index=lines.index('## Frame review and outstanding issues')+2
    lines[index:index]=[
        'Opened and reviewed all 120 combo_compare ticks (001–012 through 109–120, 10 pages), all 44 deflect_compare ticks (4 pages), all 69 jump_compare ticks (6 pages), all 91 dj_final ticks (8 pages), all new frames and R1–R8. The sheets match the per-tick render before GIF encoding; each GIF also passed decoded RGB checks.', '',
        '- New weapon grips remain connected, without canvas clipping or blank frames. Orientations follow the specified transition but the limits above still prevent a claim of full continuity.',
        '- Strike one still has a visible head/torso jump from m1→m2. m1/m2 retain their required bytes. In strike two, bm1→b3 opens the legs and bm2 briefly shifts the torso right. r1→c6 still straightens abruptly.',
        '- Hip shifts for bm1/bm2/r1/jt exceed the original direct jumps (see observations). They arise from the prescribed source stances and rear-foot lock, without substituting art or warping the body horizontally.',
        '- r1 is the recovery when no strike follows. In the GIF that chains immediately at chain_from it is canceled, but the individual sheet and full clip geometry audit cover it.',
        '- dm1 holds the head lower than d1/d2, dipping and rising on ticks 3–5. dm2 has a milder dip. Dodge showed no whole-body jump from duplicated backward displacement.',
        '- Single-jump jt moves the hip about 5.8px right on tick 15, returning at L1 on tick 16. Landing jl provides an intermediate rising pose on ticks 56–57, but idle still straightens abruptly on tick 58.',
        '- All eight roll frames keep the weapon connected and R1 no longer floats above the head. R3/R8 have considerable occlusion. In R4/R6 the body/scarf makes the weapon hard to read. No whole-body horizontal teleport was observed.',
        '- The double-jump silhouette still changes visibly at L3→R1 (33→34), R7→R8 (48→49) and R8→D5 (51→52). Landing 77→78→80 still rises in discrete poses.',
        '- The cloud spawns on tick 35 and stays fixed in world space as the character moves right, disappearing after tick 49.',
        '- Arcs retain pose-based aging. Longer holds keep residual arcs visible longer. Decay parameters were unchanged.',
        '- The fixed jl back weapon anchor still exposes 1 cut-end pixel. The mandatory zero-exposure check applied only to R1–R8 and passed for all eight.',
        '- Offline visual and numerical review only. The game was not run and input feel remains unconfirmed.', '']
    (OUT/'report.md').write_text('\n'.join(lines),encoding='utf-8')


def main():
    if '--check' in sys.argv:
        check_outputs();return
    old.protected_check()
    for folder in ('frames','source'): (OUT/folder).mkdir(exist_ok=True)
    manifest=read(ROOT/'game/assets/characters/elias/manifest.json')
    drawings=preview.load_drawings(manifest)
    drawings.update({p.stem:image(p) for p in (HERE/'fix8/frames').glob('*.png')})
    for name in (*vfx.ATTACKS,'deflect','idle_armed'):
        clip=manifest['clips'][name];strip=image(ROOT/'game/assets/characters/elias'/clip['sheet']);w,h=clip['frame_size']
        for i,f in enumerate(clip['frames']):
            drawings[f['drawing'] if name!='idle_armed' else name]=strip.crop((i*w,0,(i+1)*w,h))
            if name=='idle_armed':break
    if '--previews' in sys.argv:
        state=read(OUT/'build-state.json');track,alignment,mids,roll=(state[k] for k in ('track','alignment','mids','roll'))
        drawings.update({p.stem:image(p) for p in (OUT/'frames').glob('*.png')})
    else:
        new,track,alignment,mids=build_mids();drawings.update(new)
        flips,roll=build_roll();drawings.update(flips)
        write('build-state.json',dict(track=track,alignment=alignment,mids=mids,roll=roll))
    write('flip-audit.json',roll)
    old.contact_sheet(drawings,[f'R{i}' for i in range(1,9)],'flip-sheet.png',2,4)
    clips=make_clips(manifest)
    for name in SEQUENCES:
        for f in clips[name]['frames']:
            key=f['drawing'];drawkey=key.removeprefix('move_')
            path=OUT/'frames'/(key+'.png')
            if not path.exists(): drawings[drawkey].save(path)
    effects,rows=generate_vfx(clips,track,alignment)
    combos,files=ground_previews(manifest,clips,drawings,{'NOW':stored_vfx(manifest['clips']),'NEW':effects})
    jumps,jump_files=jump_previews(drawings);files+=jump_files
    new_sheet(drawings)
    motion=motion_audit(manifest,clips,rows,alignment,mids,drawings,jumps,roll)
    timing=dict(tick_rate=60,old_clips={k:manifest['clips'][k] for k in SEQUENCES},new_clips={k:clips[k] for k in (*SEQUENCES,'double_jump')},
                combo=combos,jump=jumps,mids=mids,roll=roll,motion=motion,files=files,integrity=old.protected_check())
    write('timing.json',timing);report(timing);check_outputs()


def check_outputs():
    required = ['combo_compare', 'deflect_compare', 'jump_compare', 'dj_final']
    missing = [n + s + '.gif' for n in required for s in ('', '_slow4')
               if not (OUT / (n + s + '.gif')).is_file()]
    missing += [n for n in ('timing.json', 'report.md', 'motion-audit.png', 'new-frames.png')
                if not (OUT / n).is_file()]
    assert not missing, ('Missing deliverables', missing)
    timing = read(OUT / 'timing.json')
    for name, total in [('attack_1', 45), ('attack_2', 38), ('attack_3', 41),
                        ('deflect', 26), ('jump_takeoff', 5), ('jump_land', 5)]:
        clip = timing['new_clips'][name]
        assert clip['ticks'] == total == sum(f['ticks'] for f in clip['frames'])
    assert timing['new_clips']['attack_1']['chain_from'] == 34
    assert timing['new_clips']['attack_2']['chain_from'] == 27
    assert timing['combo']['NEW']['hit_intervals'] == [30, 40]
    assert timing['combo']['NOW']['hit_intervals'] == [22, 32]
    deflect=timing['new_clips']['deflect']
    baseline=timing['old_clips']['deflect']
    assert all('vx_per_tick' in f for f in deflect['frames']), 'Missing original deflect velocity stream'
    assert [x for f in deflect['frames'] for x in f['vx_per_tick']] == [f['vx'][0] for f in baseline['frames'] for _ in range(f['ticks'])]
    assert np.allclose([x for f in deflect['frames'] for x in f['dx_per_tick']], [f['dx']/f['ticks'] for f in baseline['frames'] for _ in range(f['ticks'])])
    assert {'jump','double_jump','combo_chain','deflect'} <= {r['clip'] for r in timing['motion'].get('tick_transitions',[])}, 'Incomplete tick audit'
    for name in vfx.ATTACKS:
        new=timing['new_clips'][name];prior=timing['old_clips'][name]
        assert new['events']==prior['events'] and new['cancel_from']==prior['cancel_from']
        assert new['chain_input_from']==prior['chain_input_from']
        assert sum(f['ticks'] for f in new['frames'] if f['phase']=='startup') == new['events'][0]['tick']
        assert sum(f['ticks'] for f in new['frames'] if f['phase']=='active') == new['events'][0]['ticks']
    assert all((OUT/path).is_file() for c in timing['new_clips'].values() for path in c['frame_files'])
    for fid,row in timing['mids'].items():
        assert row['foot']==row['target_foot'] and abs(row['head_error_pct'])<=2
    for fid in ('m1', 'm2', 'm3'):
        assert (OUT / 'frames' / ('combo_' + fid + '.png')).read_bytes() == (
            HERE / 'fix9/frames' / ('combo_' + fid + '.png')).read_bytes()
    for fid, row in timing['roll']['frames'].items():
        assert row['weapon_cut_exposed_pixels'] == 0 and row['weapon_connected']
        body = np.asarray(image(OUT / 'source' / (fid + '-body.png')))
        mask = body[..., 3] > 0
        assert np.array_equal(body[mask], np.asarray(image(OUT / 'frames' / (fid + '.png')))[mask])
        assert np.array_equal(body[mask], np.asarray(image(HERE / 'fix9/frames' / (fid + '.png')))[mask])
    for f in timing['files']:
        with Image.open(OUT / f['file']) as gif:
            elapsed = 0
            for i in range(gif.n_frames):
                gif.seek(i)
                gif.load()
                elapsed += gif.info['duration']
            assert elapsed == f['duration_ms'] and gif.height == 720
    print(json.dumps(old.protected_check() | dict(gifs=8, checks='passed'), ensure_ascii=True))


if __name__ == '__main__':
    main()
