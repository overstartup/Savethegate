#!/bin/sh
# The bot plays levels with all four heroes, faster than real time: tools/balance.sh GODOT "0 1 2" [extra options]
# armory grows with the level like a normal player's: one step in every stat per two levels.
cd "$(dirname "$0")/.."; G="$1"; LEVELS="$2"; shift 2
for l in $LEVELS; do for h in 0 1 2 3; do
  printf 'L%s hero %s: ' $((l + 1)) $h
  timeout 170 "$G" --headless --fixed-fps 30 --path . -- --bot --level=$l --hero=$h --coins=150 --armory=$((l / 2)) "$@" 2>&1 | grep -E "RESULT|SCRIPT ERROR" | sort | uniq -c | cut -c1-120 | tr '\n' ' '; echo
done; done
