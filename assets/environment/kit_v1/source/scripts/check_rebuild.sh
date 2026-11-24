#!/usr/bin/env bash
# Rebuild the whole kit from raw/ + picks/ into a temp dir (no snap cache) and compare every output file's
# hash with the kit in the repo. Prints the differing files; exit 1 if any differ or are missing.
# usage: scripts/check_rebuild.sh          (run from kit_v1/source)
set -u
cd "$(dirname "$0")/.."
PY="${SPRITE_GEN_HOME:-C:/Users/jstzl/.claude/skills/sprite-gen}/.venv/Scripts/python"
TMP="$(mktemp -d)"
unset KIT_SNAP_CACHE
export PYTHONIOENCODING=utf-8
"$PY" -W ignore scripts/build_kit.py --out "$TMP" > "$TMP/build.log" 2>&1 || { tail -5 "$TMP/build.log"; exit 1; }
cd ..
bad=0; n=0
for f in present/* memory/* previews/* readme_zh_cn.md; do
  [ -f "$f" ] || continue
  case "$f" in previews/.gdignore) continue;; esac
  n=$((n + 1))
  if [ ! -f "$TMP/$f" ]; then echo "missing in rebuild: $f"; bad=1; continue; fi
  if ! cmp -s "$f" "$TMP/$f"; then echo "differs: $f"; bad=1; fi
done
for f in "$TMP"/present/* "$TMP"/memory/* "$TMP"/previews/*; do
  r="${f#$TMP/}"; [ -f "$r" ] || { echo "not in kit: $r"; bad=1; }
done
echo "compared $n files: $([ $bad -eq 0 ] && echo byte-identical || echo DIFFERENCES)"
rm -rf "$TMP"
exit $bad
