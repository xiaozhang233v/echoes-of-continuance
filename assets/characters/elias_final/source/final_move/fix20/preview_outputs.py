"""Preview rendering only; reuse fix18's renderer and exact GIF encoder."""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw


def build(prior, out, state, timing):
    """Write the requested previews beneath out and return their audit metadata."""
    out = Path(out)
    preview = prior.preview
    manifest = prior.read(preview.GAME / 'manifest.json')
    clips = timing['new_clips']
    run_pivot = tuple(manifest['clips']['run'].get('pivot', manifest['character_canvas']['pivot']))
    old = prior.game_run(manifest)
    new = [prior.image(out / 'frames' / f'R{i+1}.png') for i in range(16)]
    target_y = float(state['target']['mean_y'])
    old_pivot, old_out, old_prior_out = preview.PIVOT, prior.base.OUT, prior.OUT
    prior.base.OUT = prior.OUT = out
    files = []

    def panel(im, pivot, title, slide_x=0., width=320, camera_x=None):
        preview.PIVOT = tuple(pivot)
        rendered = preview.render_frame(im, 0., title, slide_x, pixel_text=True, canvas_width=width)
        line = round((330 - run_pivot[1] + target_y) * 2)
        draw = ImageDraw.Draw(rendered)
        draw.line((60, line, width*2-60, line), fill=(220, 120, 120))
        if camera_x is not None:
            # Reference marks below the feet make camera-follow travel visible.
            for world_x in range(math.floor((camera_x-160)/64)*64,
                                 math.ceil((camera_x+width-160)/64)*64+1, 64):
                x = 2*round(160+world_x-camera_x)
                draw.line((x, 670, x, 684), fill=preview.GROUND)
        return rendered

    def pair(left, right):
        result = Image.new('RGB', (1280, 720), preview.BG)
        result.paste(left, (0, 0))
        result.paste(right, (640, 0))
        return result

    try:
        renders = []
        for tick in range(0, 96, 2):
            i = tick % 48
            renders.append(pair(panel(old[i], run_pivot, f'NOW | run48_{i} | tick {tick}'),
                                panel(new[i // 3], run_pivot, f'NEW | R{i // 3 + 1} | tick {tick}')))
        compare = prior.base.save_pair('run_compare', renders)
        for meta in compare:
            meta['sampled_ticks'] = list(range(0, 96, 2))
            meta['source_ticks'] = 96
            meta['pause_after_last_frame_ms'] = 500 * meta['speed_divisor']
        files.extend(compare)

        # Call fix18's exact resolver: rs1/2/3 and st1/2/3 come from the current
        # game; the copied rsA/B and stA/B PNGs override its intermediate poses.
        _, drawings = prior.art(manifest)

        def tick_displacements(frame):
            values = frame.get('dx_per_tick')
            if values is None:
                values = [frame.get('dx', 0.)/frame['ticks']]*frame['ticks']
            assert len(values) == frame['ticks']
            assert math.isclose(sum(values), frame.get('dx', 0.), abs_tol=1e-9)
            return values

        timeline = []
        for name in ('run_start', 'run', 'run_stop'):
            if name == 'run':
                for cycle in range(2):
                    for i, frame in enumerate(clips[name]['frames']):
                        timeline.extend(dict(clip=name, id=f'R{i+1}', image=new[i],
                                             pivot=run_pivot, dx=dx, cycle=cycle)
                                        for dx in tick_displacements(frame))
                continue
            clip = clips[name]
            pivot = tuple(clip.get('pivot', manifest['character_canvas']['pivot']))
            for frame in clip['frames']:
                fid = frame['drawing']
                im = drawings.get(fid)
                if im is None:
                    im = drawings.get(fid.removeprefix('move_'))
                assert im is not None, ('Missing inherited drawing', name, fid)
                assert im.size == tuple(clip['frame_size']), (name, fid, im.size)
                timeline.extend(dict(clip=name, id=fid, image=im, pivot=pivot, dx=dx)
                                for dx in tick_displacements(frame))
        root_x = 0.
        for row in timeline:
            row['root_x'] = root_x
            root_x += row['dx']
        motion = []
        for tick in range(0, len(timeline), 2):
            row = timeline[tick]
            camera_x = max(0., row['root_x']-320.)
            motion.append(panel(row['image'], row['pivot'],
                                f"NEW | {row['clip']} {row['id']} | tick {tick} | x={row['root_x']:.2f}",
                                row['root_x']-camera_x, width=640, camera_x=camera_x))
        motion_meta = prior.base.save_pair('run_start_stop', motion)
        # The existing encoder writes a pair; retain the requested normal-speed
        # sequence only. This output belongs exclusively to this build.
        (out / 'run_start_stop_slow4.gif').unlink()
        motion_meta = motion_meta[:1]
        motion_meta[0].update(sampled_ticks=list(range(0, len(timeline), 2)),
                              source_ticks=len(timeline), pause_after_last_frame_ms=500)
        files.extend(motion_meta)

        def position(row):
            im, pivot = row['image'], row['pivot']
            a = np.asarray(im)[..., 3] > 0
            head = prior.head(im)
            sole_y = int(np.nonzero(a)[0].max())
            sole_x = float(np.nonzero(a[sole_y])[0].mean())
            return dict(id=row['id'], clip=row['clip'], pivot=list(pivot),
                        root_x=row['root_x'],
                        head=[head['x']-pivot[0], head['y']-pivot[1]],
                        lowest_sole=[sole_x-pivot[0], sole_y-pivot[1]],
                        world_head=[row['root_x']+head['x']-pivot[0], head['y']-pivot[1]],
                        world_lowest_sole=[row['root_x']+sole_x-pivot[0], sole_y-pivot[1]])

        transitions = []
        boundary_indices = [i for i in range(1, len(timeline))
                            if timeline[i]['clip'] != timeline[i-1]['clip']]
        for i in boundary_indices:
            a, b = position(timeline[i-1]), position(timeline[i])
            transitions.append(dict(tick=i, before=a, after=b,
                head_delta=[b['head'][j]-a['head'][j] for j in range(2)],
                head_distance=math.dist(a['head'], b['head']),
                lowest_sole_delta=[b['lowest_sole'][j]-a['lowest_sole'][j] for j in range(2)],
                lowest_sole_distance=math.dist(a['lowest_sole'], b['lowest_sole']),
                root_dx=b['root_x']-a['root_x'],
                world_head_delta=[b['world_head'][j]-a['world_head'][j] for j in range(2)],
                world_lowest_sole_delta=[b['world_lowest_sole'][j]-a['world_lowest_sole'][j] for j in range(2)],
                note='Pivot-aligned local pixels; lowest sole may switch feet, not a tracked anatomical foot.'))

        review = out / 'review'
        review.mkdir(exist_ok=True)
        for i, im in enumerate(new):
            view = Image.new('RGB', (912, 572), preview.BG)
            view.paste(im.resize((912, 540), Image.Resampling.NEAREST), (0, 32),
                       im.resize((912, 540), Image.Resampling.NEAREST))
            d = ImageDraw.Draw(view)
            d.text((16, 10), f'R{i+1} | ticks {i*3}-{i*3+2} | 4x nearest', fill=preview.TEXT)
            d.line((40, 32+round(target_y*4), 872, 32+round(target_y*4)), fill=(220, 120, 120))
            view.save(review / f'R{i+1}.png')

        transition_views = []
        for i in boundary_indices:
            for j in (i-1, i):
                row = timeline[j]
                transition_views.append(panel(row['image'], row['pivot'],
                                        f"{row['clip']} {row['id']} | tick {j}"))
        sheet = Image.new('RGB', (640*4, 720), preview.BG)
        for i, im in enumerate(transition_views):
            sheet.paste(im, (640*i, 0))
        sheet.save(review / 'transitions.png')

        # Full 228x135 cells are enlarged exactly 3x. Each guide is an unaltered
        # 250-pixel-wide crop from the specified row, with only blank bottom cut.
        tile_w, tile_h = 684, 870
        sheet = Image.new('RGB', (4*tile_w, 4*tile_h), preview.BG)
        d = ImageDraw.Draw(sheet)
        guides = [prior.image(out.parent/'run_v2'/f'guide_row{i}.png') for i in (1, 2)]
        for i, im in enumerate(new):
            x, y = (i % 4)*tile_w, (i // 4)*tile_h
            d.text((x+16, y+8), f'R{i+1} | ticks {i*3}-{i*3+2} | character 3x', fill=preview.TEXT)
            big = im.resize((684, 405), Image.Resampling.NEAREST)
            sheet.paste(big, (x, y+26), big)
            guide = guides[i//8]
            assert guide.width % 8 == 0
            width = guide.width // 8
            pose = guide.crop(((i % 8)*width, 0, (i % 8+1)*width, 420))
            sheet.paste(pose, (x+(tile_w-width)//2, y+448))
            d.text((x+16, y+432), f'mannequin pose({i}/16)', fill=preview.TEXT)
        sheet.save(out / 'run-sheet.png')
    finally:
        preview.PIVOT, prior.base.OUT, prior.OUT = old_pivot, old_out, old_prior_out
    return dict(files=files, transitions=transitions, run_cycles=2,
                motion_ticks=len(timeline), run_entry_pose='R1', run_exit_pose='R16',
                motion_mode='inherited per-tick dx, fixed camera until x=320 then camera follows; ground marks every64 art px',
                motion_total_dx=root_x,
                motion_timeline=[{k:r[k] for k in ('clip','id','dx','root_x')} for r in timeline],
                render_vfx=False, guide_sources=['run_v2/guide_row1.png', 'run_v2/guide_row2.png'])
