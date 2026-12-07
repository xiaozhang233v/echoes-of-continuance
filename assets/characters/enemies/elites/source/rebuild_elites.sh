#!/usr/bin/env bash
# Rebuilds the humanoid-elite Godot folder from raw/ without generating anything. Run from this folder.
set -eu
R="${SPRITE_GEN_ROOT:-C:/Users/<user>/.claude/skills/sprite-gen}"
PY="$R/.venv/Scripts/python"; [ -x "$PY" ] || PY="$R/.venv/bin/python"
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1 PYTHONWARNINGS=ignore
"$PY" - <<'PYEOF'
import json, subprocess, sys
for v, p in json.load(open('elite_picks.json', encoding='utf-8'))['picks'].items():
    subprocess.run([sys.executable, 'process_elite.py', f"raw/{v}_{p['candidate']}.png", f"out_cands/{v}_{p['candidate']}.png", str(p['height_vs_elias'])], check=True)
PYEOF
"$PY" build_elites.py out_cands ../godot ../design/previews
