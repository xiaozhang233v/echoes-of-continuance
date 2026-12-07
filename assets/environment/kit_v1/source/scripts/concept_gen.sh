#!/usr/bin/env bash
# Generate Memory concept frames through sprite-gen's codex route (uses the lead's ChatGPT quota).
#
# usage: scripts/concept_gen.sh JOBS_FILE [PARALLEL]      (run from kit_v1/source)
# Each non-comment line of JOBS_FILE is   name|prompt1,prompt2,...|ref1,ref2,...
#   name     concept/raw/<name>.png is written (plus .report.json, .log)
#   prompts  files in concept/prompts/, concatenated in order into one prompt
#   refs     reference images, image 1 first (the Present capture of that spot)
# Unlike gen.sh there is no Elias ruler and no transparency: a concept frame is a
# whole opaque scene. An existing concept/raw/<name>.png is never overwritten.
set -u
cd "$(dirname "$0")/.."
R="${SPRITE_GEN_HOME:-C:/Users/<user>/.claude/skills/sprite-gen}"; SG="$R/.venv/Scripts/sprite-gen"
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
JOBS="$1"; PAR="${2:-3}"
mkdir -p concept/raw concept/prompts/assembled
run() {
  local name="$1" prompts="$2" refs="$3" pf="concept/prompts/assembled/$1.txt" args=()
  : > "$pf"
  IFS=',' read -ra P <<< "$prompts"; for p in "${P[@]}"; do cat "concept/prompts/$p" >> "$pf"; done
  IFS=',' read -ra F <<< "$refs"; for f in "${F[@]}"; do [ -n "$f" ] && args+=(--ref "$f"); done
  "$SG" gen --provider codex --prompt-file "$pf" "${args[@]}" \
    --out "concept/raw/$name.png" --report "concept/raw/$name.report.json" > "concept/raw/$name.log" 2>&1
  if [ -f "concept/raw/$name.png" ]; then echo "$name: ok"; else echo "$name: FAILED"; tail -3 "concept/raw/$name.log"; fi
}
n=0
while IFS='|' read -r name prompts refs; do
  name="${name%$'\r'}"; prompts="${prompts%$'\r'}"; refs="${refs%$'\r'}"
  case "$name" in ''|'#'*) continue;; esac
  [ -f "concept/raw/$name.png" ] && { echo "$name: exists, skipped"; continue; }
  run "$name" "$prompts" "$refs" &
  n=$((n + 1)); [ $((n % PAR)) -eq 0 ] && wait
done < "$JOBS"
wait
