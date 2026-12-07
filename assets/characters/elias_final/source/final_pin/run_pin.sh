#!/usr/bin/env bash
# Batch 1 (2026-10-27): Elias pinned / struggling / push-off row, 2 takes, painted like v2_stowed (pixelated later by build_all.py).
# Uses the ChatGPT quota of whoever is logged in to codex. Run from this folder: bash run_pin.sh
set -u
R="${SPRITE_GEN_ROOT:-$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../../../.." && pwd)/output/tools/sprite-gen}"
SG="$R/.venv/Scripts/sprite-gen.exe"; [ -x "$SG" ] || SG="$R/.venv/Scripts/sprite-gen"; [ -x "$SG" ] || SG="$R/.venv/bin/sprite-gen"
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
D=rows
for n in 1 2; do
  "$SG" gen --provider codex --prompt-file "$D/prompts/pinned.txt" --ref "$D/base-source.png" --ref "$D/references/layout-guides/pinned.png" \
    --ref ../../design/identity/key_A_cut.png --out "$D/raw/pinned_c$n.png" --report "$D/raw/pinned_c$n.report.json" > "$D/raw/pinned_c$n.log" 2>&1 &
done
wait
for f in "$D"/raw/pinned_c*.log; do printf '%s: ' "$f"; grep -q '"report"' "$f" && echo ok || tail -2 "$f"; done
