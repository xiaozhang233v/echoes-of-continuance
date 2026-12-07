#!/usr/bin/env bash
# Rebuilds the hound Godot folder from raw/ without generating anything:
# key poses -> palette fix -> chosen in-betweens -> run/hurt/death rows + explosion -> clips, manifest, previews.
# Run from this folder: bash rebuild_all.sh
# ELIAS_BH=120 bash rebuild_all.sh: the hound at Elias 120 (65 px, explosion 87 px wide) with the 2026-10-15 colours;
# unset it is the 2026-10-15 set (48 px against Elias 88). See enemy_scale.py.
set -eu
BH="${ELIAS_BH:-88}"
TARGET=$(( (48 * BH + 44) / 88 )); FX=$(( (64 * BH + 44) / 88 ))     # rounded 48 x BH/88 and 64 x BH/88
R="${SPRITE_GEN_ROOT:-C:/Users/<user>/.claude/skills/sprite-gen}"
PY="$R/.venv/Scripts/python"; [ -x "$PY" ] || PY="$R/.venv/bin/python"
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1 PYTHONWARNINGS=ignore
TARGET=$TARGET PALETTE_TARGET=48 "$PY" process_keys.py raw/k_idle_1.png raw/k_windup_1.png raw/k_pounce_1.png raw/k_whiff_1.png out
"$PY" fix_palette.py out out_fixed
mkdir -p out_tweens
"$PY" - <<'PYEOF'
import json, subprocess, sys
picks = json.load(open('tween_picks.json', encoding='utf-8'))['picks']
for name, p in picks.items():
    subprocess.run([sys.executable, 'process_tweens.py', f"raw/tw_{name}_{p['candidate']}.png",
                    f"out_fixed/enemy_hound_{p['key_a']}.png", f"out_fixed/enemy_hound_{p['key_b']}.png",
                    f"out_tweens/tw_{name}.png"], check=True)
PYEOF
SG="$R/.venv/Scripts/sprite-gen"; [ -x "$SG" ] || SG="$R/.venv/bin/sprite-gen"
"$SG" extract --run-dir rows > /dev/null
"$SG" extract --run-dir fx_rows > /dev/null
for st in run hurt death; do "$PY" process_rows.py rows $st out_fixed/enemy_hound_idle.png out_rows; done
"$PY" process_rows.py fx_rows explode out_fixed/enemy_hound_idle.png out_fx --fx $FX --fx-palette 64
EXTRA=""
if [ "$BH" != 88 ]; then     # 2026-10-27 interaction clips (prowl, pin, dormant, wake, stagger, shocked): Elias-120 scale only
  "$SG" extract --run-dir rows_extra > /dev/null
  for st in prowl pin; do "$PY" process_rows.py rows_extra $st out_fixed/enemy_hound_idle.png out_rows_extra; done
  EXTRA=out_rows_extra
fi
"$PY" build_clips.py out_fixed out_tweens ../godot ../design/previews out_rows out_fx $EXTRA
