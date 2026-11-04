#!/usr/bin/env bash
# 2026-11-04: Elias attack rows redrawn without the tool, so one fixed tool sprite can be placed on them.
# Run from this folder: bash run_body.sh <row: a|b|t|c> <take...>
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
R="${SPRITE_GEN_ROOT:-$HERE/../../../../../output/tools/sprite-gen}"
SG="$R/.venv/Scripts/sprite-gen"; [ -x "$SG" ] || SG="$R/.venv/bin/sprite-gen"
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
D=body; L="$1"; S="combo_${L}_body"; shift
for n in "$@"; do
  "$SG" gen --provider codex --prompt-file "$D/prompts/$S.txt" --ref "picks/combo_$L.png" --ref "$D/references/layout-guides/$S.png" \
    --ref ../../design/identity/S1_idle_cut.png \
    --out "$D/raw/${S}_c$n.png" --report "$D/raw/${S}_c$n.report.json" < /dev/null > "$D/raw/${S}_c$n.log" 2>&1 &
done
wait
for f in "$D"/raw/"$S"_c*.log; do printf '%s: ' "$f"; grep -q '"report"' "$f" && echo ok || tail -2 "$f"; done
