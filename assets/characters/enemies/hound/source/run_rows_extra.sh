#!/usr/bin/env bash
# Batch 1 (2026-10-27): the hound's prowl (WAIT) and pin/dormant rows, 2 takes each, drawn at the 65 px (Elias 120) scale.
# Uses the ChatGPT quota of whoever is logged in to codex. Run from this folder: bash run_rows_extra.sh
set -u
R="${SPRITE_GEN_ROOT:-C:/Users/<user>/.claude/skills/sprite-gen}"
SG="$R/.venv/Scripts/sprite-gen"; [ -x "$SG" ] || SG="$R/.venv/bin/sprite-gen"
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
D=rows_extra
g() { # state take [extra ref]
  "$SG" gen --provider codex --prompt-file "$D/prompts/$1.txt" --ref "$D/base-source.png" --ref "$D/references/layout-guides/$1.png" \
    ${3:+--ref "$3"} --out "$D/raw/$1_c$2.png" --report "$D/raw/$1_c$2.report.json" > "$D/raw/$1_c$2.log" 2>&1
}
for n in 1 2; do
  g prowl $n "$D/references/walk_guide_low.png" &
  g pin $n &
done
wait
for f in "$D"/raw/*_c*.log; do printf '%s: ' "$f"; grep -q '"report"' "$f" && echo ok || tail -2 "$f"; done
