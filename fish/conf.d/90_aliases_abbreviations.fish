if status is-interactive
    # Redefine ls.
    if type -q eza
        alias ls 'eza --color=auto --icons=auto --hyperlink --group-directories-first'
        alias ll 'ls --long --git --sort=Name'
        alias la 'ls --long --git --sort=Name --all'
        alias l. 'ls --long --git --sort=Name --list-dirs .*'
        alias ss 'ls --long --sort=size'
        alias ssr 'ls --long --sort=size --reverse'
        alias st 'ls --long --sort=time'
        alias str 'ls --long --sort=time --reverse'
        alias tree 'ls --tree'
    else
        if test (uname -s) = Darwin
            alias ls 'ls -G'
        else
            alias ls 'ls --color=auto --group-directories-first'
        end
        alias ll 'ls -lh'
        alias la 'ls -lha'
        alias l. 'ls -lha -d .*'
        alias ss 'ls -lhs'
        alias ssr 'ls -lhsr'
        alias st 'ls -lht'
        alias str 'ls -lhtr'
    end

    # Prefer better tools under the familiar name; `command NAME` reaches the original.
    if type -q btop
        alias top btop
    else if type -q htop
        alias top htop
    end

    # Mask builtins with better defaults. Fish's own grep wrapper adds color.
    alias mkdir 'mkdir -p'
    alias df 'df -h'
    alias du 'du -h'
    type -q free; and alias free 'free -h'
    if test (uname -s) = Darwin; and type -q trash
        # rm moves files to the Trash; `command rm` deletes them. rm's usual flags
        # are accepted, and rm's checks for missing files and directories still apply.
        function rm --description 'Move files to the Trash (command rm deletes)'
            set -l recursive false
            set -l force false
            set -l options
            set -l operands $argv
            while set -q operands[1]
                set -l arg $operands[1]
                if test "$arg" = --
                    set -e operands[1]
                    break
                end
                string match -qr -- '^-.' $arg; or break
                for flag in (string split '' -- (string sub --start 2 -- $arg))
                    switch $flag
                        case r R d
                            set recursive true
                        case f
                            set force true
                        case v
                            set options -v
                        case i I
                        case '*'
                            printf 'rm: unsupported option -%s (use command rm)\n' $flag >&2
                            return 2
                    end
                end
                set -e operands[1]
            end
            set -l code 0
            set -l targets
            for file in $operands
                if not test -e $file; and not test -L $file
                    if test $force = false
                        printf 'rm: %s: No such file or directory\n' $file >&2
                        set code 1
                    end
                    continue
                end
                if test -d $file; and not test -L $file; and test $recursive = false
                    printf 'rm: %s: is a directory\n' $file >&2
                    set code 1
                    continue
                end
                string match -q -- '-*' $file; and set file ./$file
                set -a targets $file
            end
            if set -q targets[1]
                command trash $options $targets; or set code $status
            end
            return $code
        end
    else
        alias rm 'rm -I'
    end

    # Date helpers.
    alias timestamp 'date "+%Y-%m-%d %H:%M:%S"'
    alias datestamp 'date "+%Y-%m-%d"'

    # Persistent sessions: `tm` attaches to (or creates) tmux session "main"
    # locally, `tm HOST [SESSION]` does the same on an SSH host. The remote side
    # runs under sh, finds Homebrew/user tools without a login shell, and falls
    # back to a common TERM when the host lacks the local terminal's terminfo.
    function tm --description 'Attach to a persistent tmux session, locally or on an SSH host'
        set -l session main
        set -q argv[2]; and set session $argv[2]
        if not string match -qr '^[A-Za-z0-9_.-]+$' -- $session; or set -q argv[3]
            printf 'Usage: tm [HOST [SESSION]]\n' >&2
            return 2
        end
        if not set -q argv[1]
            if set -q TMUX
                tmux has-session -t "=$session" 2>/dev/null; or tmux new-session -d -s $session
                tmux switch-client -t "=$session"
            else
                tmux new-session -A -s $session
            end
            return
        end
        ssh -t $argv[1] "sh -c 'PATH=/opt/homebrew/bin:/usr/local/bin:\$HOME/.local/bin:\$PATH; infocmp \"\$TERM\" >/dev/null 2>&1 || TERM=xterm-256color; export PATH TERM; exec tmux new-session -A -s $session'"
    end

    # Abbreviations.
    abbr -a lg lazygit

end
