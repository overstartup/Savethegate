#!/bin/sh
# Sculpts and finishes models: tools/make.sh stage1|helpers TEMP_FOLDER [name ...]
cd "$(dirname "$0")"; SET="$1"; T="$2/$1"; shift 2; mkdir -p "$T/clay" "$T/pics" "../assets/$SET"
python "$SET.py" "$T/clay" "$@" || exit 1
[ $# = 0 ] && set -- $(ls "$T/clay" | sed 's/\.npz//')
"${BLENDER:-C:/ov371/tools/blender/blender-5.3.1-windows-x64/blender.exe}" -b --factory-startup -P finish.py -- "$T/clay" "../assets/$SET" "$T/pics" "$@" 2>&1 | grep -E "DONE|Error"
