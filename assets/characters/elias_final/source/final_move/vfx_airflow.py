"""Offline fix8 double-jump cloud burst; run with sprite-gen Python -B.

render_frames() returns five native RGBA frames. build() writes only fix8
VFX assets and the 4x sheet. The pivot is the D2 first-tick foot position;
the preview keeps that world position fixed for all 15 effect ticks.
Running this file also refreshes only the two double-jump GIFs from saved
fix8 timing; character art, weapons and timeline files are never written.
"""
import json
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

HERE = Path(__file__).resolve().parent
FRAME_SIZE = (120, 60)
FRAME_TICKS = [3] * 5
FRAME_ALPHA = (.65, .525, .4, .275, .15)
PIVOT = (60, 8)
PALETTE = ((174, 182, 186), (127, 136, 141))
FILE = "vfx_elias_double_jump_air.png"
SEED = 20261105

# Each row is newly drawn: (x, y, half-width, half-height) from the foot.
# Five shallow masses bloom on frame 2, then separate into smaller remnants.
CLOUDS = (
    ((-12, 7, 6, 3), (11, 8, 7, 3), (-6, 5, 8, 4),
     (4, 5, 8, 4), (0, 10, 8, 3)),
    ((-28, 8, 9, 4), (27, 10, 10, 5), (-13, 7, 13, 6),
     (12, 9, 13, 6), (-2, 15, 14, 6)),
    ((-30, 9, 6, 3), (29, 12, 7, 4), (-16, 8, 8, 4),
     (15, 11, 8, 4), (-2, 17, 8, 3)),
    ((-31, 11, 4, 2), (30, 13, 4, 2), (-17, 9, 5, 3),
     (16, 13, 5, 2), (-3, 18, 4, 2)),
    ((-32, 12, 2, 1), (31, 14, 2, 1), (-17, 9, 3, 2), (16, 15, 2, 1)),
)


def cloud_mask(cx, cy, rx, ry, age, rng):
    """Union shallow lobes; erode scattered boundary pixels as they dissolve."""
    mask = Image.new("L", FRAME_SIZE)
    draw = ImageDraw.Draw(mask)
    for box in ((-.85, -.3, .85, .75), (-1, -.5, .1, .65),
                (-.64, -1, .32, .56), (-.05, -.8, .8, .58),
                (.25, -.2, 1, .7), (-.43, .02, .56, 1)):
        coords = [max(-1, min(1, v + rng.uniform(-.08, .08))) for v in box]
        draw.ellipse((round(cx + coords[0]*rx), round(cy + coords[1]*ry),
                      round(cx + coords[2]*rx), round(cy + coords[3]*ry)), fill=255)
    if age >= 2:
        edge = []
        for y in range(cy-ry, cy+ry+1):
            for x in range(cx-rx, cx+rx+1):
                if mask.getpixel((x, y)) and any(not mask.getpixel((x+dx, y+dy))
                                               for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1))):
                    edge.append((x, y))
        for point in rng.sample(edge, max(1, round(len(edge) * (.08 + .06*(age-2))))):
            draw.point(point, fill=0)
    bounds = mask.getbbox()
    assert bounds and bounds[3]-bounds[1] <= 14, 'Individual cloud too tall'
    return mask


