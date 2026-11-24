"""Render fix8 art on the exact saved fix7 timeline; no physics regeneration."""
import hashlib
import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True
OUT = Path(__file__).resolve().parent
HERE = OUT.parent
sys.path.insert(0, str(HERE))
from PIL import Image
import make_move_previews as preview


def main():
    timing = json.loads((HERE / 'fix7/timing.json').read_text(encoding='utf-8'))
    track = json.loads((OUT / 'back_track.json').read_text(encoding='utf-8'))
    manifest = json.loads((preview.GAME / 'manifest.json').read_text(encoding='utf-8'))
    drawings = preview.load_drawings(manifest)
    for record in track['frames']:
        drawings[record['id']] = Image.open(OUT / 'frames' / (record['id'] + '.png')).convert('RGBA')
    vfx = json.loads((OUT / 'vfx/manifest.json').read_text(encoding='utf-8'))
    old_vfx = timing['vfx']['manifest']
    failures = {row['id'] for row in track['mandatory_failures']}
    for key in ('file', 'frame_size', 'frame_ticks', 'pivot', 'pivot_meaning',
                'spawn_pose', 'spawn_tick', 'world_locked'):
        assert vfx[key] == old_vfx[key], (key, 'Airflow placement or timing changed')
    strip = Image.open(OUT / 'vfx' / vfx['file']).convert('RGBA')
    airflow = [strip.crop((i * 120, 0, (i + 1) * 120, 60)) for i in range(7)]
    for name, clip in timing['clips'].items():
        def render(tick, slow=False):
            title = (f"{tick['segment']} | {tick['id']} | tick {tick['tick']}\n"
                     f"air {tick.get('air_tick', '-')} | h={tick['height_px']:.2f} | vy={tick['vy_px_s']:.2f}"
                     if slow else name.replace('_', ' '))
            if tick['id'] in failures:
                title += ' | REVIEW: D2 cut end exposed'
            effect = tick['vfx']
            layer = (airflow[effect['frame_index']], effect['render_top_left_px']) if effect else None
            return preview.render_frame(drawings[tick['id']], tick['render_height_px'], title,
                                        tick['slide_x_px'], pixel_text=True,
                                        canvas_width=clip['canvas_art_size'][0], vfx=layer)
        clip['files'] = [preview.save_gif(name, [render(t) for t in clip['ticks']], output_dir=OUT)]
        if name == 'double_jump':
            clip['files'].append(preview.save_gif(name + '_slow4', [render(t, True) for t in clip['ticks']],
                                                  factor=4, output_dir=OUT))
        print(name, clip['files'], flush=True)
    timing['pixel_sha256'] = {r['id']: hashlib.sha256((OUT / 'frames' / (r['id'] + '.png')).read_bytes()).hexdigest()
                              for r in track['frames']}
    timing['review_notes'] = {fid: 'cut end exposed; no valid placement within allowed radius' for fid in failures}
    timing['weapon_acceptance_failures'] = track['mandatory_failures']
    timing['vfx']['manifest'] = vfx
    timing['visual'] = {'pose_sheet': track['pose_sheet'], 'body_changes': [],
                        'weapon': 'Reference nape() hair centroid + (-21,-8); bounded exceptions in back_track.json.'}
    (OUT / 'pose-origin.json').write_bytes((HERE / 'fix7/pose-origin.json').read_bytes())
    (OUT / 'timing.json').write_text(json.dumps(timing, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')


if __name__ == '__main__':
    main()
