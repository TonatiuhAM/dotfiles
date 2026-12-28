#!/usr/bin/env bash

# ChillPill-Shell dependency check. Prints one JSON array, exits 0 no matter what

out=""
add() { # id label cat arch nix desc found [copy]
  [[ -n "$out" ]] && out+=","
  local c="${8:-$4}"
  out+="{\"id\":\"$1\",\"label\":\"$2\",\"cat\":\"$3\",\"arch\":\"$4\",\"nix\":\"$5\",\"desc\":\"$6\",\"found\":$7,\"copyCmd\":\"$c\"}"
}
bin()  { command -v "$1" >/dev/null 2>&1; }
pkg()  { pkg-config --exists "$1" 2>/dev/null; }
font() { [[ "$(fc-match -f '%{family}' "$1" 2>/dev/null)" == *"$1"* ]]; }
qtimg() { pkg "$1" || [[ -e /usr/lib/qt6/plugins/imageformats/libqwebp.so || -e /usr/lib64/qt6/plugins/imageformats/libqwebp.so ]]; }
holpy() {
  local s="$(cd "$(dirname "$0")" && pwd)/calendar_events.py"
  local p="$(head -1 "$s" 2>/dev/null | sed 's/^#!//')"
  [[ -z "$p" ]] && p="$(command -v python3)"
  [[ -n "$p" ]] && "$p" -c "import holidays" 2>/dev/null
}

add cliphist cliphist required cliphist cliphist "Clipboard history backend"                    $(bin cliphist && echo true || echo false)
add inotifywait inotify-tools required inotify-tools inotify-tools "File watcher" $(bin inotifywait && echo true || echo false)
add brightnessctl brightnessctl required brightnessctl brightnessctl "Backlight control"        $(bin brightnessctl && echo true || echo false)
add wl-copy wl-clipboard required wl-clipboard wl-clipboard "Wayland clipboard (wl-clipboard)"   $(bin wl-copy && echo true || echo false)
add grim grim optional grim grim "Screenshots" $(bin grim && echo true || echo false)
add slurp slurp optional slurp slurp "Picking the area of a screenshot" $(bin slurp && echo true || echo false)
add magick imagemagick optional imagemagick imagemagick "Blur tool of the screenshot editor" $(bin magick && echo true || echo false)
add hyprpicker hyprpicker optional hyprpicker hyprpicker "Color picker" $(bin hyprpicker && echo true || echo false)
add fuser psmisc optional psmisc psmisc "Camera in use notice" $(bin fuser && echo true || echo false)
add pw-cli pipewire required pipewire pipewire "PipeWire audio server"                          $(bin pw-cli && echo true || echo false)
add blueman-applet blueman required blueman blueman "Bluetooth manager"                         $(bin blueman-applet && echo true || echo false)
add Qt6Multimedia qt6-multimedia required qt6-multimedia qt6-multimedia "Qt multimedia library" $( (pkg Qt6Multimedia || [[ -d /usr/lib/qt6/qml/QtMultimedia || -d /usr/lib64/qt6/qml/QtMultimedia ]]) && echo true || echo false)

add "SFMono Nerd Font" "SFMono Nerd Font" optional "SFMono Nerd Font (manual)" "sfmono-nerd-font" "Text and nerd icon font" $(font "SFMono Nerd Font" && echo true || echo false)
add Qt6ImageFormats qt6-imageformats optional qt6-imageformats qt6-imageformats "Extra image formats preview (e.g. WebP)" $(qtimg Qt6ImageFormats && echo true || echo false)
add holidays holidays optional holidays python3-holidays "Calendar event dates (Python / PIP package)"   $(holpy && echo true || echo false) "sudo python3 -m pip uninstall holidays -y --break-system-packages"
add cava cava optional cava cava "Audio visualizer"                                             $(bin cava && echo true || echo false)
add awww awww optional awww awww "Wallpaper backend"                                              $(bin awww && echo true || echo false)
add matugen matugen optional matugen matugen "Colors from the wallpaper" $(bin matugen && echo true || echo false)

add quickshell quickshell runtime quickshell quickshell "Quickshell runtime (qs)"               $(bin qs && echo true || echo false)
add chillpill chillpill-shell runtime chillpill-shell chillpill-shell "Main shell process"       $(pgrep -f "qs -p .*chillpill/?$" >/dev/null 2>&1 && echo true || echo false)

echo "[$out]"
