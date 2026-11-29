#!/usr/bin/env bash
# DEV ONLY: send one command to a play-harness session and print its output.
# Usage: tools/playtest/send.sh <session dir> <command...>   (PLAY_WAIT: seconds to wait, default 300)
set -uo pipefail
D="$1"; shift
id="$(date +%s%N)"
printf '%s\t%s\n' "$id" "$*" >> "$D/cmd.txt"
for _ in $(seq 1 $(( ${PLAY_WAIT:-300} * 10 ))); do
  if grep -q "^## done $id\$" "$D/out.txt" 2>/dev/null; then
    sed -n "/^## begin $id\$/,/^## done $id\$/p" "$D/out.txt" | sed '1d;$d'
    n=$(grep -cE "SCRIPT ERROR|Parse Error" "$D/godot.log")
    if [ "$n" -gt "$(cat "$D/errs" 2>/dev/null || echo 0)" ]; then
      echo "!! new script errors in godot.log:"; grep -A3 -E "SCRIPT ERROR|Parse Error" "$D/godot.log" | tail -8
    fi
    echo "$n" > "$D/errs"
    exit 0
  fi
  sleep 0.1
done
echo "(timed out waiting for the game: still busy?)"; tail -5 "$D/godot.log"; exit 1
