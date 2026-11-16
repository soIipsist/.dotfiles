plugins=(
    zsh-autosuggestions
)

if [ -z "$dotfiles_directory" ]; then
    export dotfiles_directory="$HOME"
fi

plugin_file="$HOME/.oh-my-zsh/custom/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"
[[ -f "$plugin_file" ]] && source "$plugin_file"

THEMES_PATH="$dotfiles_directory/.config/themes/theme.sh"
[ -f "$THEMES_PATH" ] && source "$THEMES_PATH"

function repeat-last-command() {
    BUFFER=$(fc -ln -1)
    zle accept-line
}

function copy-line-to-keyboard() {
    echo -n "$BUFFER" | pbcopy
}

function cap() { tee /tmp/capture.out; }

function ret() { cat /tmp/capture.out; }

function sesh-sessions() {
    {
        exec </dev/tty
        exec <&1
        local session
        session=$(sesh list -t -c | fzf --height 40% --reverse --border-label ' sesh ' --border --prompt '⚡  ')
        zle reset-prompt >/dev/null 2>&1 || true
        [[ -z "$session" ]] && return
        sesh connect $session
    }
}

function run_venv_script() {
    local USE_SUDO=0

    if [ "$1" = "--sudo" ]; then
        USE_SUDO=1
        shift
    fi

    local SCRIPT_PATH="$1"
    shift

    if [ ! -f "$SCRIPT_PATH" ]; then # script is only a name
        if [ -z "$SCRIPTS_DIRECTORY" ]; then
            if [ -z "$GIT_DOTFILES_DIRECTORY" ]; then
                GIT_DOTFILES_DIRECTORY="$HOME"
            fi
            SCRIPTS_DIRECTORY="$GIT_DOTFILES_DIRECTORY/scripts"
        fi
        SCRIPT_PATH="$SCRIPTS_DIRECTORY/$SCRIPT_PATH"
    fi

    if [ ! -f "$SCRIPT_PATH" ]; then
        echo "Could not find script: $SCRIPT_PATH"
        return 1
    fi

    if [ -n "$VENV_PATH" ]; then
        source "$VENV_PATH/bin/activate"
    fi

    if [ "$USE_SUDO" -eq 1 ]; then
        sudo -E python3 "$SCRIPT_PATH" "$@"
    else
        python3 "$SCRIPT_PATH" "$@"
    fi

    if [ -n "$VIRTUAL_ENV" ]; then
        deactivate
    fi
}

function run_in_tmux_session() {
    local cmd="$1"
    local tmux_session_name="${2:-downloads}"

    cmd+="; exec \$SHELL"

    if tmux has-session -t "$tmux_session_name" 2>/dev/null; then
        tmux new-window -t "$tmux_session_name" -n "$tmux_session_name-$(date +%s)" "$SHELL" -c "$cmd"
    else
        echo "Starting detached tmux session."
        tmux new-session -d -s "$tmux_session_name" -n "$tmux_session_name-$(date +%s)" "$SHELL" -c "$cmd"
    fi
}

# PATH variable
# base system + homebrew
PATH="/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
PATH="$HOME/.local/bin:$PATH"

# brew packages
PATH="/opt/homebrew/opt/sqlite/bin:$PATH"
PATH="/opt/homebrew/opt/postgresql@15/bin:$PATH"

# tools
PATH="$HOME/platform-tools:$PATH"
PATH="/Library/TeX/texbin:$PATH"

