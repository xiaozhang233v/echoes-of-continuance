#!/usr/bin/env bash
# Generate environment pieces through sprite-gen's codex route (uses the lead's ChatGPT quota).
#
# usage: scripts/gen.sh JOBS_FILE [PARALLEL]      (run from kit_v1/source)
# Each non-comment line of JOBS_FILE is   name|prompt1,prompt2,...|ref1,ref2,...
#   name     raw/<name>.png is written (plus .png.raw.png, .report.json, .log)
#   prompts  files in prompts/, concatenated in order into one prompt
#   refs     images after the Elias ruler (refs/ref_elias120_x3.png is always image 1); may be empty
# An existing raw/<name>.png is never overwritten: delete it first to regenerate.
set -u
cd "$(dirname "$0")/.."
R="${SPRITE_GEN_HOME:-C:/Users/<user>/.claude/skills/sprite-gen}"; SG="$R/.venv/Scripts/sprite-gen"
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
JOBS="$1"; PAR="${2:-6}"
mkdir -p raw prompts/assembled
run() {
  local name="$1" prompts="$2" refs="$3" pf="prompts/assembled/$1.txt" args=()
  : > "$pf"
  IFS=',' read -ra P <<< "$prompts"; for p in "${P[@]}"; do cat "prompts/$p" >> "$pf"; done
  args+=(--ref refs/ref_elias120_x3.png)
  IFS=',' read -ra F <<< "$refs"; for f in "${F[@]}"; do [ -n "$f" ] && args+=(--ref "$f"); done
  "$SG" gen --provider codex --prompt-file "$pf" "${args[@]}" --transparent --chroma-key magenta \
    --out "raw/$name.png" --report "raw/$name.report.json" > "raw/$name.log" 2>&1
  if grep -q '"report"' "raw/$name.log" || [ -f "raw/$name.report.json" ]; then echo "$name: ok"; else echo "$name: FAILED"; tail -3 "raw/$name.log"; fi
}
n=0
while IFS='|' read -r name prompts refs; do
  case "$name" in ''|'#'*) continue;; esac
  [ -f "raw/$name.png" ] && { echo "$name: exists, skipped"; continue; }
  run "$name" "$prompts" "$refs" &
  n=$((n + 1)); [ $((n % PAR)) -eq 0 ] && wait
done < "$JOBS"
wait
