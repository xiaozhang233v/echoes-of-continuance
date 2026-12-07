#!/usr/bin/env bash
# Generates the 3 humanoid elite idles (2 candidates each), each drawn next to a copy of Elias that
# serves as the scale reference. Uses the codex user's ChatGPT quota. Run from this folder.
set -u
R="${SPRITE_GEN_ROOT:-C:/Users/<user>/.claude/skills/sprite-gen}"
SG="$R/.venv/Scripts/sprite-gen"; [ -x "$SG" ] || SG="$R/.venv/bin/sprite-gen"
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
CONCEPT=../../design/concepts/concept_elites_c2.png
for e in handler lineman orderly; do for n in 1 2; do
  "$SG" gen --provider codex --prompt-file "prompts/$e.txt" --ref refs/ref_elias_idle_x12.png --ref "$CONCEPT" \
    --transparent --chroma-key green --out "raw/${e}_$n.png" --report "raw/${e}_$n.report.json" > "raw/${e}_$n.log" 2>&1 &
done; done
wait
for f in raw/*.log; do printf '%s: ' "$f"; grep -q '"report"' "$f" && echo ok || tail -2 "$f"; done
