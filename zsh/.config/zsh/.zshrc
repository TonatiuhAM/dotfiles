# =======================================================================================
# 1. Instant Prompt de Powerlevel10k
# =======================================================================================
typeset -g POWERLEVEL9K_INSTANT_PROMPT=off

# DEBE ir estrictamente en la primera línea ejecutable, antes de cualquier salida a stdout/stderr.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# =======================================================================================
# 2. Entorno, PATH y Homebrew
# =======================================================================================
if [ -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

export PATH="$CARGO_HOME/bin:$BUN_INSTALL/bin:$HOME/.opencode/bin:$HOME/bin:$HOME/.local/bin:/opt/cuda/bin:$PATH"

# Variables de entorno adicionales para scripts y herramientas
export desktop="$HOME/.local/share/applications"
export RIPGREP_CONFIG_PATH="$HOME/.config/ripgrep/config"

# =======================================================================================
# 3. Comportamiento del Shell y Teclado
# =======================================================================================
setopt AUTOCD
setopt NOBEEP
setopt NUMERIC_GLOB_SORT

# Asegurar que Alt + . inserte el último argumento
bindkey '\e.' insert-last-word
bindkey '^[.' insert-last-word

# =======================================================================================
# 4. Oh My Zsh, Tema y Plugins
# =======================================================================================
export ZSH="${ZSH:-$HOME/.local/share/oh-my-zsh}"
ZSH_THEME="powerlevel10k/powerlevel10k"

# Orden óptimo: complementos base primero, vi-mode penúltimo y el resaltador estrictamente al final
plugins=(
    git
    zsh-autosuggestions
    zsh-vi-mode
    fast-syntax-highlighting
)

source "$ZSH/oh-my-zsh.sh"

# =======================================================================================
# 5. Inicialización de Integraciones y Temas
# =======================================================================================
# Archivo de configuración de Powerlevel10k
[[ ! -f "$ZDOTDIR/.p10k.zsh" ]] || source "$ZDOTDIR/.p10k.zsh"

# Salto inteligente de directorios con zoxide
eval "$(zoxide init zsh)"

# Autocompletado de Bun
[ -s "$BUN_INSTALL/_bun" ] && source "$BUN_INSTALL/_bun"

# Desactiva el fondo resaltado para directorios world-writable (ow) y sticky world-writable (tw)
export LS_COLORS="$(dircolors -p | grep -v -E '^OW|^TW' | dircolors - | sed -e 's/LS_COLORS=//' -e 's/;$//')"

# =======================================================================================
# 6. Funciones y Hooks de ZLE
# =======================================================================================
function y() {
    local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
    command yazi "$@" --cwd-file="$tmp"
    IFS= read -r -d '' cwd < "$tmp"
    [ "$cwd" != "$PWD" ] && [ -d "$cwd" ] && builtin cd -- "$cwd"
    rm -f -- "$tmp"
}

function _yazi_zle() {
    y
    zle reset-prompt
}
zle -N _yazi_zle

autoload -Uz edit-command-line
zle -N edit-command-line

# Apariencia común de los widgets de fzf: popup flotante en tmux, panel de 80% fuera de él
typeset -ga _fzf_ui_opts=(
    --height=80% --popup=center,90%,80% --layout=reverse  # --popup debe ir después de --height
    --border=rounded --padding=1,2 --pointer='▌' --gutter=' '
    --color='bg:-1,bg+:-1,gutter:-1,fg+:-1:bold,pointer:#F38BA8,prompt:#89B4FA:bold,info:#A6ADC8,border:#6C7086'
)

# Ctrl+G: busca comandos con fzf, partiendo de las letras ya escritas
function _fzf_command_widget() {
    emulate -L zsh
    local prefix="" selected
    local -a tokens
    if [[ -n $LBUFFER && $LBUFFER != *[[:space:]] ]]; then
        tokens=(${(z)LBUFFER})
        prefix=$tokens[-1]
    fi
    selected=$(print -rl -- ${(k)commands} ${(k)aliases} ${(k)builtins} ${(k)functions:#_*} | sort -u |
        fzf "${_fzf_ui_opts[@]}" --prompt='Comando> ' --query="${prefix:+^$prefix}")
    if [[ -n $selected ]]; then
        LBUFFER="${LBUFFER[1,$#LBUFFER-$#prefix]}$selected"
        POSTDISPLAY=""  # descarta la sugerencia de autosuggestions, ya no corresponde a la línea
    fi
    zle reset-prompt
}
zle -N _fzf_command_widget

# Ctrl+T: busca archivos con fzf en el directorio actual, o en la ruta escrita justo antes del cursor
function _fzf_file_widget() {
    emulate -L zsh
    setopt extended_glob
    local root=. query="" token="" dir="" base="" selected
    local head=$LBUFFER trimmed=${LBUFFER%%[[:space:]]#}
    local -a tokens
    tokens=(${(z)LBUFFER})
    (( $#tokens )) && token=$tokens[-1]

    if [[ $token == ('~'|'~/'*) ]]; then
        dir=$HOME${(Q)token#\~}
    else
        dir=${(Q)token}
    fi

    # Un primer token sin "/" es el comando (p. ej. "ll"), aunque exista un directorio con ese nombre
    if [[ -n $token && -d $dir ]] && { (( $#tokens > 1 )) || [[ $token == (*/*|'~'*) ]] }; then
        root=$dir
        base=${token%/}/
        head=${trimmed[1,$#trimmed-$#token]}
    elif [[ -n $token && $LBUFFER != *[[:space:]] ]]; then
        query=$token
        head=${trimmed[1,$#trimmed-$#token]}
    fi

    local preview='if [ -d {} ]; then lsd -a --group-dirs first --color=always --icon=always -- {}; else bat --color=always --style=numbers --line-range=:300 --theme="Catppuccin Mocha" -- {}; fi'

    # --follow: los paquetes de stow son symlinks; --one-file-system: no recorrer montajes como sshfs
    # cd -q: entra a la ruta para el preview sin disparar los hooks de chpwd (zoxide)
    # LS_COLORS: rutas en dos colores, carpetas en cian y archivos en verde
    selected=$(builtin cd -q -- "$root" &&
        LS_COLORS='di=36:fi=32:ln=32:ex=32' fd --color=always --hidden --no-ignore --follow --one-file-system --exclude .git |
        fzf "${_fzf_ui_opts[@]}" --ansi --scheme=path --query="$query" \
            --prompt="${${(D)${root:/./Directorio}}%/}> " \
            --preview="$preview" --preview-window=right,55%,border-rounded)
    if [[ -n $selected ]]; then
        LBUFFER="$head$base${(q)selected}"
        POSTDISPLAY=""  # descarta la sugerencia de autosuggestions, ya no corresponde a la línea
    fi
    zle reset-prompt
}
zle -N _fzf_file_widget

# zsh-vi-mode resetea los keybindings después de inicializarse; este hook preserva los atajos
function zvm_after_init() {
    bindkey '^f' _yazi_zle
    bindkey '^e' edit-command-line
    bindkey -M vicmd '^e' edit-command-line
    bindkey '^g' _fzf_command_widget
    bindkey -M vicmd '^g' _fzf_command_widget
    bindkey '^t' _fzf_file_widget
    bindkey -M vicmd '^t' _fzf_file_widget
}

# =======================================================================================
# 7. Alias
# =======================================================================================
alias vim='nvim'
alias v='nvim'
alias ll='lsd -lagh --group-dirs first --header'

# Herramientas TUI y scripts
alias t='$XDG_CONFIG_HOME/Scripts/tmux-sessionizer.sh'
alias lssh='lazyssh'
alias lg='lazygit'
alias ld='lazydocker'
alias dk='$XDG_CONFIG_HOME/Scripts/docker-manager.sh'
alias login-skip='$XDG_CONFIG_HOME/Scripts/login-skip.sh'
alias claudeop='touch ~/.config/claude/notify-on && claude --dangerously-skip-permissions'

# Recarga rápida de shell
alias zshsource='exec zsh'

# =======================================================================================
# 8. Comando de bienvenida interactivo (siempre al puro final)
# =======================================================================================
fastfetch
source ~/.config/fzf/catppuccin-fzf-mocha.sh
