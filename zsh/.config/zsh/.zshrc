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

# =======================================================================================
# 4. Oh My Zsh, Tema y Plugins
# =======================================================================================
export ZSH="${ZSH:-$HOME/.local/share/oh-my-zsh}"
ZSH_THEME="powerlevel10k/powerlevel10k"

# Modo de edición de la línea de comandos:
#   0 = readline/emacs (Ctrl+A, Alt+B...), igual que bash en cualquier servidor (práctica RHCSA)
#   1 = vi, con el plugin zsh-vi-mode
ZSH_VI_MODE=0

# Orden óptimo: complementos base primero, vi-mode penúltimo y el resaltador estrictamente al final
plugins=(
    git
    zsh-autosuggestions
    $( (( ZSH_VI_MODE )) && echo zsh-vi-mode )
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
eval "$(dircolors -p | grep -v -E '^OW|^TW' | dircolors -b -)"
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"


# --- DEBUG TEMPORAL (Tab lento): registra completados >250ms en ~/.cache/zsh-tab-lento.log ---
# Para quitarlo: borra este bloque (hasta "FIN DEBUG").
zmodload zsh/datetime
typeset -gF _tabdbg_t0
function _tabdbg_start() {
    (( ${comppostfuncs[(I)_tabdbg_end]} )) || { _tabdbg_t0=$EPOCHREALTIME; comppostfuncs+=(_tabdbg_end) }
    return 1
}
function _tabdbg_end() {
    local -i ms=$(( (EPOCHREALTIME - _tabdbg_t0) * 1000 ))
    (( ms > 250 )) && print -r -- "$(strftime '%F %T' $EPOCHSECONDS) ${ms}ms pwd=$PWD buf=${(q)BUFFER}" >> "${XDG_CACHE_HOME:-$HOME/.cache}/zsh-tab-lento.log"
}
zstyle ':completion:*' completer _tabdbg_start _complete _ignored
# --- FIN DEBUG ---

# --- Tab rápido para dnf ---
# El _dnf5 de Fedora corre dnf5 en cada Tab y mete todo en un menú: con la palabra vacía son
# ~164k entradas y zsh se traba ~40 s sin responder a Ctrl+C. En los subcomandos que listan
# paquetes de los repos, esto usa una lista de nombres en caché (se renueva cada 24 h) y pide
# al menos 2 letras. Los demás subcomandos (remove, upgrade, opciones...) usan el _dnf5 normal.
function _dnf5_rapido() {
    local -a args=(${words[2,CURRENT-1]:#-*})
    case $args[1] in
        (install|in|reinstall|info|download|repoquery|rq|provides|list|ls|search) ;;
        (*) _dnf5 "$@"; return ;;
    esac
    [[ $PREFIX == -* ]] && { _dnf5 "$@"; return }

    # Rutas: completa .rpm locales y carpetas (p. ej. ./archivo.rpm o Downloads/...)
    _files -g '*.rpm(-.)'
    [[ $PREFIX == (*/*|.*|\~*) ]] && return

    if (( $#PREFIX < 2 )); then
        _message 'paquete: escribe al menos 2 letras'
        return
    fi

    local cache=${XDG_CACHE_HOME:-$HOME/.cache}/zsh/dnf-paquetes
    local -a viejo=($cache(N.mh+24))
    if [[ ! -s $cache ]] || (( $#viejo )); then
        mkdir -p ${cache:h}
        dnf5 --complete=2 dnf install "" 2>/dev/null | awk '$1 !~ /:/ {print $1}' | sort -u >| $cache.tmp &&
            mv -f $cache.tmp $cache
    fi
    local -a pkgs=(${(f)"$(awk -v p="$PREFIX" 'index($0, p) == 1' $cache)"})
    (( $#pkgs )) && compadd -X '%Bpaquetes%b' -- $pkgs
}
compdef _dnf5_rapido dnf dnf5
# --- FIN Tab rápido para dnf ---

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
    # Atajos de readline (emacs) en modo inserción. zsh-vi-mode deja el keymap viins, que
    # no trae los atajos con Alt: sin esto, Alt+b/f/d se leían como Esc + tecla y saltaban
    # al modo normal de vi, haciendo otra cosa.
    bindkey -M viins '^a' beginning-of-line
    bindkey -M viins '^e' end-of-line
    bindkey -M viins '^b' backward-char
    bindkey -M viins '^f' forward-char
    bindkey -M viins '^d' delete-char-or-list
    bindkey -M viins '^h' backward-delete-char
    bindkey -M viins '^?' backward-delete-char
    bindkey -M viins '^k' kill-line
    bindkey -M viins '^u' backward-kill-line
    bindkey -M viins '^w' backward-kill-word
    bindkey -M viins '^y' yank
    bindkey -M viins '^_' undo
    bindkey -M viins '\eb' backward-word
    bindkey -M viins '\ef' forward-word
    bindkey -M viins '\ed' kill-word
    bindkey -M viins '\e^?' backward-kill-word
    bindkey -M viins '\eu' up-case-word
    bindkey -M viins '\el' down-case-word
    bindkey -M viins '\ec' capitalize-word
    bindkey -M viins '\et' transpose-words
    bindkey -M viins '\ey' yank-pop
    bindkey -M viins '\e<' beginning-of-buffer-or-history
    bindkey -M viins '\e>' end-of-buffer-or-history
    bindkey -M viins '\e.' insert-last-word

    # Ctrl+X Ctrl+E: editar la línea en $EDITOR (mismo atajo que en bash/readline)
    bindkey -M viins '^x^e' edit-command-line
    bindkey -M vicmd '^e' edit-command-line
    bindkey '^g' _fzf_command_widget
    bindkey -M vicmd '^g' _fzf_command_widget
    bindkey '^t' _fzf_file_widget
    bindkey -M vicmd '^t' _fzf_file_widget
}

# Modo readline: el keymap emacs de zsh ya trae casi todos los atajos de bash. Hay que
# forzarlo con "bindkey -e" porque zsh elige vi solo cuando $EDITOR contiene "vi" (nvim).
if (( ! ZSH_VI_MODE )); then
    bindkey -e
    bindkey '^u' backward-kill-line        # como bash: borra del cursor al inicio (zsh borraba toda la línea)
    bindkey '^x^e' edit-command-line       # como bash: editar la línea en $EDITOR
    bindkey '\el' down-case-word           # como bash: Oh My Zsh lo usaba para ejecutar "ls"
    bindkey '^g' _fzf_command_widget
    bindkey '^t' _fzf_file_widget
fi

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

# Desactiva el handler de PackageKit (/etc/profile.d/PackageKit.sh): despierta
# packagekitd por D-Bus y su arranque en frío tarda 3-10 s en cada typo.
# Para buscar qué paquete da un comando: dnf provides <comando>
command_not_found_handler() {
    print -u2 "zsh: command not found: $1"
    return 127
}

# =======================================================================================
# 8. Comando de bienvenida interactivo (siempre al puro final)
# =======================================================================================
fastfetch
source ~/.config/fzf/catppuccin-fzf-mocha.sh
