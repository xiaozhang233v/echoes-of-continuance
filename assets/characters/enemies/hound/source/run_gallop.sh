#!/usr/bin/env bash
# Regenerates the hound run row with the gallop stick-figure guide as an extra motion reference (2 takes).
# Uses the ChatGPT quota of whoever is logged in to codex. Run from this folder: bash run_gallop.sh
set -u
R="${SPRITE_GEN_ROOT:-C:/Users/<user>/.claude/skills/sprite-gen}"
SG="$R/.venv/Scripts/sprite-gen"; [ -x "$SG" ] || SG="$R/.venv/bin/sprite-gen"
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
for n in 1 2; do
  "$SG" gen --provider codex --prompt-file rows/prompts/run_pose.txt \
    --ref rows/base-source.png --ref rows/references/layout-guides/run.png --ref rows/references/gallop_pose_guide.png \
    --out "rows/raw/run_b$n.png" --report "rows/raw/run_b$n.report.json" > "rows/raw/run_b$n.log" 2>&1 &
done
wait
for n in 1 2; do printf 'run_b%s: ' $n; grep -q '"report"' "rows/raw/run_b$n.log" && echo ok || tail -2 "rows/raw/run_b$n.log"; done
