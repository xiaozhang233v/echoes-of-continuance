#!/usr/bin/env bash
# Generates the hound run/hurt/death rows (sprite-gen gen-set) and the explosion effect row (gen).
# Uses the ChatGPT quota of whoever is logged in to codex. Run from this folder: bash run_rows.sh
set -u
R="${SPRITE_GEN_ROOT:-C:/Users/<user>/.claude/skills/sprite-gen}"
SG="$R/.venv/Scripts/sprite-gen"; [ -x "$SG" ] || SG="$R/.venv/bin/sprite-gen"
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
"$SG" gen-set --run-dir rows --provider codex > rows/gen-set.log 2>&1 &
"$SG" gen --provider codex --prompt-file fx_rows/prompts/explode.txt \
  --ref fx_rows/references/layout-guides/explode.png --ref refs/ref_key_idle_x15.png \
  --out fx_rows/raw/explode.png --report fx_rows/raw/explode.report.json > fx_rows/gen.log 2>&1 &
wait
tail -5 rows/gen-set.log; tail -3 fx_rows/gen.log
