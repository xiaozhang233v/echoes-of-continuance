#!/usr/bin/env bash
# 2026-10-28: Elias shot-hit reaction rows (design/quick-specs/elias-shot-reaction-2026-10-28.md), painted like v2_stowed
# (pixelated later by build_all.py). Uses the ChatGPT quota of whoever is logged in to codex.
# Run from this folder: bash run_shot.sh <state> <take...>   e.g. bash run_shot.sh shot_hit 1 2
set -u
R="${SPRITE_GEN_ROOT:-$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../../../.." && pwd)/output/tools/sprite-gen}"
SG="$R/.venv/Scripts/sprite-gen.exe"; [ -x "$SG" ] || SG="$R/.venv/Scripts/sprite-gen"; [ -x "$SG" ] || SG="$R/.venv/bin/sprite-gen"
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
D=rows; S="$1"; shift
EXTRA=(--ref ../v2_stowed/raw/hurt.png)                       # the existing hurt drawings: state vocabulary
[ "$S" = shot_hit_air ] && EXTRA+=(--ref ../v2_stowed/raw/jump.png)   # airborne body and legs
for n in "$@"; do
  "$SG" gen --provider codex --prompt-file "$D/prompts/$S.txt" --ref "$D/base-source.png" --ref "$D/references/layout-guides/$S.png" \
    --ref ../../design/identity/key_A_cut.png "${EXTRA[@]}" --out "$D/raw/${S}_c$n.png" --report "$D/raw/${S}_c$n.report.json" > "$D/raw/${S}_c$n.log" 2>&1 &
done
wait
for f in "$D"/raw/"$S"_c*.log; do printf '%s: ' "$f"; grep -q '"report"' "$f" && echo ok || tail -2 "$f"; done
