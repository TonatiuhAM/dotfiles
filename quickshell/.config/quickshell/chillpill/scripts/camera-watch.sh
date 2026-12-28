#!/usr/bin/env bash
# Prints 1 when some program starts using a camera and 0 when none does. Sleeps until a camera
# is opened, closed, plugged in or removed.
#   CAMERAS: where they are, only changed to test this
set -u
shopt -s nullglob
pattern="${CAMERAS:-/dev/video*}"
last=""
# goes away with this script, also when the shell kills it
watch() { setpriv --pdeathsig TERM inotifywait -qq "$@" 2>/dev/null; }

while :; do
  cameras=($pattern)
  now=0
  # what only looks at the camera for an instant (a program listing them) doesn't count
  if ((${#cameras[@]})) && fuser -s "${cameras[@]}" 2>/dev/null; then
    sleep 0.7
    fuser -s "${cameras[@]}" 2>/dev/null && now=1
  fi
  [[ "$now" != "$last" ]] && { echo "$now"; last="$now"; }

  if ! command -v inotifywait >/dev/null; then sleep 3
  elif ((${#cameras[@]})); then watch -t 10 -e open -e close "${cameras[@]}"; [[ $? -eq 1 ]] && sleep 1
  else watch -t 60 -e create "$(dirname "$pattern")"; [[ $? -eq 1 ]] && sleep 1
  fi
done
