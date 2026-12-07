"""Local sprite-gen paths shared by the Elias source scripts."""
import os
from pathlib import Path

SPRITE_GEN_ROOT = Path(os.environ.get('SPRITE_GEN_ROOT') or
                       Path(__file__).resolve().parents[4] / 'output' / 'tools' / 'sprite-gen').expanduser().resolve()


def venv_executable(name):
    candidates = [SPRITE_GEN_ROOT / '.venv' / folder / executable
                  for folder, executable in (('Scripts', name + '.exe'), ('Scripts', name), ('bin', name))]
    for path in candidates:
        if path.is_file():
            return str(path)
    raise FileNotFoundError(f'{name} not found in {SPRITE_GEN_ROOT / ".venv"} (Scripts or bin)')
