#!/usr/bin/env bash
# Wallpaper and the colors taken from it.
#   wallpaper.sh set <image>    put it, remember it and recolor the shell and Hyprland
#   wallpaper.sh colors [image] only the colors (the current wallpaper by default)
#   wallpaper.sh restore        at login: start the daemon with the last wallpaper
#   wallpaper.sh thumbs <dir>   make the switcher's thumbnails, printing "<image>\t<thumbnail>"
set -u

here=$(dirname "$(dirname "$(readlink -f "$0")")")
state=${XDG_STATE_HOME:-$HOME/.local/state}/chillpill
cache=${XDG_CACHE_HOME:-$HOME/.cache}/chillpill-shell/wallpaper-thumbs
last=$state/last_wallpaper
PATH=$PATH:$HOME/.local/share/cargo/bin:$HOME/.cargo/bin

current() { cat "$last" 2>/dev/null; }

daemon() {
  awww query >/dev/null 2>&1 && return
  setsid -f awww-daemon >/dev/null 2>&1
  for _ in $(seq 40); do awww query >/dev/null 2>&1 && return; sleep 0.05; done
  echo "awww-daemon didn't start" >&2
  return 1
}

colors() {
  # one at a time, and only for the wallpaper that stayed: they can be changed quickly
  exec 9>"$state/.colors.lock"
  flock 9
  [ "$1" = "$(current)" ] || return 0
  # same recipe as Noctalia's "m3-content": the most present color, kept close to the original
  matugen image "$1" -c "$here/share/matugen/config.toml" -t scheme-content -m dark --source-color-index 0 -q
}

thumb() {
  local out
  out=$cache/$(stat -c %Y "$1")-$(basename "$1").jpg
  if [ ! -s "$out" ]; then
    magick "$1[0]" -resize 800x450^ -gravity center -extent 800x450 -quality 88 "jpg:$out.$$" 2>/dev/null \
      && mv "$out.$$" "$out" || { rm -f "$out.$$"; out=$1; }
  fi
  printf '%s\t%s\n' "$1" "$out"
}

mkdir -p "$state" "$cache"
case ${1:-} in
  set)
    [ -r "${2:-}" ] || { echo "can't read: ${2:-}" >&2; exit 1; }
    printf %s "$2" > "$last"
    colors "$2" &
    # spreads out from the pill, at the top center
    daemon && awww img "$2" --transition-type grow --transition-pos 0.5,0.98 \
      --transition-duration 1.4 --transition-fps 120 --transition-bezier .3,0,.2,1
    wait ;;
  colors)
    img=${2:-$(current)}
    [ -r "$img" ] && colors "$img" ;;
  restore)
    daemon || exit 1
    img=$(current)
    [ -r "$img" ] && awww img "$img" --transition-type none ;;
  thumbs)
    shopt -s nullglob nocaseglob dotglob
    for img in "${2:?}"/*.{jpg,jpeg,png,webp}; do
      thumb "$img" &
      while [ "$(jobs -rp | wc -l)" -ge 6 ]; do wait -n; done
    done
    wait ;;
  *) sed -n '2,6s/^# \?//p' "$0"; exit 1 ;;
esac
