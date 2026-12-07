"""Check the deflect-only export against the current working-tree snapshot.

Before editing/exporting: python game/tests/compare_deflect_assets.py --snapshot
After exporting: python game/tests/compare_deflect_assets.py
Only an explicitly authorised d5 head correction permits --allow-d5-adjustment.
"""
import argparse
import hashlib
import json
from pathlib import Path

from compare_three_hit_assets import png_references, read

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "game/assets"
ELIAS = "characters/elias/"
MANIFEST = ELIAS + "manifest.json"
SOURCE = ROOT / "assets/characters/elias_final/source/final_combo"
BASELINE = ROOT / ".scratch/deflect-integration"
TARGET = ROOT / "production/qa/evidence/elias-deflect-2026-11-04/asset-comparison.json"


def hashes(folder):
    # Godot rewrites import sidecars when importing changed textures. All actual
    # asset files (not just PNGs) remain covered, including additions/deletions.
    return {p.relative_to(folder).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest()
            for p in sorted(folder.rglob("*")) if p.is_file() and p.suffix != ".import"}


def source_hashes():
    return {f"{subdir}/{name}": digest
            for subdir in ("composed", "deflect/composed")
            for name, digest in hashes(SOURCE / subdir).items()}


def changed_paths(before, after):
    return sorted(p for p in before.keys() | after.keys() if before.get(p) != after.get(p))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--snapshot", action="store_true")
    parser.add_argument("--allow-d5-adjustment", action="store_true")
    args = parser.parse_args()
    manifest = read(ASSETS / MANIFEST)
    current, sources = hashes(ASSETS), source_hashes()
    files = {"manifest-before.json": manifest, "assets-before.json": current,
             "composed-before.json": sources}
    if args.snapshot:
        BASELINE.mkdir(parents=True, exist_ok=True)
        for name in files:
            if (BASELINE / name).exists():
                raise SystemExit(f"Refusing to overwrite baseline: {BASELINE / name}")
        for name, data in files.items():
            with (BASELINE / name).open("x", encoding="utf-8") as output:
                json.dump(data, output, indent=2, ensure_ascii=False)
                output.write("\n")
        print(f"Saved current working-tree baseline: {len(current)} assets, {len(sources)} composed sources")
        return

    old = read(BASELINE / "manifest-before.json")
    before = read(BASELINE / "assets-before.json")
    source_before = read(BASELINE / "composed-before.json")
    allowed = {MANIFEST} | {ELIAS + p for version in (old, manifest)
                           for p in png_references(version["clips"]["deflect"])}
    changed = changed_paths(before, current)
    errors = [f"Unauthorised asset change: {p}" for p in changed if p not in allowed]
    for version in (old, manifest):
        version["clips"] = {k: v for k, v in version["clips"].items() if k != "deflect"}
    if old != manifest:
        errors.append("Manifest content outside deflect changed")
    source_changes = changed_paths(source_before, sources)
    for path in source_changes:
        if not (args.allow_d5_adjustment and path == "deflect/composed/d5.png"
                and path in source_before and path in sources):
            errors.append(f"Unauthorised composed source change: {path}")
    result = {"passed": not errors, "scope": "all game/assets files except generated .import sidecars",
              "unchanged_asset_files": sum(before.get(p) == digest for p, digest in current.items()),
              "changed_asset_files": changed,
              "unchanged_exported_pngs": sum(p.endswith(".png") and p not in changed for p in current),
              "changed_exported_pngs": [p for p in changed if p.endswith(".png")],
              "unchanged_composed_sources": sum(source_before.get(p) == digest for p, digest in sources.items()),
              "changed_composed_sources": source_changes,
              "d5_adjustment_allowed": args.allow_d5_adjustment, "errors": errors}
    TARGET.parent.mkdir(parents=True, exist_ok=True)
    TARGET.write_text(json.dumps(result, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(json.dumps(result, indent=2, ensure_ascii=False))
    raise SystemExit(bool(errors))


if __name__ == "__main__":
    main()
