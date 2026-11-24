"""Offline run-v2 adapter of fix18; every write stays in fix20. Python -B."""
import contextlib
import hashlib
import io
import json
import math
import shutil
import subprocess
import sys
from copy import deepcopy
from pathlib import Path

sys.dont_write_bytecode = True
OUT = Path(__file__).resolve().parent
HERE, SOURCE = OUT.parent, OUT.parent.parent
sys.path.insert(0, str(HERE/'fix19'))
import build_fix19 as helpers

prior, base, cm, tone = helpers.prior, helpers.base, helpers.cm, helpers.tone
np, Image, ROOT, preview = prior.np, prior.Image, prior.ROOT, prior.preview
from PIL import ImageDraw
for module in (helpers, prior, prior.previous, base, base.base, base.base.prior,
               base.base.prior.prior, base.base.prior.prior.previous, base.old):
    module.OUT = OUT
read, write, image = prior.read, prior.write, prior.image
BASE, D = HERE/'fix18', prior.DENSITY
IDS = [f'R{i+1}' for i in range(16)]


def protected():
    baseline = read(OUT/'baseline.json')
    paths = {p.relative_to(ROOT).as_posix() for folder in (ROOT/'game', SOURCE)
             for p in folder.rglob('*') if p.is_file() and not p.is_relative_to(OUT)}
    assert paths == set(baseline), ('Protected inventory changed', paths ^ set(baseline))
    for name, digest in baseline.items():
        assert hashlib.sha256((ROOT/name).read_bytes()).hexdigest() == digest, name
    for name, args in [('branch',['branch','--show-current']), ('head',['rev-parse','HEAD'])]:
        assert subprocess.check_output(['git',*args],cwd=ROOT,encoding='utf-8').strip() == (OUT/f'initial-{name}.txt').read_text(encoding='utf-8').strip()
    before=(OUT/'initial-status.txt').read_text(encoding='utf-8').splitlines()
    after=subprocess.check_output(['git','status','--porcelain=v1','--untracked-files=all'],cwd=ROOT,encoding='utf-8').splitlines()
    prefix=OUT.relative_to(ROOT).as_posix()+'/'
    assert {r for r in before if prefix not in r}=={r for r in after if prefix not in r}, 'Git status changed outside fix20'
    return dict(game_files=sum(p.startswith('game/') for p in paths), protected_files=len(paths),
                game_sha256_unchanged=True, source_outside_fix20_unchanged=True,
                git_status_outside_fix20_unchanged=True,branch_and_head_unchanged=True)


