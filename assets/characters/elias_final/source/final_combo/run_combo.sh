#!/usr/bin/env bash
# 2026-11-04: Elias three-hit attack rows (docs/superpowers/specs/2026-11-04-elias-three-hit-attack-design.md).
# Uses the ChatGPT quota of whoever is logged in to codex.
# Run from this folder: bash run_combo.sh <state> <take...>   e.g. bash run_combo.sh combo_a 1 2
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
R="${SPRITE_GEN_ROOT:-$HERE/../../../../../output/tools/sprite-gen}"
SG="$R/.venv/Scripts/sprite-gen"; [ -x "$SG" ] || SG="$R/.venv/bin/sprite-gen"
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
D=rows; S="$1"; shift
EXTRA=()
[ "$S" = combo_t ] && EXTRA=(--ref first_pass_c/combo_c_c2.png)   # the overhead chop this transition must land on
[ "$S" = combo_a ] && EXTRA=(--ref fifth_pass/combo_a_c1.png)      # motion path and the wrapped-left end pose
[ "$S" = combo_b ] && EXTRA=(--ref fifth_pass/combo_b_c1.png)      # motion path through the front
for n in "$@"; do
  "$SG" gen --provider codex --prompt-file "$D/prompts/$S.txt" --ref "$D/base-source.png" --ref "$D/references/layout-guides/$S.png" \
    --ref ../../design/identity/key_A_cut.png --ref ../../design/keys/S2_arc_cutter.png \
    --out "$D/raw/${S}_c$n.png" --report "$D/raw/${S}_c$n.report.json" < /dev/null > "$D/raw/${S}_c$n.log" 2>&1 &
done
wait
for f in "$D"/raw/"$S"_c*.log; do printf '%s: ' "$f"; grep -q '"report"' "$f" && echo ok || tail -2 "$f"; done
