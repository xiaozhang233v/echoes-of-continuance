"""Verify that the combo export changes only the five authorised clips.

Before exporting: python game/tests/compare_three_hit_assets.py --snapshot
After exporting:  python game/tests/compare_three_hit_assets.py
"""
import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "game/assets/characters/elias"
SOURCE = ROOT / "assets/characters/elias_final/source/final_combo/composed"
BASELINE = ROOT / ".scratch/combo-integration"
ALLOWED = {"attack_1", "attack_2", "attack_3", "idle_armed", "stow"}


def read(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def hashes(folder):
    return {p.relative_to(folder).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest()
            for p in sorted(folder.rglob("*.png"))}


def png_references(value):
    if isinstance(value, dict):
        return set().union(*(png_references(v) for v in value.values()))
    if isinstance(value, list):
        return set().union(*(png_references(v) for v in value))
    return {value} if isinstance(value, str) and value.endswith(".png") else set()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--snapshot", action="store_true")
    args = parser.parse_args()
    manifest = read(ASSETS / "manifest.json")
    current = hashes(ASSETS)
    if args.snapshot:
        BASELINE.mkdir(parents=True, exist_ok=True)
        for name, data in [("manifest-before.json", manifest), ("png-before.json", current),
                           ("composed-before.json", hashes(SOURCE))]:
            path = BASELINE / name
            if path.exists():
                raise SystemExit(f"Refusing to overwrite baseline: {path}")
            path.write_text(json.dumps(data, indent=2, ensure_ascii=False), encoding="utf-8")
        print("Saved manifest, exported PNG and composed-source baselines")
        return

    old = read(BASELINE / "manifest-before.json")
    before = read(BASELINE / "png-before.json")
    # Accept the PowerShell snapshot captured before the first implementation edit.
    if isinstance(before, list):
        before = {item["path"]: item["sha256"] for item in before}
    permitted_files = set()
    for clip in ALLOWED:
        permitted_files |= png_references(old["clips"][clip])
        permitted_files |= png_references(manifest["clips"][clip])
    changed = sorted(path for path in before.keys() | current.keys()
                     if before.get(path) != current.get(path))
    errors = []
    for path in changed:
        if path not in permitted_files:
            errors.append(f"Unauthorised PNG change: {path}")
    for version in (old, manifest):
        version["clips"] = {k: v for k, v in version["clips"].items() if k not in ALLOWED}
    if old != manifest:
        errors.append("Manifest content outside the five authorised clips changed")
    source_baseline = BASELINE / "composed-before.json"
    if not source_baseline.exists():
        errors.append("Missing composed source baseline")
    elif read(source_baseline) != hashes(SOURCE):
        errors.append("The approved composed PNG sources changed")
    result = {"passed": not errors, "unchanged_exported_pngs": len(current) - len(changed),
              "changed_exported_pngs": changed, "unchanged_composed_pngs": len(hashes(SOURCE)),
              "errors": errors}
    target = ROOT / "production/qa/evidence/elias-three-hit-2026-11-04/asset-comparison.json"
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(json.dumps(result, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(json.dumps(result, indent=2, ensure_ascii=False))
    raise SystemExit(bool(errors))


if __name__ == "__main__":
    main()
