# Redefine ls
if command -v eza >/dev/null 2>&1; then
    alias ls='eza --color=auto --icons=auto --hyperlink --group-directories-first'
    alias ll='ls --long --git --sort=Name'
    alias la='ls --long --git --sort=Name --all'
    alias l.='ls --long --git --sort=Name --list-dirs .*'
    alias ss='ls --long --sort=size'
    alias ssr='ls --long --sort=size --reverse'
    alias st='ls --long --sort=time'
    alias str='ls --long --sort=time --reverse'
    alias tree='ls --tree'
else
    if [ "$(uname -s)" = Darwin ]; then
        alias ls='ls -G'
    else
        alias ls='ls --color=auto --group-directories-first'
    fi
    alias ll='ls -lh'
    alias la='ls -lha'
    alias l.='ls -lha -d .*'
    alias ss='ls -lhs'
    alias ssr='ls -lhsr'
    alias st='ls -lht'
    alias str='ls -lhtr'
fi

# Prefer better tools under the familiar name; `command NAME` reaches the original.
if command -v btop >/dev/null 2>&1; then
    alias top='btop'
elif command -v htop >/dev/null 2>&1; then
    alias top='htop'
fi

# Mask builtins with better defaults
alias mkdir='mkdir -p'
alias df='df -h'
alias du='du -h'
alias grep='grep --color=auto'
if command -v free >/dev/null 2>&1; then alias free='free -h'; fi
if [ "$(uname -s)" = Darwin ] && command -v trash >/dev/null 2>&1; then
    # rm moves files to the Trash; `command rm` deletes them. rm's usual flags
    # are accepted, and rm's checks for missing files and directories still apply.
    rm() {
        local recursive=false force=false flags status=0 file
        local -a options=() targets=()
        while [ "$#" -gt 0 ]; do
            case $1 in
                --) shift; break ;;
                -?*)
                    flags=${1#-}
                    while [ -n "$flags" ]; do
                        case ${flags:0:1} in
                            r|R|d) recursive=true ;;
                            f) force=true ;;
                            v) options=(-v) ;;
                            i|I) ;;
                            *) printf 'rm: unsupported option -%s (use command rm)\n' "${flags:0:1}" >&2; return 2 ;;
                        esac
                        flags=${flags:1}
                    done ;;
                *) break ;;
            esac
            shift
        done
        for file in "$@"; do
            if [ ! -e "$file" ] && [ ! -L "$file" ]; then
                [ "$force" = true ] || { printf 'rm: %s: No such file or directory\n' "$file" >&2; status=1; }
                continue
            fi
            if [ -d "$file" ] && [ ! -L "$file" ] && [ "$recursive" = false ]; then
                printf 'rm: %s: is a directory\n' "$file" >&2; status=1; continue
            fi
            case $file in -*) file=./$file ;; esac
            targets+=("$file")
        done
        if [ "${#targets[@]}" -gt 0 ]; then command trash ${options[@]+"${options[@]}"} "${targets[@]}" || status=$?; fi
        return "$status"
    }
else
    alias rm='rm -I'
fi

# Date helpers
alias timestamp='date "+%Y-%m-%d %H:%M:%S"'
alias datestamp='date "+%Y-%m-%d"'

# Persistent sessions, one Kitty tab per project: `tm HOST SESSION` attaches
# to (or creates) that tmux session on an SSH host; without SESSION, fzf picks
# an existing one or takes a new name. Without HOST, or when HOST is this
# machine's own host layer (DOTFILES_HOST), it works locally. The remote side runs under sh, finds Homebrew/user tools without a login shell,
# and falls back to a common TERM when the host lacks its terminfo.
tm() {
    local remote session existing picked host=${1:-} place
    if [ "$#" -gt 2 ]; then printf 'Usage: tm [HOST [SESSION]]\n' >&2; return 2; fi
    if [ "$host" = "${DOTFILES_HOST:-}" ] && [ "$host" != default ]; then host=; fi
    place=${host:-local}
    # shellcheck disable=SC2016  # expanded on the remote host
    remote='PATH=/opt/homebrew/bin:/usr/local/bin:$HOME/.local/bin:$PATH; infocmp "$TERM" >/dev/null 2>&1 || TERM=xterm-256color; export PATH TERM;'
    session=${2:-}
    if [ "$#" -lt 2 ]; then
        if ! command -v fzf >/dev/null 2>&1; then
            printf 'tm: name a session (fzf is needed to pick one)\n' >&2; return 2
        fi
        if [ -n "$host" ]; then
            # shellcheck disable=SC2029  # $remote is meant to expand here
            existing=$(ssh "$host" "sh -c '$remote tmux list-sessions -F \"#{session_name}\" 2>/dev/null'")
        else
            existing=$(tmux list-sessions -F '#{session_name}' 2>/dev/null)
        fi
        picked=$(if [ -n "$existing" ]; then printf '%s\n' "$existing"; fi |
            fzf --print-query --height=40% --reverse --prompt="$place session> " \
                --header='Enter attaches; a new name creates a session')
        [ "$?" -le 1 ] || return 130
        session=$(printf '%s\n' "$picked" | tail -n 1)
    fi
    case $session in
        *[!A-Za-z0-9_.-]*|'') printf 'tm: session names use letters, digits, _, . and -\n' >&2; return 2 ;;
    esac
    if [ -z "$host" ]; then
        if [ -n "${TMUX:-}" ]; then
            tmux has-session -t "=$session" 2>/dev/null || tmux new-session -d -s "$session"
            tmux switch-client -t "=$session"
        else
            tmux new-session -A -s "$session"
        fi
        return
    fi
    # Reattach when the connection drops (ssh exits 255), e.g. after the laptop
    # sleeps. A first attempt that fails quickly is an error, not a drop. The
    # attach uses its own connection, never a stale shared one.
    local connected=false started code
    while :; do
        started=$SECONDS
        # shellcheck disable=SC2029  # $remote is meant to expand here
        ssh -t -o ControlPath=none "$host" "sh -c '$remote exec tmux new-session -A -s $session'"
        code=$?
        [ $((SECONDS - started)) -lt 10 ] || connected=true
        if [ "$code" -ne 255 ] || [ "$connected" = false ]; then return "$code"; fi
        printf '\ntm: connection to %s lost; reconnecting in 3 s (Ctrl+C stops)\n' "$host" >&2
        sleep 3
    done
}

# Abbreviations
alias lg='lazygit'

