#!/usr/bin/env bash
# Inicia sesión en Hyprland (uwsm) sin contraseña, una sola vez, para usar
# Sunshine/Moonlight a distancia. Plasma Login Manager (Fedora KDE).

USER_NAME="tona"
SESSION="hyprland-uwsm.desktop"
DROPIN="/etc/plasmalogin.conf.d/90-remote-autologin.conf"

echo "[+] Activando inicio de sesión automático para $USER_NAME ($SESSION)..."
printf '[Autologin]\nUser=%s\nSession=%s\nRelogin=false\n' "$USER_NAME" "$SESSION" \
  | sudo tee "$DROPIN" >/dev/null

echo "[+] Reiniciando Plasma Login Manager para entrar a Hyprland..."
sudo systemctl restart plasmalogin

# Esperar unos segundos a que PLM procese el autologin
sleep 5

echo "[+] Quitando el autologin para que el próximo arranque pida contraseña..."
sudo rm -f "$DROPIN"

echo "[+] Sesión iniciada. Esperando a que Sunshine arranque..."
for i in {1..30}; do
  if systemctl --user is-active --quiet app-dev.lizardbyte.app.Sunshine; then
    echo "[✓] Sunshine activo. Ya puedes conectar con Moonlight."
    exit 0
  fi
  sleep 2
done
echo "[x] Sunshine no arrancó. Revisa: journalctl --user -u app-dev.lizardbyte.app.Sunshine -e"
exit 1
