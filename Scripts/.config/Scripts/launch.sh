#!/bin/bash

# Recargar configuraciones de Hyprland y Pyprland
hyprctl reload
pypr reload

# Matar instancias previas de forma segura (añadimos || true para que no lance errores si no estaban abiertos)
killall -9 waybar || true
killall -9 qs || true

# Reiniciar Noctalia: cerrarlo, esperar a que salga (máx ~2s) y relanzarlo independiente
pkill -x noctalia || true
for _ in $(seq 20); do pgrep -x noctalia >/dev/null || break; sleep 0.1; done
pkill -9 -x noctalia || true
setsid -f noctalia >/dev/null 2>&1

# Recargar el demonio de notificaciones
# swaync-client -R && swaync-client -rs

# ChillPill (la barra; Noctalia corre sin barra y da los servicios)
# (sin argumentos qs cargaría ~/.config/quickshell/shell.qml, la barra vieja)
CHILLPILL="$HOME/.config/quickshell/chillpill"
# Fondo de pantalla: arranca awww si se cayó y pone el último
"$CHILLPILL/scripts/wallpaper.sh" restore
QML_IMPORT_PATH="$CHILLPILL/build/qml" nohup qs -p "$CHILLPILL" >/dev/null 2>&1 &

# Si en el futuro regresas a waybar, hazlo igual:
# nohup waybar >/dev/null 2>&1 &
