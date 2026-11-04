"""Package real-window deflect PNGs; raw renders remain under .scratch."""
import csv
import json
import shutil
from itertools import accumulate
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageStat

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / ".scratch/elias-deflect-2026-11-04"
OUT = ROOT / "production/qa/evidence/elias-deflect-2026-11-04"
GIF_CROP = (320, 340, 960, 640)


def source(row):
    return RAW / "frames" / row["scenario"] / f"{int(row['frame']):03}.png"


def save_gif(name, rows, speed):
    frames = []
    for row in rows:
        with Image.open(source(row)) as image:
            assert image.size == (1280, 720)
            frames.append(image.convert("RGB").crop(GIF_CROP))
    # Cumulative 10 ms rounding keeps the recorded 60 Hz duration accurate.
    duration = [round((i + 1) * 100 / 60 * speed) * 10 - round(i * 100 / 60 * speed) * 10
                for i in range(len(frames))]
    path = OUT / f"{name}-{'1x' if speed == 1 else '4x-slow'}.gif"
    encoded = [frame.quantize(colors=256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
               for frame in frames]
    encoded[0].save(path, save_all=True, append_images=encoded[1:], duration=duration,
                    loop=0, optimize=True, disposal=1)
    boundaries = [0, *accumulate(duration)]
    palette_errors = [ImageStat.Stat(ImageChops.difference(frame, quantized.convert("RGB")))
                      for frame, quantized in zip(frames, encoded)]
    max_mean_error = max(sum(error.mean) / 3 for error in palette_errors)
    max_rms_error = max((sum(value * value for value in error.rms) / 3) ** 0.5 for error in palette_errors)
    with Image.open(path) as gif:
        assert gif.n_frames > 1 and gif.size == (640, 300)
        total = 0
        source_index = 0
        decoded_frames = gif.n_frames
        for i in range(gif.n_frames):
            gif.seek(i)
            end = total + gif.info["duration"]
            assert total in boundaries and end in boundaries, (path.name, total, end)
            decoded = gif.convert("RGB")
            # GIF may coalesce identical frames. Every source interval must
            # still decode to its exact palette image at its cumulative time.
            while source_index < len(frames) and boundaries[source_index] < end:
                assert boundaries[source_index] >= total
                difference = ImageChops.difference(decoded, encoded[source_index].convert("RGB"))
                assert difference.getbbox() is None, (path.name, source_index)
                source_index += 1
            total = end
        assert source_index == len(frames)
        assert abs(total - len(rows) * 1000 / 60 * speed) <= 10
    return {"file": path.name, "rendered_frames": len(rows), "duration_ms": total,
            "source": f".scratch/elias-deflect-2026-11-04/frames/{name}/NNN.png",
            "source_size": [1280, 720], "crop": list(GIF_CROP), "scaled": False,
            "decoded_frames": decoded_frames, "source_intervals_verified": source_index,
            "decoded_palette_pixels_exact": True, "palette_colors": 256,
            "max_frame_mean_absolute_error_0_255": round(max_mean_error, 6),
            "max_frame_rms_error_0_255": round(max_rms_error, 6), "bytes": path.stat().st_size}


def contact_sheet(rows, name, gif_path=None):
    width, height, columns = 440, 268, 3
    sheet = Image.new("RGB", (columns * width, ((len(rows) + columns - 1) // columns) * height), "#172332")
    draw = ImageDraw.Draw(sheet)
    for i, row in enumerate(rows):
        if gif_path:
            at_ms = round(int(row["frame"]) * 100 / 60) * 10
            with Image.open(gif_path) as image:
                elapsed = 0
                for frame in range(image.n_frames):
                    image.seek(frame)
                    elapsed += image.info["duration"]
                    if elapsed > at_ms:
                        crop = image.convert("RGB").crop((100, 25, 540, 265))
                        break
        else:
            with Image.open(source(row)) as image:
                crop = image.crop((420, 365, 860, 605))
        x, y = (i % columns) * width, (i // columns) * height
        sheet.paste(crop, (x, y + 28))
        draw.text((x + 6, y + 6), f"{row['scenario']} f{row['frame']} {row['drawing']} t{row['tick']}", fill="white")
    sheet.save(OUT / name)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    with (RAW / "samples.csv").open(encoding="utf-8", newline="") as file:
        rows = list(csv.DictReader(file))
    manifest = json.loads((ROOT / "game/assets/characters/elias/manifest.json").read_text(encoding="utf-8"))
    expected = manifest["clips"]["deflect"]
    results = {"gifs": [], "scenarios": {}}
    for scenario in ["deflect-right", "deflect-left"]:
        selected = [row for row in rows if row["scenario"] == scenario]
        assert selected, scenario
        assert all(int(b["physics_serial"]) == int(a["physics_serial"]) + 1 for a, b in zip(selected, selected[1:]))
        recoil = [row for row in selected if row["clip"] == "deflect"]
        assert {int(row["tick"]) for row in recoil} == set(range(expected["ticks"]))
        unique = {}
        for row in recoil:
            unique.setdefault(row["drawing"], row)
        assert list(unique) == [frame["drawing"] for frame in expected["frames"]]
        idle = next(row for row in selected if row["clip"] == "idle_armed" and int(row["frame"]) > int(recoil[-1]["frame"]))
        direction = 1 if scenario.endswith("right") else -1
        scale = float(recoil[0]["art_scale"])
        displacement = (float(idle["x"]) - float(recoil[0]["x"])) / scale
        assert abs(displacement + direction * 11) < 0.01, (scenario, displacement)
        root_by_drawing = dict.fromkeys(unique, 0.0)
        moving_ticks = []
        for previous, current in zip(recoil, recoil[1:]):
            dx = (float(current["x"]) - float(previous["x"])) / scale
            root_by_drawing[current["drawing"]] += dx
            if current["drawing"] in ["deflect_d2", "deflect_d3"]:
                assert abs(dx + direction * 1.1) < 0.01, (scenario, current)
                assert abs(float(current["vx"]) / scale + direction * 66) < 0.01
                moving_ticks.append(int(current["tick"]))
            else:
                assert abs(dx) < 0.001, (scenario, current)
        assert moving_ticks == list(range(3, 13)), (scenario, moving_ticks)
        assert abs(float(idle["x"]) - float(recoil[-1]["x"])) < 0.001
        contact_sheet([*unique.values(), idle], f"inspect-{scenario}.png")
        # Adjacent displayed d5 / idle renders retain the true transition.
        contact_sheet([recoil[-1], idle], f"transition-{scenario}.png")
        for speed in [1, 4]:
            results["gifs"].append(save_gif(scenario, selected, speed))
        contact_sheet([*unique.values(), idle], f"inspect-gif-{scenario}.png", OUT / f"{scenario}-1x.gif")
        shutil.copyfile(source(recoil[0]), OUT / f"impact-{scenario}.png")
        results["scenarios"][scenario] = {
            "deflect_ticks": sorted({int(row["tick"]) for row in recoil}),
            "drawings": list(unique), "first_deflect": recoil[0], "last_deflect": recoil[-1], "first_idle": idle,
            "root_displacement_canvas_px": round(float(idle["x"]) - float(recoil[0]["x"]), 4),
            "root_displacement_art_px": round(displacement, 4),
            "root_by_drawing_art_px": {key: round(value, 4) for key, value in root_by_drawing.items()},
            "moving_ticks": moving_ticks, "d1_d4_d5_stationary": True,
            "feedback_frames": sum(int(row["fx_children"]) > 0 for row in recoil),
            "block_seen": any(row["enemy_clip"] == "block" for row in selected),
            "frozen_frames": sum(row["frozen"] == "true" for row in selected),
        }
    (OUT / "capture-verification.json").write_text(json.dumps(results, indent=2) + "\n", encoding="utf-8")
    size = sum(path.stat().st_size for path in OUT.rglob("*") if path.is_file())
    assert size < 40_000_000, size
    print(f"DEFLECT_EVIDENCE_PASS {len(results['gifs'])} GIFs; {size} bytes ({size / 1_000_000:.2f} MB); raw frames: {RAW}")


if __name__ == "__main__":
    main()
