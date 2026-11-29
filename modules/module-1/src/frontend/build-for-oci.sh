#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$HERE"
export REACT_APP_API_URL="${1:-}"
bun install --frozen-lockfile
bun run build
python3 - <<'PYBUILD'
from pathlib import Path
import shutil
root=Path.cwd()
out=root.parent.parent/'resources/s3/production'
out.mkdir(parents=True,exist_ok=True)
for p in (root/'build').rglob('*'):
 if p.is_file():
  target=out/p.relative_to(root/'build');target.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(p,target)
print('Static build copied to module resources/s3/production')
PYBUILD