def build_frames():
    for folder in ('frames','source'):
        (OUT/folder).mkdir(exist_ok=True)
    # Inherited PNG bytes are preserved, including all non-run drawings.
    shutil.copytree(BASE/'frames', OUT/'frames', dirs_exist_ok=True)
    shutil.copyfile(BASE/'jump_fall.png', OUT/'jump_fall.png')
    manifest = read(preview.GAME/'manifest.json')
    landmark_data = read(OUT/'landmarks.json')
    marks = {row['id']:row for row in landmark_data['frames']}
    groups = [('v32/raw/runK1_body_c1.png',IDS[:8]),('v32/raw/runK2_body_c1.png',IDS[8:])]
    split_marks = {fid: [(np.array(m[k])*2048/2172).tolist() for k in ('head','hip','hip','hip')]+[600*2048/2172]
                   for fid,m in marks.items()}
    bodies, records, split = cm.split_rows(groups,split_marks,OUT/'source')
    templates = cm.hp.templates(cm.norm)
    run = read(BASE/'run-head.json')
    refs = []
    for n in (0,6,12,18,24,30,36,42):
        row=run['frames'][n]; off=row['sample_offset']; top=row['after']['y']
        roi=[(105-off[0])*D,(top-off[1])*D,(136-off[0])*D,(top+23-off[1])*D]
        match=cm.norm.head_match(image(BASE/f'source/run48_{n}.png'),roi,templates,.36)
        refs.append(dict(frame=n,match=match))
    target_scale=float(np.median([r['match']['scale'] for r in refs]))
    # A phase centred in R4's support interval accommodates three-tick holds.
    target=dict(mean_y=27.,mean_x=run['target']['mean_x'],amplitude=1.,phase_tick=10.,
                y=[27+math.cos(4*math.pi*(t-10)/48) for t in range(48)],hip_x=114.,ground_y=132)
    state=dict(frames={},split=split,head_references=refs,target_head_scale=target_scale,
               source_px_per_art_px=D,target=target,identity_caveat=landmark_data['identity_caveat'])
    only=sys.argv[sys.argv.index('--only')+1] if '--only' in sys.argv else None
    if only:state=read(OUT/'build-state.json')
    reference_image,reference_labels,ref_audit=helpers.reference([0,6,12,18,24,30,36,42])
    reference_image.save(OUT/'source/reference.png')
    Image.fromarray(reference_labels).save(OUT/'source/reference-labels.png')
    state['tone_references']=ref_audit
    tone.reference_boxes=lambda: {}
    for i,record in enumerate(records):
        fid=record['id']; m=marks[fid]; body=bodies[fid]
        if only and fid!=only:continue
        origin=np.array(record['body_crop_origin']); roi=np.array(m['head'])-np.tile(origin,2)
        before=cm.norm.head_match(body,roi,templates,(roi[3]-roi[1])/179)
        factor=target_scale/before['scale']
        for attempt in range(8):
            scaled=cm.norm.resize_uniform(body,factor)
            match=cm.norm.head_match(scaled,roi*factor,templates,target_scale)
            error=100*(match['scale']/target_scale-1)
            if abs(error)<=2:
                break
            factor*=target_scale/match['scale']
        assert abs(error)<=2, (fid,'head scale',error)
        # Native source placement fixes the anatomical hip x, independently of head.
        sample_offset=[0,0]
        hip_local=(np.array(m['hip'])-origin)*factor
        offset=np.array([114*D-hip_local[0],round(132*D-helpers.sole(scaled)[1])])
        for attempt in range(4):
            layer=prior.cc.affine(scaled,np.eye(2),[0,0],offset,(1000,800))
            sampled,_=prior.sample_run(layer,sample_offset,(228,135))
            ey=132-helpers.sole(sampled)[1]
            if ey==0:break
            offset[1]+=round(ey*D)
        hip=math.floor(hip_local[1]+offset[1]);ankle=round((132-14)*D)
        assert hip<ankle,(fid,hip,ankle)
        shoulder=round((m['head'][3]-origin[1])*factor+offset[1]+5*D)
        assert shoulder<hip
        # Reuse fix18's exact horizontal band warp on the torso: head rigid,
        # pelvis and everything below it fixed. The vertical leg warp follows.
        prior.HANDS.pop(i,None)
        dx=0
        polygons=[]
        for hand in m['hands']:
            if hand is None:continue
            hx,hy=hand
            if (hy-origin[1])*factor+offset[1]+20*factor>=hip:
                pts=np.array([[hx-23,hy-24],[hx+23,hy-24],[hx+23,hy+24],[hx-23,hy+24]])
                polygons.append(((pts-origin)*factor+offset).tolist())
        desired_y=target['y'][3*i+1]
        dy=round((desired_y-prior.head(sampled)['y'])*D)
        candidates=[]
        for attempt in range(30):
            shifted_polygons=[]
            for p in polygons:
                p=np.array(p);p[:,0]+=dx*np.clip((hip-p[:,1])/(hip-shoulder),0,1)
                shifted_polygons.append(p.tolist())
            change=dict(dy_px=dy,hip_y_px=hip,ankle_y_px=ankle,upper_body_polygons_px=shifted_polygons)
            horizontal=prior.move_run(layer,dx,0,i,hip=shoulder,ankle=hip)
            moved=cm.hp.warp_body(horizontal,change)
            pixel,_=prior.sample_run(moved,sample_offset,(228,135))
            bx,by,bw,bh=match['box']
            hb=(np.array([bx,by,bx+bw,by+bh])+np.tile(offset+[dx,dy],2))/D
            box=tuple(int(v)+(-2 if j<2 else 3) for j,v in enumerate(hb))
            labels=helpers.labels_for(pixel,box)
            # Clothing is neutral regardless of its source brown cast. Leather
            # is limited to reviewed belt/strap/gaiter/glove polygons.
            eligible=np.isin(labels,[1,2]);labels[eligible]=1
            def transform(points, rigid=False):
                points=(np.array(points,dtype=float)-origin)*factor+offset
                points[:,0]+=dx*np.clip((hip-points[:,1])/(hip-shoulder),0,1)
                weight=np.clip((ankle-points[:,1])/(ankle-hip),0,1)
                points[:,1]+=dy if rigid else dy*weight
                return points/D
            for polygon in m.get('leather',[]):
                stencil=Image.new('1',pixel.size)
                ImageDraw.Draw(stencil).polygon([tuple(p) for p in transform(polygon)],fill=1)
                labels[np.asarray(stencil)&eligible]=2
            # Pads are never scarf or cloth. Their source light metal stays intact.
            for pad in m['knees']:
                if pad is None:continue
                x,y=transform([pad])[0]
                yy,xx=np.indices(labels.shape); a=np.asarray(pixel)[...,:3].astype(float)
                armor=(abs(xx-x)<=4)&(abs(yy-y)<=5)&(a@tone.LUMA>130)&(np.ptp(a,axis=2)<75)
                labels[armor]=0
            # Back-tool anchor uses the frozen hair mask; connection assertions remain.
            probe,weapon=helpers.attach(pixel,labels,fid)
            h=prior.head(probe); ey=desired_y-h['y'];ex=target['mean_x']-h['x']
            candidates.append((abs(ey)*4+abs(ex),dx,dy,moved,pixel,box,labels,h))
            if abs(ey)<=.5 and abs(ex)<=.3:break
            if abs(ey)>.5:dy+=1 if ey>0 else -1
            if abs(ex)>.3:dx+=(round(ex*D) if abs(ex)>.8 else (1 if ex>0 else -1))
        _,dx,dy,moved,pixel,box,labels,h=min(candidates,key=lambda x:x[0])
        original=tone.head_box,tone.materials,tone.idle_reference
        tone.head_box=lambda *a,**kw:box
        tone.materials=lambda *a,**kw:labels.copy()
        tone.idle_reference=lambda:(reference_image,reference_labels)
        try:
            corrected,actual_labels,tone_record=tone.correct(pixel,fid)
        finally:
            tone.head_box,tone.materials,tone.idle_reference=original
        assert np.array_equal(labels,actual_labels)
        full,weapon=helpers.attach(corrected,labels,fid)
        assert prior.head(full)==h
        assert np.array_equal(np.asarray(layer)[ankle:],np.asarray(moved)[ankle:])
        full.save(OUT/'frames'/f'{fid}.png')
        for suffix,im in [('placed',layer),('warped',moved),('tone-input',pixel),('body-corrected',corrected),('material-labels',Image.fromarray(labels))]:
            im.save(OUT/'source'/f'{fid}-{suffix}.png')
        # Re-evaluate landmarks with the selected source warp, not last trial.
        def point(p,rigid=False):
            return None if p is None else transform([p],rigid)[0].tolist()
        art=dict(knees=[point(p) for p in m['knees']],hands=[point(p,True) for p in m['hands']],
                 hip=point(m['hip']),feet=[point(p) for p in m.get('feet',[])],
                 knee_occluded=[j for j,s in enumerate(m['knee_states']) if s=='occluded'],
                 hand_occluded=[j for j,s in enumerate(m['hand_states']) if s=='occluded'])
        state['frames'][fid]=dict(source=record,source_landmarks=m,landmarks_art=art,
            factor=factor,head_before=before,head_after=match,head_scale_error_pct=error,
            body_offset=offset.tolist(),sample_offset=sample_offset,head_box=box,
            shoulder_source_y=shoulder,hip_source_y=hip,ankle_source_y=ankle,
            dx_source_px=dx,dy_source_px=dy,
            upper_body_polygons_px=polygons,head=h,sole=helpers.sole(full),
            target_head_y=desired_y,tone=tone_record,weapon=weapon)
        state['frames'][fid]['head_calibration_trials']=[dict(score=c[0],dx=c[1],dy=c[2],head=c[-1]) for c in candidates]
        write('build-state.json',state)
        print(fid,'head',h,'hip',art['hip'],'scale error',round(error,3),flush=True)
    return state


