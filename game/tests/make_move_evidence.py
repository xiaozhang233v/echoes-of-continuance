"""Package real-window renders at two ticks per frame, with 30/40 ms holds."""
import argparse
import csv
import json
import shutil
from itertools import accumulate
from pathlib import Path

from PIL import GifImagePlugin, Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / ".scratch/elias-move3-capture"
OUT = ROOT / "production/qa/evidence/elias-move-2026-11-15"


def source(row):
    return RAW / "frames" / row["scenario"] / f"{int(row['frame']):03}.png"


def crop_for(name):
    if name.startswith("run-stop-"):
        return (80, 420, 800, 650) if name.endswith("left") else (400, 420, 800, 650)
    if name.startswith("duel-"):
        return (340, 280, 900, 650)
    if name.startswith(("combo-", "attack-return-", "dodge-", "deflect-")):
        return (400, 420, 800, 620)
    if name == "run-jump-left":
        # The sandbox camera hits its left room boundary during this run.
        return (200, 310, 760, 630)
    if name == "run-jump-right":
        return (420, 310, 700, 630)
    top = 260 if name.startswith("double-jump-") else 310
    return (500, top, 720, 640) if name.endswith("left") else (440, top, 660, 640)


def palette_frames(rows, crop):
    rgb = []
    for row in rows:
        with Image.open(source(row)) as image:
            assert image.size == (1280, 720)
            rgb.append(image.convert("RGB").crop(crop))
    # One palette keeps static background pixels stable between frames. It is
    # shared by both speeds, including attack -> armed idle for tone review.
    sample_size = (rgb[0].width // 2, rgb[0].height // 2)
    sample = Image.new("RGB", (sample_size[0], sample_size[1] * len(rgb)))
    for i, image in enumerate(rgb):
        sample.paste(image.resize(sample_size, Image.Resampling.NEAREST), (0, i * sample_size[1]))
    # Keep one palette slot free for transparent delta pixels in GIF encoding.
    palette = sample.quantize(colors=255, method=Image.Quantize.MEDIANCUT)
    return [image.quantize(palette=palette, dither=Image.Dither.NONE) for image in rgb]


def save_gif(name, rows, frames, crop, speed):
    durations = [(30 if i % 2 == 0 else 40) * speed for i in range(len(frames))]
    path = OUT / f"{name}-{'1x' if speed == 1 else '4x-slow'}.gif"
    # Write each sampled frame explicitly: Image.save coalesces identical frames,
    # which would turn the required alternating 30/40 ms holds into longer ones.
    with path.open("wb") as file:
        header, _ = GifImagePlugin.getheader(frames[0], info={"loop": 0, "optimize": False})
        for block in header:
            file.write(block)
        previous = None
        for frame, duration in zip(frames, durations):
            rgb = frame.convert("RGB")
            box = (0, 0, frame.width, frame.height) if previous is None else (
                ImageChops.difference(rgb, previous).getbbox() or (0, 0, 1, 1))
            delta = frame.crop(box)
            if previous is not None:
                diff = ImageChops.difference(rgb, previous).crop(box)
                channels = diff.split()
                unchanged = ImageChops.lighter(ImageChops.lighter(channels[0], channels[1]), channels[2]).point(
                    lambda value: 255 if value == 0 else 0)
                delta.paste(255, mask=unchanged)
            for block in GifImagePlugin.getdata(delta, offset=box[:2], duration=duration, disposal=1, transparency=255):
                file.write(block)
            previous = rgb
        file.write(b";")
    boundaries = [0, *accumulate(durations)]
    # Check every encoded source interval, including GIF-coalesced duplicates.
    with Image.open(path) as gif:
        elapsed = index = 0
        assert gif.size == (crop[2] - crop[0], crop[3] - crop[1]) and gif.n_frames > 1
        assert gif.n_frames == len(rows)
        for frame in range(gif.n_frames):
            gif.seek(frame)
            assert gif.info["duration"] == durations[frame]
            end = elapsed + gif.info["duration"]
            assert elapsed in boundaries and end in boundaries
            while index < len(frames) and boundaries[index] < end:
                assert boundaries[index] >= elapsed
                assert ImageChops.difference(gif.convert("RGB"), frames[index].convert("RGB")).getbbox() is None
                index += 1
            elapsed = end
        assert index == len(rows)
        assert elapsed == sum(durations)
    return {"file": path.name, "rendered_frames": len(rows), "duration_ms": elapsed,
            "source_intervals_verified": index, "decoded_palette_pixels_exact": True,
            "source": f"{RAW.relative_to(ROOT).as_posix()}/frames/{name}/NNN.png",
            "source_tick_stride": 2, "frame_durations_ms": durations,
            "source_size": [1280, 720], "crop": list(crop), "scaled": False,
            "palette": "one shared 255-color palette plus transparent delta index; no dithering",
            "bytes": path.stat().st_size}


def contact_pages(rows, stem, crop):
    """Keep the source RGB pixels at 1x, six rendered frames per openable page."""
    width, height = crop[2] - crop[0], crop[3] - crop[1] + 48
    pages = []
    for start in range(0, len(rows), 6):
        page_rows = rows[start:start + 6]
        sheet = Image.new("RGB", (width * 2, ((len(page_rows) + 1) // 2) * height), "#172332")
        draw = ImageDraw.Draw(sheet)
        for index, row in enumerate(page_rows):
            x, y = index % 2 * width, index // 2 * height
            with Image.open(source(row)) as frame:
                sheet.paste(frame.crop(crop), (x, y + 48))
            draw.text((x + 8, y + 4),
                      f"{row['scenario']} f{row['frame']} {row['clip']} t{row['tick']}\n"
                      f"{row['drawing']} sparks={row['spark_nodes']} cloud={row['cloud_nodes']}", fill="white")
        path = OUT / f"{stem}-{start // 6 + 1:02}.webp"
        sheet.save(path, lossless=True, exact=True, method=6)
        with Image.open(path) as check:
            check.load()
            assert check.size == sheet.size
            assert check.convert("RGB").tobytes() == sheet.tobytes()
        old_png = path.with_suffix(".png")
        if old_png.exists():
            assert old_png.parent.resolve() == OUT.resolve()
            old_png.unlink()
        pages.append(path.name)
    return pages


def gif_overview(gifs):
    """One actual decoded frame per GIF; full temporal verification is above."""
    sheet = Image.new("RGB", (900, ((len(gifs) + 2) // 3) * 235), "#172332")
    draw = ImageDraw.Draw(sheet)
    for index, item in enumerate(gifs):
        with Image.open(OUT / item["file"]) as gif:
            gif.seek(gif.n_frames // 2)
            thumb = gif.convert("RGB")
            thumb.thumbnail((292, 190), Image.Resampling.NEAREST)
        x, y = index % 3 * 300, index // 3 * 235
        sheet.paste(thumb, (x + (300 - thumb.width) // 2, y + 40))
        draw.text((x + 4, y + 4), item["file"] + "\nfull decode verified", fill="white")
    path = OUT / "gif-overview.webp"
    sheet.save(path, lossless=True, exact=True, method=6)
    return path.name


def main():
    global RAW, OUT
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--movement-only", action="store_true", help="Package the integration4 movement capture")
    args = parser.parse_args()
    if args.movement_only:
        RAW = ROOT / ".scratch/elias-move4-capture"
        OUT = ROOT / "production/qa/evidence/elias-move-2026-11-15b"
    OUT.mkdir(parents=True, exist_ok=True)
    with (RAW / "samples.csv").open(encoding="utf-8", newline="") as file:
        rows = list(csv.DictReader(file))
    results = {"gifs": [], "scenarios": {}, "runtime_acceptance_failures": []}
    actions = (["jump", "run-jump", "double-jump", "dodge", "run-stop", "deflect"] if args.movement_only
               else ["jump", "run-jump", "double-jump", "combo", "dodge"])
    names = [f"{action}-{direction}" for direction in ["right", "left"] for action in actions]
    if not args.movement_only:
        names.append("duel-right")
    for name in names:
        selected = [row for row in rows if row["scenario"] == name]
        assert selected, name
        assert all(int(b["physics_serial"]) == int(a["physics_serial"]) + 1
                   for a, b in zip(selected, selected[1:])), name
        crop = crop_for(name)
        gif_rows = selected[::2]
        frames = palette_frames(gif_rows, crop)
        for speed in [1, 4]:
            results["gifs"].append(save_gif(name, gif_rows, frames, crop, speed))
        unique = {}
        for row in selected:
            unique.setdefault((row["clip"], row["drawing"]), row)
        inspect_rows = list(unique.values())
        # Include the first and strongest recorded cloud / impact moment even
        # when its pose repeats. These remain real rendered viewport pixels.
        for field in ["cloud_nodes", "spark_nodes"]:
            active = [row for row in selected if int(row[field]) > 0]
            if active:
                inspect_rows.extend([active[0], active[len(active) // 2]])
        pages = contact_pages(inspect_rows, f"inspect-{name}", crop)
        results["scenarios"][name] = {"drawings": [list(key) for key in unique],
                                       "frames": len(selected), "consecutive_physics_serials": True,
                                       "inspection_pages": pages}
        if args.movement_only and name.startswith(("jump-", "run-jump-", "double-jump-")):
            # All seven baked fall cells share one drawing ID; inspect each cell.
            fall = [next(row for row in selected if row["clip"] == "jump_fall" and int(row["tick"]) == tick)
                    for tick in range(7)]
            results["scenarios"][name]["fall_ramp_pages"] = contact_pages(fall, f"inspect-fall-ramp-{name}", crop)
        if name.startswith("run-stop-"):
            assert {"idle", "run_start", "run", "run_stop"} <= {row["clip"] for row in selected}, name
            run_drawings = {row["drawing"] for row in selected if row["clip"] == "run"}
            assert len(run_drawings) == 48, (name, len(run_drawings))
            assert selected[-1]["clip"] == "idle" and abs(float(selected[-1]["vx"])) < 0.001, name
            results["scenarios"][name]["run_drawings"] = len(run_drawings)
            results["scenarios"][name]["returned_to_stationary_idle"] = True
        if name.startswith("deflect-"):
            drawings = {row["drawing"] for row in selected if row["clip"] == "deflect"}
            assert {"deflect_dm1b", "deflect_dm2b"} <= drawings, (name, drawings)
            direction = 1 if name.endswith("right") else -1
            recoil = (float(selected[0]["x"]) - float(selected[-1]["x"])) * direction
            assert abs(recoil - 11.0) < 0.01, (name, recoil)
            results["scenarios"][name]["recoil_px"] = recoil
            results["scenarios"][name]["trigger"] = "EchoPlayer.recoil_from_block() in the real sandbox player"
        if name.startswith("double-jump-"):
            cloud = [row for row in selected if int(row["cloud_nodes"]) > 0]
            assert cloud and cloud[0]["clip"] == "double_jump", name
            assert int(cloud[0]["tick"]) == 2, (name, cloud[0])
            assert len(cloud) == 15, (name, len(cloud))
            assert [int(row["cloud_tick"]) for row in cloud] == list(range(15)), name
            assert int(cloud[0]["cloud_frame"]) == 0, name
            assert abs(float(cloud[0]["cloud_x"]) - float(cloud[0]["x"])) < 0.001
            # The approved cloud placement rule remains one pixel above feet.
            expected_y = float(cloud[0]["feet_y"]) - float(cloud[0]["art_scale"])
            assert abs(float(cloud[0]["cloud_y"]) - expected_y) < 0.001
            assert len({(row["cloud_x"], row["cloud_y"]) for row in cloud}) == 1, name
            results["scenarios"][name]["cloud"] = {"first_visual_tick": 2,
                "world_position": [float(cloud[0]["cloud_x"]), float(cloud[0]["cloud_y"])],
                "rendered_frames": len(cloud), "cloud_ticks": list(range(15)),
                "first_cloud_frame": 0, "world_position_locked": True}
        if name.startswith("combo-"):
            assert all(int(row["spark_nodes"]) == 0 for row in selected), name
        if name == "duel-right":
            impact_pairs = [(previous, row) for previous, row in zip(selected, selected[1:])
                            if int(row["enemy_health"]) < int(previous["enemy_health"])]
            impacts = [row for _, row in impact_pairs]
            assert impacts and all(int(row["spark_nodes"]) > 0 for row in impacts)
            results["scenarios"][name]["damaging_hit_frames"] = [int(row["frame"]) for row in impacts]
            steps = [int(row["step"]) for row in impacts]
            weak_steps = [int(row["step"]) for before, row in impact_pairs if before["enemy_weak"] == "true"]
            results["scenarios"][name]["hit_steps"] = steps
            results["scenarios"][name]["weak_hit_steps"] = weak_steps
            first_two_weak = steps[:2] == weak_steps[:2] == [1, 2]
            third_lethal = steps == [1, 2, 3] and int(impacts[-1]["enemy_health"]) == 0
            results["scenarios"][name]["first_two_inside_weak_window"] = first_two_weak
            results["scenarios"][name]["third_hit_lethal"] = third_lethal
            if not first_two_weak or not third_lethal:
                results["runtime_acceptance_failures"].append(
                    f"{name}: first two weak hits then lethal third failed; hit_steps={steps}, weak_hit_steps={weak_steps}")
            for index, row in enumerate(impacts):
                shutil.copyfile(source(row), OUT / f"duel-hit-{index + 1}.png")
        print(f"PACKAGED {name}: {sum(item['bytes'] for item in results['gifs'] if item['file'].startswith(name + '-'))} GIF bytes", flush=True)
    for direction in ([] if args.movement_only else ["right", "left"]):
        name = f"attack-return-{direction}"
        selected = [row for row in rows if row["scenario"] == name]
        assert selected and all(int(row["spark_nodes"]) == 0 for row in selected)
        assert all(int(b["physics_serial"]) == int(a["physics_serial"]) + 1
                   for a, b in zip(selected, selected[1:])), name
        attack = [row for row in selected if row["clip"] == "attack_1"]
        assert attack and attack[-1]["drawing"] == "combo_c6"
        recovery = next(row for row in selected if row["clip"] == "idle_armed")
        poses = list({row["drawing"]: row for row in reversed(attack)}.values())[::-1]
        pages = contact_pages([*poses, recovery], f"first-strike-poses-{direction}", (440, 420, 760, 620))
        results["scenarios"][name] = {"frames": len(selected), "consecutive_physics_serials": True,
            "first_strike_tick_pages": pages, "first_displayed_tick": int(attack[0]["tick"]),
            "last_displayed_tick": int(attack[-1]["tick"]), "full_return_to_idle_armed": True}
    jump = next(row for row in rows if row["scenario"] == "jump-right" and row["clip"] == "jump_apex")
    shutil.copyfile(source(jump), OUT / "jump-pivot.png")
    shutil.copyfile(RAW / "samples.csv", OUT / "samples.csv")
    results["gif_overview"] = gif_overview(results["gifs"])
    (OUT / "capture-verification.json").write_text(json.dumps(results, indent=2) + "\n", encoding="utf-8")
    size = sum(path.stat().st_size for path in OUT.rglob("*") if path.is_file())
    assert size < 40_000_000, size
    print(f"MOVE_EVIDENCE_ENCODING_PASS {len(results['gifs'])} GIFs; {size} bytes; raw frames: {RAW}")
    print(f"RUNTIME_ACCEPTANCE_FAILURES {results['runtime_acceptance_failures']}")


if __name__ == "__main__":
    main()
