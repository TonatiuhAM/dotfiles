export ZDOTDIR="$HOME/.config/zsh"

# Cargar variables de environment.d en sesiones SSH / no-systemd
if [ -d "$HOME/.config/environment.d" ]; then
    set -a  # exportar todo lo que se defina (los .conf no usan "export")
    for f in "$HOME/.config/environment.d/"*.conf; do
        [ -f "$f" ] && source "$f"
    done
    unset f
    set +a
fi
