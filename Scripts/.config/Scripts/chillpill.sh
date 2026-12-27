#!/usr/bin/env bash
# Toda la shell como un solo programa: ChillPill, el fondo y sus colores, el bloqueo
# (hypridle + hyprlock), el portapapeles y, mientras haga falta, Noctalia.
#
#   chillpill.sh start     arranca lo que no esté corriendo
#   chillpill.sh stop      lo cierra todo (el fondo se queda)
#   chillpill.sh restart   lo cierra y lo vuelve a arrancar
#   chillpill.sh status    qué corre y qué falta (solo mira)
#   chillpill.sh install   en una PC nueva: programas, enlaces de los dotfiles y primeros colores
set -u

dotfiles=$(dirname "$(dirname "$(dirname "$(dirname "$(readlink -f "$0")")")")")
config=${XDG_CONFIG_HOME:-$HOME/.config}
shell=$config/quickshell/chillpill
PATH=$PATH:$HOME/.local/share/cargo/bin:$HOME/.cargo/bin

# paquetes de stow que forman la shell
packages=(quickshell hypr awww matugen noctalia Scripts)
# comando:paquete de Fedora. Hyprland y compañía salen de copr sdegler/hyprland;
# quickshell, de errornointernet/quickshell
programs=(stow:stow qs:quickshell hyprctl:hyprland hyprlock:hyprlock hypridle:hypridle
  hyprsunset:hyprsunset noctalia:noctalia cliphist:cliphist wl-paste:wl-clipboard
  magick:ImageMagick python3:python3 cmake:cmake cargo:cargo)
awww_version=v0.12.1
matugen_version=4.2.0

have() { command -v "$1" >/dev/null 2>&1; }

# nombre -> cómo encontrarlo entre los procesos
services=(awww chillpill noctalia hypridle "portapapeles (texto)" "portapapeles (imágenes)")
pattern() {
  case $1 in
    chillpill) echo "^(/usr/bin/)?(qs|quickshell) .*-p [^ ]*/chillpill/?$" ;;
    noctalia) echo "^(/usr/bin/)?noctalia$" ;;
    awww) echo "(^|/)awww-daemon( |$)" ;;
    hypridle) echo "^(/usr/bin/)?hypridle$" ;;
    *texto*) echo "^wl-paste --type text --watch cliphist store" ;;
    *) echo "^wl-paste --type image --watch cliphist store" ;;
  esac
}
running() { pgrep -u "$UID" -f "$(pattern "$1")" >/dev/null; }

launch() { # sin quedar atado a esta terminal
  case $1 in
    chillpill) QML_IMPORT_PATH="$shell/build/qml" setsid -f qs -p "$shell" >/dev/null 2>&1 ;;
    awww) "$shell/scripts/wallpaper.sh" restore ;;
    noctalia | hypridle) setsid -f "$1" >/dev/null 2>&1 ;;
    *texto*) setsid -f wl-paste --type text --watch cliphist store >/dev/null 2>&1 ;;
    *) setsid -f wl-paste --type image --watch cliphist store >/dev/null 2>&1 ;;
  esac
}

start() {
  local s
  for s in "${services[@]}"; do running "$s" || launch "$s"; done
}

# espera a que cada uno salga (2 s como mucho) para no dejar duplicados
stop() {
  local s
  for s in "${services[@]}"; do
    [ "$s" = awww ] && continue # sin él la pantalla se quedaría sin fondo
    running "$s" || continue
    pkill -u "$UID" -f "$(pattern "$s")"
    for _ in $(seq 20); do running "$s" || break; sleep 0.1; done
    running "$s" && pkill -9 -u "$UID" -f "$(pattern "$s")"
  done
}

linked() {
  local name
  name=$(ls "$dotfiles/$1/.config" | head -1)
  [ "$(readlink -f "$config/$name")" = "$(readlink -f "$dotfiles/$1/.config/$name")" ]
}

status() {
  local s p missing=0
  echo "Servicios"
  for s in "${services[@]}"; do running "$s" && echo "  ✓ $s" || echo "  ✗ $s"; done
  echo "Programas"
  for p in "${programs[@]}" awww:awww matugen:matugen; do
    have "${p%%:*}" || { echo "  ✗ falta ${p#*:}"; missing=1; }
  done
  [ $missing = 0 ] && echo "  ✓ no falta ninguno"
  echo "Configuraciones"
  for p in "${packages[@]}"; do
    linked "$p" && echo "  ✓ $p" || echo "  ✗ $p sin enlazar"
  done
}

install() {
  local p missing=()
  for p in "${programs[@]}"; do have "${p%%:*}" || missing+=("${p#*:}"); done
  if [ ${#missing[@]} -gt 0 ]; then
    echo "Instalando: ${missing[*]}"
    # si dnf no encuentra alguno, revisa los copr de arriba
    sudo dnf install "${missing[@]}" || return 1
  fi
  have matugen || cargo install matugen --version "$matugen_version" --locked || return 1
  have awww || cargo install --git https://codeberg.org/LGFae/awww --tag "$awww_version" --locked awww awww-daemon || return 1
  # nunca pisa un archivo que ya exista: stow avisa y se detiene
  for p in "${packages[@]}"; do
    linked "$p" || stow -d "$dotfiles" -t "$HOME" "$p" || return 1
  done
  [ -d "$shell/build/qml/PillBackend" ] || "$shell/build-backend.sh" || return 1
  "$shell/scripts/wallpaper.sh" colors
  status
}

case ${1:-} in
  start | stop | status | install) "$1" ;;
  restart) stop; start ;;
  *) sed -n '2,9s/^# \?//p' "$0"; exit 1 ;;
esac
