#!/usr/bin/env bash
# Selector de emojis de Plasma (plasma-emojier) con autopegado, como Smile:
# al elegir un emoji (se copia al portapapeles) se cierra la ventana y se pega
# en la ventana anterior con dotool. Si ya está abierto, lo cierra (toggle).

if pgrep -x plasma-emojier >/dev/null; then
  pkill -x plasma-emojier
  exit 0
fi

before=$(wl-paste --no-newline 2>/dev/null)
plasma-emojier &
pid=$!

while kill -0 "$pid" 2>/dev/null; do
  sleep 0.2
  now=$(wl-paste --no-newline 2>/dev/null)
  if [ "$now" != "$before" ]; then
    # En Wayland el portapapeles lo sirve quien copió: wl-copy toma el relevo
    # antes de cerrar plasma-emojier para que el emoji no se pierda.
    printf '%s' "$now" | wl-copy
    kill "$pid" 2>/dev/null
    sleep 0.2 # que el foco regrese a la ventana anterior
    echo "key ctrl+v" | dotool
    exit 0
  fi
done
