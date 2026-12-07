#!/usr/bin/env bash
# Batch 1 (2026-10-27): the Bulwark's walk, turn, attack and damage rows, 2 takes each, drawn at the 89 px (Elias 120) scale.
# Uses the ChatGPT quota of whoever is logged in to codex. Run from this folder: bash run_rows.sh
set -u
R="${SPRITE_GEN_ROOT:-C:/Users/<user>/.claude/skills/sprite-gen}"
SG="$R/.venv/Scripts/sprite-gen"; [ -x "$SG" ] || SG="$R/.venv/bin/sprite-gen"
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
D=rows
g() { # state take [extra ref]
  "$SG" gen --provider codex --prompt-file "$D/prompts/$1.txt" --ref "$D/base-source.png" --ref "$D/references/layout-guides/$1.png" \
    ${3:+--ref "$3"} --out "$D/raw/$1_c$2.png" --report "$D/raw/$1_c$2.report.json" > "$D/raw/$1_c$2.log" 2>&1
}
for n in 1 2; do
  g walk $n "$D/references/walk_guide_level.png" &
  g turn $n &
  g attack $n &
  g damage $n &
done
wait
for f in "$D"/raw/*_c*.log; do printf '%s: ' "$f"; grep -q '"report"' "$f" && echo ok || tail -2 "$f"; done
