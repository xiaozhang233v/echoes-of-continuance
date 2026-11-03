"""Mirror the Godot-ready exports from the repo's assets/ into the game project.

Godot only imports files under the project root (game/), while the character
pipelines export to assets/characters/**/godot. This script copies each export
folder verbatim (manifest.json, readme, sprites/, vfx/) and deletes files that
the export no longer has, so a re-export (e.g. Elias 88 px -> 120 px) is picked
up by running it again, then `godot --headless --path game --import`.

Usage:
    python game/tools/sync_character_art.py          # copy
    python game/tools/sync_character_art.py --check  # report drift, change nothing
"""
import argparse
import filecmp
import shutil
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
GAME = REPO / "game"
# source export folder -> res:// destination folder. Each source has a
# manifest.json; folders that do not exist yet (memory kit) are skipped.
MIRRORS = {
    "assets/characters/elias_final/godot": "assets/characters/elias",
    "assets/characters/enemies/hound/godot": "assets/characters/hound",
    "assets/characters/enemies/hound_variants/godot": "assets/characters/hound_variants",
    "assets/characters/enemies/bulwark/godot": "assets/characters/bulwark",
    "assets/characters/enemies/scout/godot": "assets/characters/scout",
    "assets/characters/enemies/arc/godot": "assets/characters/arc",
    "assets/characters/enemies/gun/godot": "assets/characters/gun",
    "assets/environment/kit_v1/present": "assets/environment/kit_v1/present",
    "assets/environment/kit_v1/memory": "assets/environment/kit_v1/memory",
}
COPIED = {".png", ".json", ".md"}


def wanted(source: Path) -> dict[str, Path]:
    return {p.relative_to(source).as_posix(): p for p in source.rglob("*") if p.is_file() and p.suffix in COPIED}


def existing(dest: Path) -> set[str]:
    if not dest.exists():
        return set()
    return {p.relative_to(dest).as_posix() for p in dest.rglob("*") if p.is_file() and p.suffix in COPIED}


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true", help="only report differences")
    args = parser.parse_args()
    drift = 0
    for src_rel, dst_rel in MIRRORS.items():
        source, dest = REPO / src_rel, GAME / dst_rel
        if not (source / "manifest.json").exists():
            print(f"not exported yet: {src_rel}/manifest.json")
            continue
        files = wanted(source)
        stale = existing(dest) - set(files)
        changed = [rel for rel, path in files.items() if not (dest / rel).exists() or not filecmp.cmp(path, dest / rel, shallow=False)]
        for rel in changed:
            print(f"{'differs' if args.check else 'copy'}: {dst_rel}/{rel}")
            if not args.check:
                (dest / rel).parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(files[rel], dest / rel)
        for rel in sorted(stale):
            print(f"{'stale' if args.check else 'remove'}: {dst_rel}/{rel}")
            if not args.check:
                (dest / rel).unlink()
                imported = dest / (rel + ".import")
                if imported.exists():
                    imported.unlink()
        drift += len(changed) + len(stale)
        print(f"{src_rel} -> game/{dst_rel}: {len(files)} files, {len(changed)} changed, {len(stale)} stale")
    if args.check:
        return 1 if drift else 0
    return 0


if __name__ == "__main__":
    sys.exit(main())
