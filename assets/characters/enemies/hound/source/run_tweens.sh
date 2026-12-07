#!/usr/bin/env bash
# Generates the 5 hound in-betweens (2 candidates each) through sprite-gen / codex into raw/.
# Uses the ChatGPT quota of whoever is logged in to codex. Run from this folder: bash run_tweens.sh
set -u
R="${SPRITE_GEN_ROOT:-C:/Users/<user>/.claude/skills/sprite-gen}"
SG="$R/.venv/Scripts/sprite-gen"; [ -x "$SG" ] || SG="$R/.venv/bin/sprite-gen"
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
g() { # name refA refB
  for n in 1 2; do
    "$SG" gen --provider codex --prompt-file "prompts/4_tween_$1.txt" --ref "refs/ref_key_$2_x15.png" --ref "refs/ref_key_$3_x15.png" \
      --direction side --facing left --transparent --chroma-key green --out "raw/tw_$1_$n.png" --report "raw/tw_$1_$n.report.json" > "raw/tw_$1_$n.log" 2>&1 &
  done
}
g idle_windup idle windup
g launch windup pounce
g touchdown pounce whiff
g rise1 whiff idle
g rise2 whiff idle
wait
for f in raw/tw_*.log; do printf '%s: ' "$f"; grep -q '"report"' "$f" && echo ok || tail -2 "$f"; done