def make_timing(state):
    timing=read(BASE/'timing.json')
    run=timing['new_clips']['run']
    old=deepcopy(run)
    frames=[]
    for i,fid in enumerate(IDS):
        ticks=old['frames'][3*i:3*i+3]
        f=deepcopy(ticks[0]);f.update(drawing=fid,ticks=3,frame_file=f'frames/{fid}.png',
            dx=sum(t['dx'] for t in ticks),dx_per_tick=[t['dx'] for t in ticks])
        frames.append(f)
    run.update(frames=frames,sheet='run.png',note='R1-R16, 3 ticks each; preview only',
               events=[dict(type='footstep',tick=t) for t in (24,45)])
    strip=Image.new('RGBA',(228*16,135))
    for i,fid in enumerate(IDS):strip.paste(image(OUT/f'frames/{fid}.png'),(228*i,0))
    strip.save(OUT/'run.png')
    # Keep fix18 metadata as provenance; explicit new preview metadata is separate.
    timing['fix20']=dict(source='fix18',run_pose_order=IDS,run_pose_ticks=[3]*16,
        original_run_tick_dx=[f['dx'] for f in old['frames']],original_run_tick_vx=[f['vx'] for f in old['frames']],
        contact_ticks=[24,45],contact_note='R9/R16 are the first unambiguous planted front-boot poses; R16 anticipates R1. R15 is anatomically ambiguous, so this is a preview contact choice, not a physical contact measurement.')
    return timing


