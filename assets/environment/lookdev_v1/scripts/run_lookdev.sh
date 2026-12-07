#!/usr/bin/env bash
set -u
R="C:/Users/<user>/.claude/skills/sprite-gen"; SG="$R/.venv/Scripts/sprite-gen"
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
for p in wall floor props; do for n in 1 2; do
  "$SG" gen --provider codex --prompt-file prompts/$p.txt --ref refs/ref_elias120_x3.png --transparent --chroma-key magenta \
    --out raw/${p}_$n.png --report raw/${p}_$n.report.json > raw/${p}_$n.log 2>&1 &
done; done
for n in 1 2; do
  "$SG" gen --provider codex --prompt-file prompts/far.txt --out raw/far_$n.png --report raw/far_$n.report.json > raw/far_$n.log 2>&1 &
done
wait
for f in raw/*.log; do printf '%s: ' "$f"; grep -q '"report"' "$f" && echo ok || tail -2 "$f"; done