def render_frames():
    rng = random.Random(SEED)
    frames = []
    for age, clouds in enumerate(CLOUDS):
        frame = Image.new("RGBA", FRAME_SIZE)
        frames.append(frame)
        for x, y, rx, ry in clouds:
            cx, cy = PIVOT[0]+x, PIVOT[1]+y
            mask = cloud_mask(cx, cy, rx, ry, age, rng)
            # Four-neighbor erosion leaves one dark pixel at every outer edge.
            inside = mask.copy()
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                inside = ImageChops.darker(inside, ImageChops.offset(mask, dx, dy))
            frame.paste(PALETTE[1] + (255,), (0, 0), mask)
            middle = Image.new("L", FRAME_SIZE)
            mid_y = cy + round(ry * .25)
            ImageDraw.Draw(middle).polygon(
                [(cx-rx, cy-ry), (cx+rx, cy-ry), (cx+rx, mid_y-2),
                 (cx+rx//3, mid_y+1), (cx-rx//3, mid_y-1), (cx-rx, mid_y)], fill=255)
            frame.paste(PALETTE[0] + (255,), (0, 0), ImageChops.darker(inside, middle))
        # Apply alpha once after all overlaps: every visible pixel has one value.
        alpha = round(FRAME_ALPHA[age] * 255)
        frame.putalpha(frame.getchannel('A').point(lambda value: alpha if value else 0))
    return frames


def self_check(frames):
    assert len(frames) == 5 and all(frame.size == FRAME_SIZE for frame in frames)
    assert FRAME_TICKS == [3]*5 and all(4 <= len(row) <= 5 for row in CLOUDS)
    counts, alphas = [], [round(value*255) for value in FRAME_ALPHA]
    used = set()
    for frame, alpha in zip(frames, alphas):
        colors = frame.getcolors(FRAME_SIZE[0]*FRAME_SIZE[1])
        assert {color[3] for _, color in colors} == {0, alpha}, colors
        visible = {color[:3] for _, color in colors if color[3]}
        assert visible <= set(PALETTE), visible
        used |= visible
        counts.append(sum(count for count, color in colors if color[3]))
    assert used == set(PALETTE)
    assert 0 < counts[0] < counts[1]
    assert all(a > b > 0 for a, b in zip(counts[1:], counts[2:])), counts
    assert counts[-1] < counts[1] * .1
    assert alphas == [166, 134, 102, 70, 38]
    bounds = [frame.getbbox() for frame in frames]
    width, height = bounds[1][2]-bounds[1][0], bounds[1][3]-bounds[1][1]
    assert 70 <= width <= 75 and 18 <= height <= 22, bounds[1]
    assert all(b[2]-b[0] <= width and b[3]-b[1] <= 22 for b in bounds), bounds
    assert counts[1]/(width*height) > .5, 'Peak cloud must remain a solid burst'
    assert frames[1].getpixel((PIVOT[0], PIVOT[1]+10))[3] == alphas[1], 'No central ring hole'
    assert all(0 < b[0] < b[2] < FRAME_SIZE[0] and 0 < b[1] < b[3] < FRAME_SIZE[1]
               for b in bounds), bounds
    assert len({frame.getchannel('A').point(lambda a: 255 if a else 0).tobytes()
                for frame in frames}) == 5
    assert [frame.tobytes() for frame in frames] == [frame.tobytes() for frame in render_frames()]
    return {"visible_pixels": counts, "bounds": bounds, "palette": "PASS", "uniform_frame_alpha": "PASS",
            "alpha_u8": alphas,
            "seed": SEED, "repeatable": True, "solid_clouds": [len(row) for row in CLOUDS],
            "peak_size": [width, height], "max_cloud_height_px": 14,
            "frame_size": list(FRAME_SIZE), "final_frame_empty": False,
            "disappear_after_tick": sum(FRAME_TICKS)}


def build(output_dir=None):
    output = Path(output_dir) if output_dir is not None else HERE / "fix8"
    target = output / "vfx"
    target.mkdir(parents=True, exist_ok=True)
    frames = render_frames()
    checks = self_check(frames)
    strip = Image.new("RGBA", (FRAME_SIZE[0]*len(frames), FRAME_SIZE[1]))
    for i, frame in enumerate(frames):
        strip.paste(frame, (i*FRAME_SIZE[0], 0))
    strip.save(target / FILE)
    manifest = {"file": FILE, "frame_size": list(FRAME_SIZE), "frame_ticks": FRAME_TICKS,
                "frame_alpha": list(FRAME_ALPHA),
                "pivot": list(PIVOT), "pivot_meaning": "foot-origin",
                "spawn_pose": "D2", "spawn_tick": 0, "world_locked": True, "checks": checks}
    (target / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    # Nearest-neighbor only: labels/background belong to the contact sheet.
    sheet = Image.new("RGB", (FRAME_SIZE[0]*4*len(frames), FRAME_SIZE[1]*4+32), (30, 35, 41))
    draw = ImageDraw.Draw(sheet)
    for i, frame in enumerate(frames):
        x = i*FRAME_SIZE[0]*4
        draw.text((x+8, 8), f"{i+1}  ticks {i*3+1}-{i*3+3}  alpha {FRAME_ALPHA[i]:.3f}", fill=(230, 236, 238))
        enlarged = frame.resize((480, 240), Image.Resampling.NEAREST)
        sheet.paste(enlarged, (x, 32), enlarged)
        draw.line([(x, 32), (x, 271)], fill=(57, 64, 70))
        draw.line([(x+PIVOT[0]*4-4, 32+PIVOT[1]*4),
                   (x+PIVOT[0]*4+4, 32+PIVOT[1]*4)], fill=(84, 126, 143))
    sheet.save(output / "airflow-sheet.png")
    # Verify the saved strip too, so the check covers serialization and order.
    with Image.open(target / FILE) as saved:
        assert saved.size == (600, 60)
        self_check([saved.crop((i*120, 0, (i+1)*120, 60)).convert("RGBA") for i in range(5)])
    return manifest


def build_previews(output_dir=None):
    """Reuse frozen tick records, replacing only the cloud layer in two GIFs."""
    import make_move_previews as preview

    output = Path(output_dir) if output_dir is not None else HERE / "fix8"
    timing = json.loads((output / "timing.json").read_text(encoding="utf-8"))
    track = json.loads((output / "back_track.json").read_text(encoding="utf-8"))
    manifest = json.loads((output / "vfx/manifest.json").read_text(encoding="utf-8"))
    for key, value in timing["vfx"]["manifest"].items():
        if key not in ("checks", "frame_ticks"):
            assert manifest[key] == value, (key, "Effect placement or timing changed")
    drawings = preview.load_drawings(json.loads((preview.GAME / "manifest.json").read_text(encoding="utf-8")))
    for record in track["frames"]:
        with Image.open(output / "frames" / (record["id"] + ".png")) as saved:
            drawings[record["id"]] = saved.convert("RGBA")
    failures = {record["id"] for record in track["mandatory_failures"]}
    with Image.open(output / "vfx" / FILE) as strip:
        airflow = [strip.crop((i*120, 0, (i+1)*120, 60)).convert("RGBA") for i in range(5)]
    clip = timing["clips"]["double_jump"]
    order = [index for index, ticks in enumerate(manifest['frame_ticks']) for _ in range(ticks)]
    active = [tick for tick in clip['ticks'] if tick['vfx'] and tick['vfx']['age_ticks'] < len(order)]
    spawn = next(tick for tick in clip['ticks'] if tick['id'] == manifest['spawn_pose'])
    assert active[0] == spawn and manifest['spawn_tick'] == 0
    assert [tick['vfx']['age_ticks'] for tick in active] == list(range(15))
    assert all(tick['vfx']['render_top_left_px'] == spawn['vfx']['render_top_left_px']
               and tick['vfx']['world_position_px'] == spawn['vfx']['world_position_px']
               for tick in active)
    results = []
    for slow, name in ((False, "double_jump"), (True, "double_jump_slow4")):
        frames = []
        for tick in clip["ticks"]:
            title = (f"{tick['segment']} | {tick['id']} | tick {tick['tick']}\n"
                     f"air {tick.get('air_tick', '-')} | h={tick['height_px']:.2f} | vy={tick['vy_px_s']:.2f}"
                     if slow else "double jump")
            if tick["id"] in failures:
                title += " | REVIEW: D2 cut end exposed"
            effect = tick["vfx"]
            # Frozen timing retains the historical 21-tick VFX records. Only the
            # new manifest controls cloud lifetime; character timing stays intact.
            layer = ((airflow[order[effect['age_ticks']]], effect['render_top_left_px'])
                     if effect and effect['age_ticks'] < len(order) else None)
            frames.append(preview.render_frame(
                drawings[tick["id"]], tick["render_height_px"], title, tick["slide_x_px"],
                pixel_text=True, canvas_width=clip["canvas_art_size"][0], vfx=layer))
        result = preview.save_gif(name, frames, factor=4 if slow else 1, output_dir=output)
        prior = next(record for record in clip["files"] if record["file"] == result["file"])
        for key in ("file", "duration_ms", "tick_count", "speed_divisor"):
            assert result[key] == prior[key], (key, result, prior)
        results.append(result)
    return results


if __name__ == "__main__":
    print(json.dumps(build(), indent=2))
    print(json.dumps(build_previews(), indent=2))
