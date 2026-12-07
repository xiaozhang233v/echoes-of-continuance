#!/usr/bin/env bash
# Rebuilds the Bulwark's Godot folder from rows/raw/ without generating anything: extract -> snap at the Bulwark idle's scale
# and colours -> clips, manifest, previews. Needs ../../hound_variants/source/out_cands/bulwark_1.png from rebuild_variants.sh
# at the same ELIAS_BH (the rows were drawn for the Elias-120 scale). Run from this folder: ELIAS_BH=120 bash rebuild_bulwark.sh
set -eu
R="${SPRITE_GEN_ROOT:-C:/Users/<user>/.claude/skills/sprite-gen}"
PY="$R/.venv/Scripts/python"; [ -x "$PY" ] || PY="$R/.venv/bin/python"
SG="$R/.venv/Scripts/sprite-gen"; [ -x "$SG" ] || SG="$R/.venv/bin/sprite-gen"
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1 PYTHONWARNINGS=ignore
IDLE=../../hound_variants/source/out_cands/bulwark_1.png
"$SG" extract --run-dir rows > /dev/null
for st in walk turn attack damage; do
  "$PY" ../../hound/source/process_rows.py rows $st "$IDLE" out_rows --palette-from "$IDLE"
done
"$PY" build_bulwark.py "$IDLE" out_rows ../../hound/godot ../godot ../design/previews
