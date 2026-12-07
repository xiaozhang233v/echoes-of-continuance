#!/usr/bin/env bash
# Regenerates the 48 px hound idle + three key poses (2 candidates each) through sprite-gen / codex.
# Uses the ChatGPT quota of whoever is logged in to codex. Outputs land in raw/ (overwrites k_*).
# Run from this folder: bash run_batch.sh
set -u
R="${SPRITE_GEN_ROOT:-C:/Users/<user>/.claude/skills/sprite-gen}"
SG="$R/.venv/Scripts/sprite-gen"; [ -x "$SG" ] || SG="$R/.venv/bin/sprite-gen"
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
CONCEPT=../../design/concepts/concept_hound_sheet_a2.png
g() { # prompt out ref1 ref2
  "$SG" gen --provider codex --prompt-file "prompts/$1" --ref "$3" --ref "$4" \
    --direction side --facing left --transparent --chroma-key green --out "raw/$2.png" --report "raw/$2.report.json" > "raw/$2.log" 2>&1
}
for n in 1 2; do
  g 3_idle_redraw_18px.txt k_idle_$n refs/ref_idle58_x15.png refs/ref_idle48_x18.png &
  g 3_key_windup.txt k_windup_$n refs/ref_idle48_x18.png "$CONCEPT" &
  g 3_key_pounce.txt k_pounce_$n refs/ref_idle48_x18.png "$CONCEPT" &
  g 3_key_whiff.txt k_whiff_$n refs/ref_idle48_x18.png "$CONCEPT" &
done
wait
for f in raw/k_*.log; do printf '%s: ' "$f"; grep -q '"report"' "$f" && echo ok || tail -2 "$f"; done