def check_outputs(state,timing):
    from measure_preview import analyze,plot
    manifest=read(preview.GAME/'manifest.json')
    old=prior.game_run(manifest);new=[image(OUT/f'frames/{fid}.png') for fid in IDS]
    measurements=analyze(new,state,old)
    write('tracks.json',measurements);plot(measurements,OUT)
    inherited=read(BASE/'timing.json')
    for name,clip in inherited['new_clips'].items():
        if name!='run':assert clip==timing['new_clips'][name],name
    unchanged=[]
    for p in (BASE/'frames').glob('*.png'):
        assert p.read_bytes()==(OUT/'frames'/p.name).read_bytes(),p.name
        unchanged.append(p.name)
    assert (OUT/'jump_fall.png').read_bytes()==(BASE/'jump_fall.png').read_bytes()
    run=timing['new_clips']['run'];oldrun=inherited['new_clips']['run']
    assert run['vfx']==oldrun['vfx']
    assert run['events']==[dict(type='footstep',tick=t) for t in (24,45)]
    assert run['ticks']==48 and run['loop'] and [f['ticks'] for f in run['frames']]==[3]*16
    assert [dx for f in run['frames'] for dx in f['dx_per_tick']]==[f['dx'] for f in oldrun['frames']]
    assert [f['vx'] for f in run['frames'] for _ in range(3)]==[f['vx'] for f in oldrun['frames']]
    heads=[prior.head(im) for im in new]
    yerr=max(abs(heads[t//3]['y']-state['target']['y'][t]) for t in range(48))
    xrange=float(np.ptp([h['x'] for h in heads])); hips=[state['frames'][fid]['landmarks_art']['hip'][0] for fid in IDS]
    assert all(abs(x-114)<1e-8 for x in hips)
    brightness=[float((np.asarray(im)[...,:3]@tone.LUMA)[np.asarray(im)[...,3]>0].mean()) for im in new]
    head_matches={};templates=cm.hp.templates(cm.norm)
    for fid,im in zip(IDS,new):
        r=state['frames'][fid];assert abs(r['head_scale_error_pct'])<=2
        assert max(map(abs,r['weapon']['anchor_adjustment_px']))<=3
        assert not r['weapon']['visibility']['failures']
        row=dict(id=fid)
        with contextlib.redirect_stdout(io.StringIO()):
            composed=cm.place_back_tool(image(OUT/f'source/{fid}-back-tool.png'),image(OUT/f'source/{fid}-body-corrected.png'),row,r['weapon']['back_tool_top_left'])
        assert composed.tobytes()==im.tobytes()
        moved=image(OUT/f'source/{fid}-warped.png');cell,_=prior.sample_run(moved,r['sample_offset'],im.size)
        assert cell.tobytes()==image(OUT/f'source/{fid}-tone-input.png').tobytes()
        roi=(np.array(r['source_landmarks']['head'])-np.tile(r['source']['body_crop_origin'],2))*r['factor']
        roi+=np.tile(np.array(r['body_offset'])+[r['dx_source_px'],r['dy_source_px']],2)
        match=cm.norm.head_match(moved,roi,templates,state['target_head_scale'])
        match['error_pct']=100*(match['scale']/state['target_head_scale']-1)
        assert abs(match['error_pct'])<=2,(fid,match)
        head_matches[fid]=match
    for meta in timing['fix20']['files']:
        factor=meta['speed_divisor']
        expected=[(30 if i%2==0 else 40)*factor for i in range(meta['stored_frames'])]
        expected[-1]+=500*factor
        assert meta['durations_ms']==expected
        with Image.open(OUT/meta['file']) as gif:
            assert gif.n_frames==meta['stored_frames'] and gif.info['loop']==0
            for i,delay in enumerate(meta['durations_ms']):
                gif.seek(i);assert gif.info['duration']==delay
                assert hashlib.sha256(gif.convert('RGB').tobytes()).hexdigest()==meta['decoded_rgb_sha256'][i]
    result=dict(head_y_error_max=yerr,head_x_range=xrange,hip_x_range=float(np.ptp(hips)),
        head_scale_error_max=max(abs(r['error_pct']) for r in head_matches.values()),
        final_source_head_matches=head_matches,
        brightness=brightness,brightness_range=max(brightness)-min(brightness),
        unchanged_fix18_frames=unchanged,measurements=measurements,**protected())
    result['failures']=[]
    for name,value,limit in [('head_y',yerr,.50000001),('head_x',xrange,1),('brightness',result['brightness_range'],4)]:
        if value>limit:result['failures'].append(dict(kind=name,value=value,limit=limit))
    result['failures'].extend(measurements['failures'])
    result['accepted']=not result['failures'] and measurements.get('accepted',False)
    write('verification.json',result)
    return result


def report(state,timing,result):
    measurements=result['measurements'];support=measurements['support_motion']
    def point(p):
        return f"({p['point'][0]:.3f}, {p['point'][1]:.3f})" if p['point'] is not None else ('遮挡' if p['state']=='occluded' else '无法量测')
    lines=['# fix20 新跑步循环合成预览 — 2026-11-15','',
        '**预览已完成；未通过全部数值验收，不应作为已验收版本集成。**','',
        '本轮只输出离线预览；未修改 game/，未联网、调用生成式出图、使用浏览器或 computer-use，未提交、推送或切换分支。未进行互动试玩，不能确认手感。','',
        '## 实现与保留范围','',
        '- 唯一新跑步来源为 v32/raw/runK1_body_c1.png、runK2_body_c1.png，原生尺寸均2172×724；依次取R1–R16，不更换、不重排。使用原有compose_move.split_rows拆分。',
        '- build_fix20.py导入fix18，经fix19仅复用标签/背武器辅助函数；源图头部模板匹配、resize_uniform、compose_combo.affine、head_path.warp_body、fix18.sample_run及tone_correct.correct均为原有处理。measure_preview.py和preview_outputs.py只负责量测、绘图和预览。',
        f"- 画布228×135，pivot沿用当前run的[114,133]，最低鞋底行132；密度{D:.12f}源px/art px。16张头部按当前run的8个均匀相位模板尺度中位数{state['target_head_scale']:.9f}对齐，最大尺度偏差{result['head_scale_error_max']:.6f}%，限值±2%。参考尺度与匹配置信度完整保存在build-state.json。",
        '- 胯点由原图目检标定，约±4原图px的不确定度写在landmarks.json；复用affine以亚源像素精度把标定胯点注册到x=114。先将fix18.move_run的水平变形带放在肩线→胯线，使头部刚性平移、胯部以下x保持；再用warp_body在胯→踝之间吸收头部y变化。没有在最终像素图上移动或补画关节。',
        '- 全部衣裤候选标签先归深色衣裤；只将目检皮带、肩带、手套皮革、绑腿窄条区域归棕色皮革，保护皮肤、护垫、围巾、靴子和头发。标签在tone_correct之前冻结。参照为fix18跑步0/6/12/18/24/30/36/42的同材质合并样本；排除背武器区域。tone_correct采用既有默认参数与深衣亮度上限。',
        '- 武器位置为冻结头发标签质心+(-21,-8)，只允许±3px候选；保留原单连通、可见连通、身体连接、重叠和截断端隐藏断言。仅在必要时采用原有“删除外露末两行”兜底，实际裁端量见表。',
        f"- fix18/frames全部{len(result['unchanged_fix18_frames'])}张原PNG作为继承材料保留，字节完全相同；新增16张R帧供新run使用。jump_fall.png字节不变。所有非run clip对象完全相同，run_start/run_stop无修改。",'',
        '## 时序与脚步事件','',
        '- R1–R16各3tick，共48tick循环。每帧vx沿用[736.36,736.36]，dx为原3tick之和18.42，dx_per_tick仍[6.14,6.14,6.14]；展开后的48tick速度/位移逐项相等。跑步尘土vfx对象及对应game文件完全不变。',
        '- footstep由原0/24调整为24/45，即R9/R16的起始tick。R16已呈现与下一轮R1相近的前脚支撑姿势，因此将原tick0事件前移3tick；R15重叠姿势存在身份歧义，此处是第一张明确支撑姿势的预览判定，不声称精准物理接触。模型与原图不完全一致，详见逐帧记录。',
        '- timing.json保留fix18既有old_clips、历史jump/dj时间线和files字段作为继承记录；本轮可播放run定义在new_clips.run，本轮GIF元数据在fix20.files，fix20.transitions保存衔接量测。历史files字段不表示本目录新生成了旧jump/dj GIF。','',
        '## 头部、胯部、亮度与背武器','',
        f"目标y(t)=27+cos(4π(t−10)/48)，A=1px；每步一次，最低点tick10/34位于支撑腿中段附近。逐tick检查包含每个姿势保持的3tick，最大误差{result['head_y_error_max']:.6f}px（限≤0.5）。头部x范围{result['head_x_range']:.6f}px（限≤1），标定胯部x范围{result['hip_x_range']:.9f}px。",
        '头顶y为第一个不透明行；x为该行起16行全部不透明像素质心，沿用fix18定义，包含该区域的可见武器。头部比例用源分辨率模板匹配，不能把模板分数当作解剖尺寸真值。',
        f"全帧亮度Y=0.299R+0.587G+0.114B，统计alpha>0的全部像素，含武器。最大−最小={result['brightness_range']:.6f}（要求≤4），{'通过' if result['brightness_range']<=4 else '失败'}；没有以材质面积差异豁免，也没有为压低差值改标签或另加整体提亮。",'',
        '| 帧 / 起始tick | 头尺度误差% | 头顶y / x | 胯(x,y) | 平均Y | 武器微调(x,y) | 裁端像素 |',
        '|---|---:|---|---|---:|---|---:|']
    for i,fid in enumerate(IDS):
        r=state['frames'][fid];w=r['weapon'];h=r['head'];hip=r['landmarks_art']['hip']
        lines.append(f"| {fid} / {i*3} | {result['final_source_head_matches'][fid]['error_pct']:+.4f} | {h['y']} / {h['x']:.4f} | ({hip[0]:.4f},{hip[1]:.4f}) | {result['brightness'][i]:.4f} | {w['anchor_adjustment_px']} | {w['trimmed_pixels']} |")
    if (OUT/'tone-options-experiment.json').exists():
        lines+=['','原有tone_correct参数诊断（不改最终默认输出）：polish=False极差5.479614，skip_dark=True为6.389331，两者同时6.531604，均未达≤4；结果保存在tone-options-experiment.json。16帧各抽查裤料内部3×3，144个像素均为深衣类1。']
    lines+=['','## 膝盖与拳头逐帧量测','',
        '护垫采用亮度Y>145、RGB极差<75、下半身y73–108的四连通块质心，目检源坐标仅用于选择实际连通块，不能作为最终量测坐标。拳头使用目检窗口内9×9手套色像素质心，是可见手套局部采样，不是完整拳头轮廓分割。',
        '近/远身份按模型和可见肢体连接推断；生成图在重叠时混合层次，身份有不确定度。R12/R13远侧有深色可见护垫残片，固定亮色阈值无法解析，列为“无法量测”，没有伪装成遮挡。两者近侧亮护垫仍正常量测。遮挡护垫不计相邻位移；拳头遮挡意味着该项覆盖不完整，不能宣布全通过。',
        f"膝盖最大相邻位移{measurements['maxima']['knees']:.6f}px（限8）；拳头最大{measurements['maxima']['hands']:.6f}px（限10）。膝盖无法量测{measurements['unknown_by_kind']['knees']}次，遮挡{measurements['occluded_by_kind']['knees']}次；拳头无法量测{measurements['unknown_by_kind']['hands']}次，遮挡{measurements['occluded_by_kind']['hands']}次。含R16→R1循环边界。",'',
        '| 帧 | 近侧护垫(x,y) | 远侧护垫(x,y) | 近侧拳头(x,y) | 远侧拳头(x,y) |',
        '|---|---|---|---|---|']
    for r in measurements['rows']:
        lines.append(f"| {r['id']} | "+' | '.join(point(p) for kind in ('knees','hands') for p in r[kind])+' |')
    lines+=['','超限明细：','','| 类型 | 身份 | 帧 | 位移px | 上限 |','|---|---|---|---:|---:|']
    for r in measurements['distances']:
        if not r['passed']:
            lines.append(f"| {'护垫' if r['kind']=='knees' else '拳头'} | {'近侧' if r['track']==0 else '远侧'} | R{r['from_frame']}→R{r['to_frame']} | {r['distance']:.6f} | {r['limit']:g} |")
    old=measurements['NOW']
    lines+=['',f"旧run按相同3tick间隔采样的最大护垫位移{old['three_tick_maxima']['knees']:.6f}px、拳头位移{old['three_tick_maxima']['hands']:.6f}px。旧轨迹沿用fix19的画面分支标签，未声称旧新分支在遮挡后有完全一致的解剖身份。旧48帧坐标与新16帧完整相邻距离均保存在tracks.json。",'',
        '## 支撑脚滑动（仅报告）','',
        f"速度对应每3tick位移18.42art px（存储dx）；根据vx×0.5/60×3计算为18.409，0.011差别来自既有dx取整，未修改它。实际清晰支撑区间R1–R7、R9–R14共有{len(support['rows'])}组量测，平均向后移动{support['mean_backward_art_px']:.6f}px。使用最低两行鞋底像素x质心；R15/R16身份歧义不纳入连续链。负值表示脚向前移动。全局最低行132来自地面注册，不能证明每帧真实接地。",'',
        '| 帧 | 实际后移px | 目标后移px | 实际−目标 |','|---|---:|---:|---:|']
    for r in support['rows']:
        lines.append(f"| {r['from_frame']}→{r['to_frame']} | {r['backward_art_px']:.6f} | {r['expected_art_px']:.2f} | {r['difference_art_px']:+.6f} |")
    lines+=['','## 起步与急停衔接','',
        '按各clip的pivot对齐后比较局部姿势，根位移另按继承dx回放。最低鞋底可能换脚，不能当作同一只脚的解剖轨迹。',
        '', '| 衔接 | 头Δ(x,y)px / 距离 | 最低鞋底Δ(x,y)px / 距离 | 判定 |', '|---|---|---|---|']
    for r in timing['fix20']['transitions']:
        lines.append(f"| {r['before']['clip']}→{r['after']['clip']} | {r['head_delta']} / {r['head_distance']:.4f} | {r['lowest_sole_delta']} / {r['lowest_sole_distance']:.4f} | 存在姿势跳变 |")
    lines+=['','run_start/run_stop按任务保留。新run的头/上身、收腿姿势与既有端点仍不完全一致，急停衔接尤其不能因头部曲线达标而视作无跳变。','',
        '## 输出与验证','',
        '- run_compare.gif、run_compare_slow4.gif：NOW当前游戏与NEW两列，原地两循环、96tick，头顶固定参考线。run_start_stop.gif：继承起步9tick、新run96tick、继承急停8tick，共113tick，位移依据存储dx。',
        '- 常速每2tick取一帧，30/40ms交替，最后帧增加500ms后回到首帧；slow4全部延时×4。这个指定35ms平均采样节奏不等于严格60Hz回放。所有GIF重新解码，核对每帧RGB哈希、时长和循环标志。',
        '- run-sheet.png：16张完整画布最近邻3倍放大，分别在下方配原有对应模型；knee-track.png、run-head-path.png：新旧轨迹；review/：16张独立审查图及起停衔接图。',
        '- frames/：继承素材+R1–R16；source/：原切分、源图变形、冻结材质标签和校色前后、实际背武器；timing.json、build-state.json、tracks.json、verification.json保存可复验数值。',
        f"- 开始/结束清单与SHA256：game/{result['game_files']}个文件完全不变；game+source共{result['protected_files']}个既有文件完全不变。分支和HEAD不变。原先工作区的未提交内容未被回退。",'',
        '复验命令（仓库根目录；失败验收应返回1，结构/哈希问题会触发断言）：','',
        '```powershell', '& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix20/build_fix20.py --check', '```','',
        '## 逐帧目检与仍不理想的帧','',
        (OUT/'visual-review.md').read_text(encoding='utf-8') if (OUT/'visual-review.md').exists() else '逐张审查记录待合入。','',
        '结论：完成指定固定来源的离线预览和实测记录；未通过的亮度、护垫/拳头跳变及量测覆盖均如实保留。未确认游戏手感。','']
    (OUT/'report.md').write_text('\n'.join(lines),encoding='utf-8')


if __name__=='__main__':
    if '--check' in sys.argv or '--preview' in sys.argv:
        state=read(OUT/'build-state.json')
    else:
        state=build_frames()
    if '--frames' in sys.argv:sys.exit(0)
    if '--check' not in sys.argv:
        from preview_outputs import build
        timing=make_timing(state)
        extra=build(prior,OUT,state,timing)
        timing['fix20'].update(extra)
        write('timing.json',timing)
    timing=read(OUT/'timing.json')
    result=check_outputs(state,timing)
    report(state,timing,result)
    print(json.dumps({k:v for k,v in result.items() if k not in ('measurements','unchanged_fix18_frames','final_source_head_matches')},ensure_ascii=True),flush=True)
    sys.exit(0 if result['accepted'] else 1)
