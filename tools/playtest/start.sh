#!/usr/bin/env bash
# DEV ONLY: start a play-harness session (tools/playtest/play.gd) under xvfb, in the background.
# Usage: tools/playtest/start.sh <session dir> [speed]   Then: tools/playtest/send.sh <dir> <command>
set -uo pipefail
cd "$(dirname "$0")/../.."
D="$(realpath -m "$1")"; mkdir -p "$D"
# A fresh checkout has no class cache yet: play.gd names class_name globals, so import first.
[ -f .godot/global_script_class_cache.cfg ] || timeout 600 godot --headless --path . --import >/dev/null 2>&1; : > "$D/cmd.txt"; rm -f "$D/out.txt"
nohup timeout "${PLAY_TIMEOUT:-14400}" xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-method gl_compatibility \
  --resolution 1280x720 --path . -s tools/playtest/play.gd -- --dir="$D" --speed="${2:-4}" > "$D/godot.log" 2>&1 &
echo $! > "$D/pid"
for _ in $(seq 1 300); do
  if [ -f "$D/out.txt" ] && grep -q "harness up" "$D/out.txt"; then echo "up"; exit 0; fi
  sleep 0.2
done
echo "harness did not start"; tail -20 "$D/godot.log"; exit 1
