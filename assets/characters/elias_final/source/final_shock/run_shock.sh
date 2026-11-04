#!/usr/bin/env bash
# 2026-10-28: Elias shocked reaction row (design/quick-specs/hound-interaction-pass-2026-10-28.md G1), painted like
# v2_stowed (pixelated later by build_all.py). Uses the ChatGPT quota of whoever is logged in to codex.
# Run from this folder: bash run_shock.sh <take...>   e.g. bash run_shock.sh 1 2
set -u
R="${SPRITE_GEN_ROOT:-$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../../../.." && pwd)/output/tools/sprite-gen}"
SG="$R/.venv/Scripts/sprite-gen.exe"; [ -x "$SG" ] || SG="$R/.venv/Scripts/sprite-gen"; [ -x "$SG" ] || SG="$R/.venv/bin/sprite-gen"
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
D=rows; S=shocked
# Optional extra motion reference: MOTION_REF=references/<file>.png (relative to rows/).
EXTRA=(); [ -n "${MOTION_REF:-}" ] && EXTRA=(--ref "$D/$MOTION_REF")
for n in "$@"; do
  # The existing hurt drawings are the state vocabulary; key A is the identity.
  "$SG" gen --provider codex --prompt-file "$D/prompts/$S.txt" --ref "$D/base-source.png" --ref "$D/references/layout-guides/$S.png" \
    --ref ../../design/identity/key_A_cut.png --ref ../v2_stowed/raw/hurt.png "${EXTRA[@]}" --out "$D/raw/${S}_c$n.png" --report "$D/raw/${S}_c$n.report.json" > "$D/raw/${S}_c$n.log" 2>&1 &
done
wait
for f in "$D"/raw/"$S"_c*.log; do printf '%s: ' "$f"; grep -q '"report"' "$f" && echo ok || tail -2 "$f"; done
