#!/bin/sh
# sh tools/islands.sh WORK_FOLDER [stage ...]: renders the living islands (Blender) and lays each loop out on one sheet, assets/ui/map/N.webp:
# 32 pictures of 400 x 400, 8 in a row. scripts/isle.gd plays them. About 15 seconds a stage.
cd "$(dirname "$0")/.." || exit 1
work=$1; shift
mkdir -p "$work"
"${BLENDER:-C:/ov371/tools/blender/blender-5.3.1-windows-x64/blender.exe}" -b --factory-startup -P tools/islands.py -- "$work" 400 32 "$@" 2>&1 | grep -E "DONE|Error|File \""
python - "$work" "$@" <<'P'
import sys
from PIL import Image
work, *which = sys.argv[1:]
for i in map(int, which or range(12)):
    sheet = Image.new('RGBA', (3200, 1600))
    for f in range(32): sheet.paste(Image.open(f'{work}/{i}/{f:02}.png').convert('RGBA'), (f % 8 * 400, f // 8 * 400))
    sheet.save(f'assets/ui/map/{i}.webp', quality=92, method=6)
P
