#!/usr/bin/env bash
# Screenshots and the color picker. The result always goes to the clipboard from here, with or
# without ChillPill running; the shell only finds out through a file it watches (Captures.qml)
# and shows it.
#
#   capture.sh region        pick an area: copied, and kept for a while to edit it
#   capture.sh color         pick a color from the screen: its hex is copied
#   capture.sh copy FILE     copy an image
#   capture.sh save FILE     keep it in Pictures/Capturas and print where
#   capture.sh blur FILE TO  the same image too blurred to be read, for the editor
set -u

run="${XDG_RUNTIME_DIR:-/tmp}/chillpill"
shots="$run/captures"
mkdir -p "$shots" && chmod 700 "$run"

# one line of JSON, written in place: the shell watches this very file
tell() { printf '{"id":"%s",%s}\n' "$(date +%s%N)" "$1" > "$run/event"; }

case "${1:-}" in
region)
  pgrep -x slurp >/dev/null && exit 0 # already picking
  area="$(slurp)" || exit 0
  file="$shots/captura-$(date +%Y-%m-%d_%H-%M-%S-%3N).png"
  grim -g "$area" "$file" || exit 1
  wl-copy --type image/png < "$file"
  size="${area##* }"
  tell "\"type\":\"capture\",\"path\":\"$file\",\"width\":${size%x*},\"height\":${size#*x}"
  # only the last ones; they live in memory and go away with the session
  find "$shots" -maxdepth 1 -name 'captura-*.png' -printf '%T@ %p\n' | sort -rn | tail -n +6 | cut -d' ' -f2- |
    while IFS= read -r old; do rm -f -- "$old"; done
  ;;
color)
  pgrep -x hyprpicker >/dev/null && exit 0
  color="$(hyprpicker --no-fancy --format=hex 2>/dev/null | grep -oE '#[0-9A-Fa-f]{6}' | tail -1)"
  [[ -n "$color" ]] || exit 0
  printf '%s' "$color" | wl-copy --type text/plain
  tell "\"type\":\"color\",\"color\":\"$color\""
  ;;
copy)
  wl-copy --type image/png < "$2"
  ;;
blur)
  # shrunk first: what is lost there can't be recovered
  size="$(magick identify -format '%wx%h' "$2")" || exit 1
  magick "$2" -scale 5% -blur 0x1.2 -resize "$size!" "$3"
  ;;
save)
  dir="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/Capturas"
  mkdir -p "$dir"
  to="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"
  [[ -e "$to" ]] && to="${to%.png}-$RANDOM.png"
  cp -- "$2" "$to" && printf '%s\n' "$to"
  ;;
*)
  echo "uso: capture.sh region|color|copy ARCHIVO|save ARCHIVO|blur ARCHIVO DESTINO" >&2
  exit 2
  ;;
esac
