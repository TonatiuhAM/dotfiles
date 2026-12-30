#!/bin/bash

# Recargar configuraciones de Hyprland y Pyprland
hyprctl reload
pypr reload

# Matar instancias previas de forma segura (añadimos || true para que no lance errores si no estaban abiertos)
killall -9 waybar || true
killall -9 qs || true

# Recargar el demonio de notificaciones
# swaync-client -R && swaync-client -rs

# Azogue: toda la shell
# (sin argumentos qs cargaría ~/.config/quickshell/shell.qml, la barra vieja)
AZOGUE="$HOME/.config/quickshell/azogue"
# Fondo de pantalla: arranca awww si se cayó y pone el último
"$AZOGUE/scripts/wallpaper.sh" restore
QML_IMPORT_PATH="$AZOGUE/build/qml" nohup qs -p "$AZOGUE" >/dev/null 2>&1 &

# Si en el futuro regresas a waybar, hazlo igual:
# nohup waybar >/dev/null 2>&1 &
