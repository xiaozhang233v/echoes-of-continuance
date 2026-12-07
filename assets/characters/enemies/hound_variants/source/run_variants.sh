#!/usr/bin/env bash
# Generates the 4 hound variant idles (2 candidates each), each drawn next to a copy of the base hound
# that serves as the scale reference. Uses the codex user's ChatGPT quota. Run from this folder.
set -u
R="${SPRITE_GEN_ROOT:-C:/Users/<user>/.claude/skills/sprite-gen}"
SG="$R/.venv/Scripts/sprite-gen"; [ -x "$SG" ] || SG="$R/.venv/bin/sprite-gen"
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
CONCEPT=../../design/concepts/concept_hound_variants_b2.png
for v in scout bulwark arc gun; do for n in 1 2; do
  "$SG" gen --provider codex --prompt-file "prompts/$v.txt" --ref refs/ref_hound_idle_x15.png --ref "$CONCEPT" \
    --transparent --chroma-key green --out "raw/${v}_$n.png" --report "raw/${v}_$n.report.json" > "raw/${v}_$n.log" 2>&1 &
done; done
wait
for f in raw/*.log; do printf '%s: ' "$f"; grep -q '"report"' "$f" && echo ok || tail -2 "$f"; done
