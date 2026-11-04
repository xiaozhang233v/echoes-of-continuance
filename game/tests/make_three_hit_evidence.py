"""Package existing real-window PNG frames; never redraw the character."""
import csv
import json
import shutil
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "production/qa/evidence/elias-three-hit-2026-11-04"
GIF_CROP = (320, 340, 960, 640)


def save_gif(name, rows, speed):
    frames = [Image.open(OUT / "frames" / name / f"{int(row['frame']):03}.png").convert("RGB").crop(GIF_CROP)
              for row in rows]
    # GIF delays are multiples of 10 ms. Cumulative rounding preserves the
    # captured 60 Hz duration instead of rounding every frame up to 20 ms.
    duration = [round((i + 1) * 100 / 60 * speed) * 10 - round(i * 100 / 60 * speed) * 10
                for i in range(len(frames))]
    path = OUT / f"{name}-{'1x' if speed == 1 else '4x-slow'}.gif"
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=duration,
                   loop=0, optimize=False, disposal=2)
    with Image.open(path) as gif:
        assert gif.n_frames > 1
        assert gif.size == (640, 300)
        total = 0
        for i in range(gif.n_frames):
            gif.seek(i)
            total += gif.info["duration"]
        assert abs(total - len(rows) * 1000 / 60 * speed) <= 10
    return {"file": path.name, "rendered_frames": len(rows), "duration_ms": total,
            "source": f"frames/{name}/NNN.png", "source_size": [1280, 720],
            "crop": list(GIF_CROP), "scaled": False}


def copy_frame(row, target):
    source = OUT / "frames" / row["scenario"] / f"{int(row['frame']):03}.png"
    shutil.copyfile(source, OUT / target)


def contact_sheet(rows, name):
    columns = 4
    w, h = 440, 268
    sheet = Image.new("RGB", (columns * w, ((len(rows) + columns - 1) // columns) * h), "#172332")
    draw = ImageDraw.Draw(sheet)
    for i, row in enumerate(rows):
        path = OUT / "frames" / row["scenario"] / f"{int(row['frame']):03}.png"
        with Image.open(path) as frame:
            crop = frame.crop((420, 365, 860, 605))
        x, y = (i % columns) * w, (i // columns) * h
        sheet.paste(crop, (x, y + 28))
        draw.text((x + 6, y + 6), f"{row['scenario']} f{row['frame']} {row['drawing']} t{row['tick']}", fill="white")
    sheet.save(OUT / name)


def main():
    with (OUT / "samples.csv").open(encoding="utf-8", newline="") as file:
        rows = list(csv.DictReader(file))
    results = []
    for scenario in ["combo-right", "combo-left", "duel"]:
        selected = [row for row in rows if row["scenario"] == scenario]
        results.append(save_gif(scenario, selected, 1))
        if scenario != "duel":
            results.append(save_gif(scenario, selected, 4))
        unique = {}
        for row in selected:
            unique.setdefault((row["clip"], row["drawing"]), row)
        contact_sheet(list(unique.values()), f"inspect-{scenario}.png")
        for step in range(1, 4):
            if scenario == "duel":
                hit = next(row for previous, row in zip(selected, selected[1:])
                           if row["step"] == str(step)
                           and int(row["enemy_health"]) < int(previous["enemy_health"]))
            else:
                hit = next(row for row in selected if row["step"] == str(step) and row["active"] == "true")
            copy_frame(hit, f"{scenario}-hit-{step}.png")
    for count in [1, 2]:
        selected = [row for row in rows if row["scenario"] == f"return-{count}"]
        recovery = []
        seen = set()
        for row in selected:
            if ((row["step"] == str(count) and float(row["attack_tick"]) >= (13 if count == 1 else 9))
                    or row["clip"] == "idle_armed"):
                if row["drawing"] not in seen:
                    recovery.append(row)
                    seen.add(row["drawing"])
                if row["clip"] == "idle_armed":
                    break
        for i, row in enumerate(recovery):
            copy_frame(row, f"return-{count}-{i:02}-{row['drawing']}.png")
        contact_sheet(recovery, f"inspect-return-{count}.png")
    (OUT / "gif-verification.json").write_text(json.dumps(results, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(results, indent=2))


if __name__ == "__main__":
    main()