# python
PY_VER=$(python3 -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')
PATH="$HOME/Library/Python/$PY_VER/bin:$PATH"

# apps
PATH="/Applications/Tailscale.app/Contents/MacOS:$PATH"
export PATH

# history
export HISTFILE="$HOME/.zsh_history"
export HISTSIZE="2000"
export SAVEHIST="2000"
# export HISTTIMEFORMAT="%F %T "

setopt APPEND_HISTORY
setopt INC_APPEND_HISTORY
setopt PROMPT_SUBST

# iterm2
export CLICOLOR=1
export TERM=xterm-256color

# tmux
export TMUX_PLUGIN_MANAGER_PATH="$HOME/.tmux/plugins/"

# enable zsh's autocompletion system
autoload -U compinit
compinit

# initialize zoxide
if which zoxide &>/dev/null; then
    source <(zoxide init zsh)
fi

# zsh completion settings
zstyle ':completion:*' rehash true
zstyle ':completion:*' menu select=2

# git
zstyle ':vcs_info:*' enable git
zstyle ':vcs_info:git:*' formats ' (%b)'
zstyle ':vcs_info:git:*' formats '%F{10}(%b)%f'

autoload -Uz vcs_info
autoload -U colors && colors

autoload -U bashcompinit
bashcompinit

precmd() {
    vcs_info
}

setopt prompt_subst
ORANGE="%F{208}"
ROYAL_BLUE="%F{69}"

if id -nG "$USER" | grep -Eq '\bsudo\b|\badmin\b'; then
    # Royal blue for sudoers
    PROMPT='$ROYAL_BLUE%n@%m $ORANGE%1~%{$reset_color%} ${vcs_info_msg_0_} % '
else
    # ORANGE for non-sudoers
    PROMPT='$ORANGE%n@%m $ROYAL_BLUE%1~%{$reset_color%} ${vcs_info_msg_0_} % '
fi

if [ -f ~/.zsh_aliases ]; then
    . ~/.zsh_aliases
fi

if [ -f ~/.adb_aliases ]; then
    . ~/.adb_aliases
fi

if [ -f ~/.torrent_aliases ]; then
    . ~/.torrent_aliases
fi

if [ -f ~/.rsync_aliases ]; then
    . ~/.rsync_aliases
fi

if [ -f ~/.fzf_aliases ]; then
    . ~/.fzf_aliases
fi

if [ -f ~/.download_aliases ]; then
    . ~/.download_aliases
fi

if [ -f ~/.udown_aliases ]; then
    . ~/.udown_aliases
fi

if [ -f ~/.llm_aliases ]; then
    . ~/.llm_aliases
fi

if [ -f ~/.network_aliases ]; then
    . ~/.network_aliases
fi

if [ -f ~/.secret_aliases ]; then
    . ~/.secret_aliases
fi

# key bindings
bindkey '^[[1;2D' backward-word # Shift + Left Arrow
bindkey '^[[1;2C' forward-word  # Shift + Right Arrow

bindkey '^[[1;5W' backward-kill-word # Ctrl + W
bindkey '^[[1;5K' kill-line          # Ctrl + K
bindkey '^[[1;5U' backward-kill-line # Ctrl + U
bindkey '^[[1;5D' kill-word          # Ctrl + D

# Insert and overwrite toggle
bindkey '^[[1;5Q' overwrite-mode     # Ctrl + Q
bindkey '^[[1;5F' autosuggest-accept # Ctrl + F

bindkey '^[c' capitalize-word # Alt + C
bindkey '^[d' down-case-word  # Alt + D
bindkey '^[u' up-case-word    # Alt + U

zle -N repeat-last-command
zle -N copy-line-to-keyboard
zle -N copy-last-command-output
zle -N sesh-sessions

bindkey '^a' sesh-sessions          # Ctrl + A
bindkey '^Xr' repeat-last-command   # Ctrl + X followed by R
bindkey '^Xc' copy-line-to-keyboard # Ctrl + X followed by C
bindkey -s '^Xo' "cpout\n"          # Ctrl + X followed by O

bindkey -s '^p' "fzfc\n"
bindkey -s '^f' "fzfe\n"
bindkey -s '^o' "fzff\n"
bindkey -s '^g' "fzfg\n"
bindkey -s '^h' "fzfh\n"

# zsh suggestions
export ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=#AFADAD"
