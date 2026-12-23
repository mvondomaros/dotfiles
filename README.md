# Dotfiles

Shared configuration for macOS workstations and Linux/HPC accounts. macOS uses
Homebrew, Kitty, and Fish; Linux uses Bash and existing site tools wherever
possible. Starship is the prompt. VS Code is the preferred GUI editor; Neovim is
the terminal editor, with a standalone Vim fallback. Shell startup never installs
packages or downloads editor plugins.

## Install configuration

The normal checkout is `~/.config`. The repository has no submodules.

```sh
git clone https://github.com/mvondomaros/dotfiles.git ~/.config
~/.config/tools/dots role server   # workstations can skip this (the default)
~/.config/tools/dots host marc3a   # only on hosts with a layer in dotfiles/hosts/
~/.config/tools/dots install       # link configuration, install default targets
```

Everything goes through `dots` (see [Updates](#updates)). If `~/.config` already
exists, keep it and clone somewhere else, then run that checkout's `tools/dots`.
Linking (`dots link`, also part of `install` and `update`) puts the managed application
configurations into `$XDG_CONFIG_HOME` (default `~/.config`). It does not replace
existing files unless `--backup` is supplied. Review `skip:` messages. Backups
are stored under `$XDG_STATE_HOME/dotfiles/backups/`, default
`~/.local/state/dotfiles/backups/`. Existing site shell settings should be reviewed
and migrated rather than silently sourced from an old startup file.

Git uses a real `$XDG_CONFIG_HOME/git/` directory with only `config` linked, so its
relative include finds the installed private overrides even with an external
checkout. If an older installation linked the entire `git/` directory, rerun
`dots link --backup` to preserve that link and migrate it.

Linking does not install packages, initialize submodules, change the login
shell, or modify the system profile. It links `~/.local/bin/dots` to the
checkout's `tools/dots`, the only command it puts on PATH; the other scripts in
`tools/` are internal steps of `dots`. Bash and fish complete its commands,
targets, and tool names.

## Configuration layers

Each shell uses its native syntax, with this precedence:

1. Shared settings in `bash/` or `fish/` and application configuration files.
2. Platform hooks in `dotfiles/platforms/macos/` or `dotfiles/platforms/linux/`.
3. Tracked machine/cluster hooks in `dotfiles/hosts/<name>/`.
4. Private overrides in `dotfiles/local/`, which Git ignores.

Bash loads `env.sh` from each layer for every shell, and `bash.sh` only for
interactive shells. Fish uses `env.fish` and interactive `config.fish` hooks.
Keep environment hooks quiet and minimal: PATH entries and environment variables
only. Interactive hooks run after shared aliases/editor defaults, and before
prompt/history integrations, so private aliases and settings take precedence. To customize an application, use its
native configuration or select another config through its environment variable
in an environment hook; there is no generated configuration/merge framework.

Each home directory also selects a role with an ignored
`$XDG_CONFIG_HOME/dotfiles/local/role` file. Set it with `dots`:

```sh
dots role server
# For a workstation (also the default when no role file exists):
dots role workstation
```

| Role | Shared shell/editor/agent tools | Python tooling | Typst tooling |
| --- | --- | --- | --- |
| `server` | Available through the usual profiles | Excluded | Excluded |
| `workstation` | Available through the usual profiles | Ruff/ty and Python editing | Typst/Tinymist/preview |

The role controls both provisioning and Neovim integration, including plugins,
language servers, formatters, lint commands, parser selection, and health checks.
The `all` target applies all profiles appropriate to that role. Existing installations
without a role file retain workstation behavior. `DOTFILES_ROLE=server` or
`DOTFILES_ROLE=workstation` overrides the file for a single session or command.
There is no central hostname inventory: an NFS-shared cluster home needs only
one role setting for all its nodes. The separate host selector below continues
to choose cluster-specific environment settings.

Role changes do not automatically uninstall existing programs. Only the selected
tools are installed/updated, and disabled editor integrations stay inactive even
if their executables are still on PATH. Project environments and system Python
are independent of these editor roles. Pixi remains available on servers as the
package manager used to provision the native Tree-sitter generator.

`dots host NAME` writes a private selector to
`dotfiles/local/host`. Selection is explicit, not based on a compute node's
hostname: every node sharing a cluster home uses the same profile. Without a
selection, shared/platform settings still work. `DOTFILES_HOST` can override
selection for a shell session. On macOS, linking also installs the selected
host layer's `launchd/*.plist` as LaunchAgents. office uses this for its own
SSH agent on `~/.ssh/agent.sock`, holding a passphrase-less key: tmux sessions
and the agents in them outlive the SSH login and any agent it forwarded. Names contain only letters, digits, `_`, and `-`.

Examples of private files:

```text
dotfiles/local/env.sh       # Bash environment (also used by SSH/Slurm)
dotfiles/local/bash.sh      # Interactive Bash customizations
dotfiles/local/env.fish     # Fish environment
dotfiles/local/config.fish  # Interactive Fish customizations
dotfiles/local/gitconfig    # Git includes this after shared settings
dotfiles/local/vimrc        # Vim and basic Neovim customizations
```

The old `~/.bashrc.local` is no longer sourced. Migrate its contents deliberately.
On Linux, the interactive platform hook makes the site's module command available
when an initialization file is present; it does not purge or load modules.
The `marc3a` host hook reads the site's `/etc/profile.d/proxy.sh` when no proxy
was inherited, so HTTPS tools also work in noninteractive SSH commands. Private
environment overrides still run afterward. The proxy allows CONNECT only to port
443, so SSH to GitHub uses `ssh.github.com:443` with `tools/http-connect`, a
standard-library Python ProxyCommand that tunnels through `$https_proxy`:

```sshconfig
Host github.com
    HostName ssh.github.com
    Port 443
    HostKeyAlias github.com
    ProxyCommand ~/.config/tools/http-connect %h %p
```
Scientific environments belong in a project session or job script, for example:

```sh
#!/bin/bash
#SBATCH --job-name=example
# Source the site's module initialization here if the scheduler does not do it.
module load gnu12 openmpi4 gromacs/2025.4
# Run the job explicitly; dotfiles do not activate this environment for you.
```

Noninteractive shells load no prompt, history hooks, keybindings, completions, or
interactive overrides, and do not create cache directories. `/etc/profile` and
other site/scheduler policies remain the site's responsibility.

## Install CLI tools

```sh
dots install tools
```

On macOS, install [Homebrew](https://brew.sh) first. The command applies
`brew/cli.Brewfile`: Pixi, Ruff, ty, lazygit, ripgrep, rsync, fd, Atuin, eza, Neovim, Starship,
tmux, Git, Fish, fzf, Kitty, and terminal fonts. Existing packages are not upgraded by
default. Kitty launches Fish; changing the account's login shell is unnecessary.

Ruff and ty come from the included `brew/python.Brewfile` on workstations;
the server role excludes that file. Linux CLI core likewise contains ten tools
on workstations and eight on servers.
`brew/workstation.Brewfile` holds optional desktop/scientific applications; the
legacy `brew/brewfile` combines CLI, editor, and workstation dependencies when a
full workstation is wanted.
AdGuard is pinned there: it updates itself, and a Homebrew reinstall of its pkg
runs the cask's uninstall step, which deletes AdGuard's HTTPS-filtering CA and
helper state and leaves the app needing a reset.
Vim is not installed by these manifests. The small Vim configuration remains
available for the OS-provided fallback editor.
Google Chrome, the main browser, is a workstation cask; its settings live in the
signed-in profile and are not managed here. Its "Use secure DNS" setting must
stay on the OS default so that lookups keep going through Tailscale.
Tailscale is an optional desktop cask in the workstation manifest, never a core
or cluster dependency. Keep a single Tailscale distribution on a desktop: an
existing App Store installation should not be supplemented with the cask.
DNS on the desktops comes from Tailscale, not from AdGuard: the tailnet's DNS
settings override local DNS with a filtering global nameserver and route the
site domain to the site's resolvers by split DNS, flagged for use with an exit
node. None of that is managed here. AdGuard only filters in the browser, so its
DNS protection must stay off on a new machine; when on, it intercepts lookups
ahead of Tailscale. Filtering applies only while Tailscale is connected.

On Linux, the installer:

- Reuses working executables from the site/system or existing local installs.
- Uses `fdfind` as `fd` when available.
- Downloads missing tools from official, pinned GitHub releases in
  `tools/linux-releases.txt`, verifies SHA-256, and checks that they run.
- Keeps standalone binaries under `~/.local/share/dotfiles/tools/`, linked from
  `~/.local/bin/`. Neovim also retains its required runtime files.
- Deletes temporary archives and retains one installed version per managed tool.
- Reports download/compatibility failures, continues with other tools, and exits
  nonzero if any tool could not be installed. Existing unmanaged files are kept.

For a cluster without outbound HTTPS, transfer archives named
`<command>-<architecture><release-suffix>` to a temporary directory on that cluster and
run `DOTFILES_DOWNLOAD_DIR=/path/to/archives dots install tools`. The same pinned
checksums and executable checks apply. Remove the supplied archives afterward;
the installer does not maintain a download cache.

No sudo, `jq`, Python environment, or compiler is needed for CLI core
installation on Linux. `curl`, `tar`, and a SHA-256
utility are needed for downloads. Linux x86_64 and aarch64 assets are listed;
x86_64 is exercised on the available clusters.
The optional editor profile also needs `unzip` for StyLua and xz-capable `tar`
for Typst. Tree-sitter's generator uses a verified conda-forge package in a
private Pixi home under the managed tool directory, with its own C runtime.
Pixi is installed from CLI core if needed. This supports the clusters' older
glibc without changing the user's Pixi globals or project environments.
Other editor tools use standalone releases with checksum and executable checks.
Neovim x86_64 is pinned to the
older-glibc 0.12.5 build from `neovim/neovim-releases`. That binary was previously tested on
marc3a's glibc 2.28, including parsers and terminal rendering.
The standard upstream build previously failed on that cluster. Linux aarch64
uses the standard 0.12.6 release; CI is configured to exercise it on a native ARM
runner. Existing usable versions need not match these snapshots.
Update pins/checksums deliberately rather than downloading a moving `latest` URL.

Local tool directories are appended to the site's PATH rather than replacing
its toolchain. No global library paths are added. An older runnable Neovim is
kept and uses the basic editor configuration if the full setup is unsupported.
Linux uses rsync and tmux from the OS or site modules; dotfiles do not build a
separate toolchain for them on clusters. Neither is part of the Linux CLI core:
`dots install tmux` only confirms that a working site tmux exists.

The `tools` target is scoped to this tool set:

```sh
dots outdated tools
dots update tools
# Linux: preview or adopt every eligible user-installed tool:
dots adopt --check tools
dots adopt tools
# Or adopt/install/update particular tools:
dots adopt pixi
dots install nvim
dots update rg fd
```

On Linux, updates replace only installations managed by this installer. Existing
system tools and other local installations are reused. On macOS, updates apply
only the selected Brewfile profile or explicitly selected packages. The private
Tree-sitter environment is replaced together with its managed generator;
user Pixi environments and unrelated Homebrew packages are upgraded only by the
`packages` target.

`dots adopt tools` covers the CLI core (ten tools on workstations, eight on servers); it
is not a scan of everything installed in your account. `dots adopt TOOL...`
selects a subset. Adoption is Linux-only: eligible executables must be user-owned and
resolve inside `~/.local/bin`, `~/.pixi/bin`, or `~/.opt`. System/module paths and
symlinks to them are protected. Newer-than-pinned versions are retained rather
than downgraded. `dots adopt --check` reports installed/pinned versions, ownership,
and the planned action without installing tools; so does `dots outdated`, which uses
`brew outdated` on macOS. With `dots adopt editor`, the selected set is seven
Linux editor tools on workstations or four on servers; `dots adopt agents`
selects the two coding agents, and `dots adopt all` all three profiles.

Adoption first downloads, verifies, and runs the replacement, then backs up the
original launcher entries under
`$XDG_STATE_HOME/dotfiles/tool-backups/<run>/<tool>/` and installs managed links.
The old command location is redirected too, so existing PATH ordering and scripts
using `~/.pixi/bin/pixi` continue to work. A failed replacement restores original
entries. `active.path` and optional `bin.path` record where their corresponding
`active`/`bin` backup entries belong; restore them with `mv` to those paths if
needed. Original installation trees, environments, and application databases are
not deleted. Review backups before removing them yourself.

Managed downloads are skipped when both the pinned URL and checksum match the
installed record. Updating pins/checksums remains an explicit repository change.

## Python toolchain

On workstations, the global core is Pixi (project environments/dependencies), Ruff (linting and
formatting), and ty (type checking and Python language features). macOS uses
Homebrew; Linux uses the same verified standalone-release installer as the other
CLI tools. No global Python environment, uv, pipx, or additional type checker is
installed by core. Existing projects that explicitly require another manager can
keep it as a host/project exception until migrated.

The server role excludes Ruff/ty and Python LSP, formatting, and linting. The
following Python workflow and validation commands apply to workstations.

Neovim starts ty when available and uses Ruff through Conform for formatting.
There is one semantic Python language server and one formatting provider; Ruff
linting is available with `ruff check` or Neovim's `:Lint`. No editor-specific package manager
installs a second copy of these tools. The ty client disables recursive client
file watches to avoid exhausting file handles on large environments/shared homes.

Python interpreters, scientific libraries, pytest, Jupyter, and project-specific
pinned tools belong in project environments. The editor detects an existing
`.pixi/envs/default` without activating it, and ty discovers ordinary `.venv`
environments. Explicitly activated environments take precedence; for a named
Pixi environment, use `pixi run -e NAME nvim`. There is no environment activation
or package installation during shell/editor startup.

Check the real language server, project import resolution, type diagnostics,
hover, lint, and format-on-save using the existing Python installation:

```sh
python3 ~/.config/tests/check_python.py
```

The check creates temporary isolated Python environments without pip or package
downloads and removes them afterward.

## Editors and shell integrations

VS Code is the preferred GUI editor; Neovim is the terminal editor. Both use
Ayu Light and the same Python/Typst toolchain. Kitty and VS Code use Fira Code,
and the VS Code terminal shares Kitty's ANSI palette. Terminal `$EDITOR`,
`$VISUAL`, and `v` continue to select Neovim with Vim/vi fallbacks.

### VS Code

`vscode/settings.json`, `vscode/keybindings.json`, and `vscode/extensions.txt`
are the source of truth. The installer links the two JSON files into VS Code's
native user directory on workstations: `~/Library/Application Support/Code/User`
on macOS, or `$XDG_CONFIG_HOME/Code/User` on Linux. Other user data stays in its
native location. Settings changed through VS Code's UI edit the tracked file;
review and commit those changes like any other dotfile.

VS Code is included in `brew/workstation.Brewfile`; install that cask explicitly
if needed (`brew install --cask visual-studio-code`). Linux desktop installation
uses the system package manager. Provision the shared tools, then apply VS Code:

```sh
dots install tools editor
dots outdated vscode
dots install vscode --backup
```

`dots outdated vscode` is offline and exits nonzero for missing tools, extensions, or config
links, and for installed extensions missing from the manifest. Setup installs
missing declared extensions, backs up conflicting settings only with `--backup`,
and leaves Settings Sync under VS Code's control. On a new machine where Sync is
enabled, run **Settings Sync: Turn Off** once in VS Code, leaving the option to
clear cloud data unchecked. The CLI's `--sync off` flag is only a session override;
it does not change the saved preference. Backups use the installer's normal state
directory. Extension auto-updates are disabled; update the declared
set explicitly with `dots update vscode`. Setup installs each listed extension with
`--do-not-include-pack-dependencies`: companion extensions are explicitly listed,
so changing an upstream extension pack does not silently expand the setup or
reinstall Pylance. Additional installed extensions are preserved and reported by
`dots outdated vscode`. Add desired extensions to the manifest before sharing the setup.
Server roles skip VS Code setup and configuration entirely.

Python uses ty for language services and Ruff for linting, formatting, and save
actions. The Microsoft Python extensions provide interpreter selection/debugging,
and Pixi Code discovers existing Pixi environments; select a named environment
per project when needed. Pylance is not used (`python.languageServer = None`).
The ty client disables uv integration. Ruff, ty, Tinymist, shfmt, ShellCheck, and
StyLua resolve the shared executables from PATH rather than provisioning their
own tool versions. The macOS integrated terminal uses Fish, matching Kitty.

Jupyter and its notebook renderers, keymap, cell-tag, and slideshow helpers are
all declared. Remote development includes the Remote Development pack, SSH,
SSH configuration editing, Remote Explorer, Dev Containers, and Remote Tunnels.
Their companion extensions are explicit too; Windows-only WSL is omitted.

EditorConfig supplies project indentation consistently with Neovim. Saves are
explicit, with code formatted on save; Markdown/plain text preserve
authored line breaks. Existing LaTeX Workshop, Jupyter, CSV, remote editing, and
coding assistant integrations are declared too. TeX/latexindent and notebook
kernels remain project or workstation dependencies. Project formatting rules
belong in `pyproject.toml`, `.editorconfig`, or project `.vscode/` settings.
Personal machine-specific exceptions can use local workspace or remote settings;
there is no generated user-settings merge layer.

For configuration links alone, use `dots link --backup`. This changes neither
extensions nor Settings Sync; it links VS Code settings on workstations along
with everything else, using the usual preserve/backup policy.

### Terminal editors

Use `v` or `$EDITOR` for Neovim → Vim → vi selection. The full shared setup
requires Neovim 0.12+. Older versions and `DOTFILES_NVIM_MODE=basic` use the
standalone Vim configuration. Missing plugins leave a native editing setup;
opening the editor never downloads plugins, tools, parsers, or dictionaries.

The Vim fallback uses only the runtime shipped with Vim: syntax, filetype
indentation, netrw for directories, path completion, buffers, splits, and
quickfix. No plugin manager or extra Vim plugins are installed. `:FallbackHelp`
or `<Space>hk` shows its key reference. `/` and `n`/`N` search within a file;
`:vimgrep /pattern/j FILES` and `:copen` provide explicit multi-file search.
Insert-mode Ctrl+n/p completes words and Ctrl+x Ctrl+f completes filenames.
There are no project-wide scans, builds, formatters, or language servers in
the fallback. The local Ayu theme is optional, and persistent undo is enabled
when its state directory has been provisioned by `dots link`.

Shared mnemonic keys use **subject + action** after Space:

| Key | Meaning | Vim fallback | Full Neovim |
| --- | --- | --- | --- |
| `ff` / `fo` | File find / open | `:find` / `:edit`, with Tab completion | Project file picker / `:edit` |
| `fe` / `fs` / `fn` | File explorer / save / new | netrw / write / new buffer | Explorer / write / new buffer |
| `bl` / `bb` | Buffer list / back | List and select / alternate buffer | Buffer picker / alternate buffer |
| `bn` / `bp` / `bd` | Buffer next / previous / delete | Native buffer commands | Native navigation / close buffer |
| `wh` / `wv` / `wc` | Window horizontal split / vertical split / close | Native window commands | Same |
| `hs` / `hk` | Help search / keys | Help-tag completion / key reference | Help picker / keybinding picker |
| `uw` / `us` | UI wrapping / spelling | Toggle for current window | Same |
| `qa` | Quit all | Quit all, confirming unsaved edits | Same |

The focused plugin set is Ayu, Snacks (files/search/explorer/terminals),
Which-key, Gitsigns, Conform, and modern Tree-sitter; workstations also use Typst Preview. Plugins are managed by
Lazy. Native Neovim supplies LSP, completion, snippets, commenting, diagnostics,
and buffer navigation. There is no second completion framework, editor package
manager, LaTeX integration, dashboard, or animation layer.

Provision tools, plugins, and parsers explicitly:

```sh
dots install tools editor agents
```

The `editor` target also restores the pinned plugins, parsers, and German
spelling dictionary. It installs shfmt, ShellCheck, StyLua, Tree-sitter CLI, Tinymist, Typst,
and websocat on Linux workstations. Servers select only shfmt, ShellCheck,
StyLua, and Tree-sitter CLI. macOS also installs the Bash and Fish language servers.
Workstation Python tools belong to CLI core. Node and Fish language servers
on Linux are optional existing site tools. No TeX distribution or PDF viewer
is installed. Both platforms use the same parsers and keybindings.

The `agents` target installs Codex CLI and Claude Code: native Homebrew casks on macOS,
and verified release packages on Linux. Codex's helper executables and sandbox
resources are retained. The managed Linux Claude launcher disables its native
self-updater so `dots update agents` owns updates. Existing working agent
installations are reused; Linux adoption remains explicit with `dots adopt`. Agent logins, credentials, settings, and approval controls remain
in the agents' native configuration locations.

Updates use the same targets:

```sh
dots outdated editor agents
dots update editor agents   # also restores a changed plugin lockfile
```

Tree-sitter uses its current `main` API with a global generator (0.26.1+) and a C
compiler. Linux provisions the generator through an isolated Pixi environment;
macOS uses Homebrew's `tree-sitter-cli`. The shared parser set covers Bash, Fish, Lua, Python, JSON, Markdown,
regular expressions, TOML, YAML, and Typst. Servers omit Python and Typst, using
nine shared parsers instead of eleven. Setup preserves legacy parser directories in
`$XDG_STATE_HOME/dotfiles/backups/parsers-*` before compiling the shared set.
Additional grammars can be installed explicitly with `:TSInstall LANGUAGE`.
Missing grammars retain built-in syntax and indent folds.

`K`, `grn`, `grr`, `gra`, `gri`, `grt`, and `gO` use Neovim's native language
features; `gd` goes to a definition. Completion triggers automatically on server
trigger characters or manually with `<C-x><C-o>`. `<C-y>` accepts a candidate;
Tab/Shift-Tab move through an active native snippet. `[b` and `]b` switch buffers;
`gc` comments text. Ctrl+h/j/k/l moves between splits on all platforms.

Press Space and pause to discover grouped commands. Neovim adds these mnemonic
bindings to the common fallback keys above:

Document bindings apply to the workstation role.

| Key | Action |
| --- | --- |
| `<Space>st` | Search text in the project |
| `<Space>tt` | Terminal toggle in the project |
| `<Space>gs` / `<Space>gd` | Git status / diff |
| `<Space>cf` / `<Space>cl` | Format / lint current unsaved contents |
| `<Space>cd` / `<Space>cs` | Diagnostic details / document symbols |
| `<Space>db` | Build the current Typst file to PDF |
| `<Space>dv` / `<Space>df` / `<Space>ds` | Toggle preview / sync source to preview / stop preview |
| `<Space>du` | Show the running preview URL |
| `<Space>ap` | Agent picker: Codex or Claude |
| `<Space>hn` | History of notifications |

`:Agent [codex|claude]` opens a persistent terminal for that agent and project;
repeating it toggles the terminal. Agents start in the same project root used
by file search and the regular terminal. Codex and Claude use their existing
login and settings. Agent conversations are started by the user, not on editor
startup. Double Escape returns from a Snacks terminal to Normal mode.

The plugin set uses Lua/Vimscript, so Neovim's optional Node, Perl, Python, and
Ruby remote-plugin hosts are disabled. Python editing still uses native LSP
with ty and the project's interpreter; it needs no `pynvim` package. The complete
`:checkhealth` command also probes disabled Snacks features such as image/math
rendering; their optional dependencies are outside this setup.

Python uses ty for language features and Ruff for formatting/linting. Shells use
shfmt/ShellCheck or Fish's native tools. Typst uses Tinymist for language features
and formatting, Typst for explicit PDF builds, and Typst Preview with global
Tinymist/websocat for browser previews with source/preview cross-navigation.
Set `TYPST_MAIN` for a multi-file document's main file (absolute, or relative to
`TYPST_ROOT` when set, otherwise the detected project root). Set `TYPST_ROOT`
when imports need an explicit project root. Preview binaries are never downloaded by the plugin.
Local previews open in the default browser. Over SSH, start the preview and use
`<Space>du` or `:DocumentUrl` to see its URL. From a local terminal, forward that
port with `ssh -N -L PORT:127.0.0.1:PORT HOST`, then open the displayed URL in
your local browser. HTTP and WebSocket share that port. Keep the tunnel open
while previewing. The plugin uses an automatic port because its fixed-port
option is incompatible with current Tinymist. Remote sessions suppress browser
launches; `DOTFILES_PREVIEW_COMMAND` can override the browser command on either
platform. The editor and agents run on the remote machine.

Code and Typst format on save when a formatter is available; text and Markdown
preserve authored line breaks. Text, Markdown, Typst, and Git commits enable soft
wrapping and spelling. English is bundled; the `editor` target downloads a
checksum-verified German dictionary explicitly. `:checkhealth dotfiles` reports
which shared tools are available and which installer profile supplies them.

Interactive shells prefer better tools under familiar names when they exist:
`vi` and `vim` open Neovim (or `vi` opens Vim without it), `top` opens btop (or
htop), `tree` uses eza, and `df`, `du`, and `free` print human-readable sizes.
On macOS, `rm` moves files to the Trash with `/usr/bin/trash` while keeping rm's
usual flags and its checks for missing files and directories. `command NAME`
always reaches the original, e.g. `command rm` to delete permanently or
`command vim` for the Vim fallback; scripts and `$EDITOR` are unaffected.
Missing eza leaves ordinary ls aliases, missing Atuin leaves Bash history, and
missing Starship leaves the shell prompt. Pixi completions are generated only
by the `tools` target, never by shell startup.

On every host, the installer links `~/.ssh/config` to `ssh/config`, which holds
only shared client defaults: keepalives, keychain use, and connection reuse
(`ControlMaster auto`, sockets at `~/.ssh/cm-%C`, kept for 10 minutes). Agent
forwarding is off by default, even where a system-wide SSH config enables it. Host entries are private and are not tracked: put
them in `~/.config/dotfiles/local/ssh/*.conf`, which the shared file includes first,
and enable `ForwardAgent` only for hosts that need it. The include path is fixed
at `~/.config` because SSH does not read `XDG_CONFIG_HOME`. An existing
`~/.ssh/config` is kept unless `--backup` is supplied. OpenSSH ignores a config
that others can write, and Git does not track those permission bits: a pull
that changes `ssh/config` rewrites it with the current umask, which is `002` on
some sites. Every `dots link` (also part of `install` and `update`) therefore
removes group/other write from `ssh/config` and `dotfiles/local/ssh/*.conf`,
keeping stricter modes. After a plain `git pull`, run `dots link`.

VS Code Remote-SSH starts the remote login shell (`ssh -T HOST`) and types its
setup into it one line at a time, leaving input open. Fish, the login shell on
`office`, runs piped input only once it ends, so VS Code timed out. The shared
config therefore gives connections from Remote-SSH, recognised by the
`VSCODE_SSH_ASKPASS_HANDLE` variable it sets, `RemoteCommand sh`, and the
tracked VS Code settings enable `remote.SSH.enableRemoteCommand` so that it is
used. Other SSH sessions keep the login shell, and jumps (`ssh -W`) ignore it.

### tmux and remote agents

`tmux/tmux.conf` keeps long-running terminal programs, Claude Code and Codex
especially, alive on a remote machine while the laptop sleeps, roams, or shuts
down. Each layer has one job: Kitty tabs are the session list, one tab per
`host:project` tmux session; tmux windows inside a session hold its tasks
(`claude`, `nvim`, a shell); Neovim splits hold files. Avoid Kitty splits, which
duplicate tmux panes and do not survive a disconnect. Attach from any
interactive Bash or Fish shell:

```sh
tm office flavines # session "flavines" on an SSH host, created on first use
tm office          # pick one of office's sessions with fzf, or type a new name
tm                 # the same picker for local sessions
```

A HOST that names this machine's own host layer (`DOTFILES_HOST`) is local, so
`tm office` on office itself attaches without SSH.

tmux titles the Kitty tab `host:session`. Closing a session's last window
detaches (tmux's default) and returns the tab to its shell, rather than switching
it to another project's session that may already have a tab of its own. On
macOS, Cmd+Shift+O opens a new Kitty tab running `tm office`; that tab closes
when you detach; on office itself it lists the local sessions. After a laptop
restart, open a tab per project again that way.

When the connection drops, e.g. while the laptop sleeps, `tm` reconnects to the
same session every 3 seconds until the host is reachable again; Ctrl+C stops it.
Only a lost connection (ssh exit status 255) after at least 10 seconds of use
counts as a drop, so a mistyped host or a failed login still ends with an error.
The attach uses its own SSH connection rather than the shared one from
`ControlMaster`, which may be stale after sleep; SSH keepalives detect the drop
within about 45 seconds.

Claude Code on `office` notifies with a terminal bell
(`preferredNotifChannel: terminal_bell` in that host's Claude settings), because
tmux passes bells through reliably but not Kitty's own notification sequences.
tmux forwards the bell from any window, and Kitty marks the tab with 🔔 and
bounces the Dock icon when the tab is not focused; the audio bell stays off.

The remote side runs under `sh`, independent of the host's login shell. It adds
Homebrew and `~/.local/bin` to PATH and falls back to `TERM=xterm-256color` when
the host lacks Kitty's terminfo. The prefix is Ctrl+Space; Ctrl+B is Claude
Code's background shortcut and Ctrl+A is start-of-line. Press the prefix twice
to reach a tmux nested inside another, for example `tm office` from a local tmux.

| Key (after prefix) | Action |
| --- | --- |
| `\|` / `-` / `c` | Split side by side / stacked / new window, in the current directory |
| `h` `j` `k` `l` | Select pane, like Neovim's Ctrl+h/j/k/l |
| `H` `J` `K` `L` | Resize pane (repeatable) |
| `d` / `s` | Detach / choose session |
| `[` then `v`, `y` | Copy mode with vi keys; `y` copies to the local clipboard |
| `r` | Reload the configuration |

The configuration enables what Claude Code needs inside tmux: extended keys
(Shift+Enter), OSC 52 clipboard over SSH, passthrough for notifications, focus
events, and a short escape time. Newer options are set quietly, so an older site
tmux still loads the file. tmux reads `$XDG_CONFIG_HOME/tmux/tmux.conf` from
version 3.1; older cluster versions, which read only `~/.tmux.conf`, keep their
defaults. On macOS new panes open Fish, like Kitty; Linux keeps the login shell.
The Ayu Light status line and the tab title start with the host: the selected
`dots host` layer (e.g. `office`), otherwise the machine's host name. Rename it,
or add other private settings, in `dotfiles/local/tmux.conf`, e.g.
`set -g @host laptop`.

To steer such a session from the Claude desktop app, web, or phone as well, use
Remote Control. It is on for all sessions on `office` through that host's
tracked Claude settings (see [Colors](#colors) for the settings layers); elsewhere,
run `/remote-control` (`/rc`) in a session. A
session survives disconnects, not a reboot of the host: after one, `claude
--continue` resumes the saved conversation.

`sjobs/config.toml` lists the cluster path prefixes that `sjobs` (0.7 or later)
shortens. The Slurm host is not in that file, because the cluster reads the same
checkout: the macOS environment hooks set `SJOBS_HOST=marc3a` unless it is
already set, and on the cluster `sjobs` uses the local `squeue`. `sjobs` itself is a
Pixi global; `dots update tools` also runs `pixi global update sjobs` when that
environment is installed (`packages` updates it with every other Pixi global).

Use `btop` for interactive resource monitoring on macOS; the CLI Homebrew profile
installs it, and `top` opens it. Apple's privileged `top` cannot use Kitty's user
terminfo; `command top` still runs it. On servers, `top` opens htop when btop is
missing. If a remote host does not recognize `xterm-kitty`, connect with
`kitten ssh server` to install Kitty's terminfo automatically; a local replacement
for `top` does not change the remote terminal database.

### Zotero and Claude Code

Zotero itself is a cask in `brew/workstation.Brewfile`. The `zotero` target adds
[zotero-mcp](https://github.com/54yyyu/zotero-mcp) so Claude Code can search,
read, and annotate the library:

```sh
dots install zotero
dots outdated zotero   # offline: environment, links, Claude registration
```

zotero-mcp is published only on PyPI, so it comes from a locked Pixi workspace
in `dotfiles/zotero-mcp/` rather than uv or pipx. Setup copies that manifest and
lock to `$XDG_DATA_HOME/dotfiles/zotero-mcp/`, installs it with
`pixi install --frozen`, and links `zotero-mcp` and `zotero-cli` into
`~/.local/bin`. It then registers a user-scope `zotero` server in Claude Code
using the local API (`ZOTERO_LOCAL=true`). An existing `zotero` entry is kept, so
switching to web-API credentials by hand is safe. The base package is
installed without the heavy `[semantic]` extra (chromadb, PyTorch). The server
role skips the target.

Change the version deliberately by editing the pin in `pixi.toml`, then run
`pixi update --manifest-path dotfiles/zotero-mcp/pixi.toml` and commit the lock.
`dots update zotero` installs whatever the checked-out lock says.

Once per machine, in Zotero 7+, enable **Settings → Advanced → Allow other
applications on this computer to communicate with Zotero**. Zotero has to be
running for reads. Writes (notes, tags, annotations) on Zotero 10+ also need
`zotero-mcp authorize-local`, which stores a key in
`~/.config/zotero-mcp/config.json`. That file is git-ignored machine state.

## Colors

Ayu Light is the shared default. Kitty, Fish, Starship, Lazygit, Atuin, btop, Eza,
and fzf use the palette of the pinned `neovim-ayu` light theme: background `#F8F9FA`,
foreground `#5C6166`, selection `#D3E1F5`. Native application files hold the colors;
there is no theme generator or startup dependency. The standalone Vim/basic
Neovim theme uses the same RGB values, with approximations in 256-color terminals.

btop selects the tracked `btop/themes/ayu-light.theme` through `btop/btop.conf`.
Restart btop after updating its theme.

PyCharm uses the Light theme of the Ayu Themes plugin from the JetBrains
Marketplace, which follows the same upstream palette. IDE settings are not
tracked; only `ideavim/ideavimrc` is.

Fish applies the tracked theme to session globals on every interactive startup,
so stale universal colors cannot freeze an old theme. Private interactive hooks
still run afterward. `FZF_DEFAULT_OPTS_FILE` points to `fzf/config`; explicit
user options and private environment overrides remain available. On clusters,
the terminal palette comes from the workstation's terminal emulator over SSH.

Reload Kitty with Ctrl+Shift+F5 and open a new shell to pick up all colors.
Restart TUIs/editors after updating their configuration.

Codex CLI and Claude Code are optional native tools in the `agents` target; the
CLI core profile does not install them. On every role, `dots install` and
`dots update` then apply the tracked agent themes and shared Claude Code
settings wherever `claude` or `codex` is on PATH. To apply them alone:

```sh
~/.config/tools/setup-assistants
```

It installs the custom Ayu Light theme into `$CODEX_HOME/themes/` (default
`~/.codex/themes/`) and `~/.claude/themes/`, and sets Codex's `tui.theme`.
Claude Code's `settings.json` is also written by Claude itself (`/config`,
`/model`, permission prompts, generated auto-mode context), so it is merged
rather than linked. These layers are applied in order:

1. `dotfiles/assistants/claude-settings.json`: settings for every host (model,
   theme, auto-mode allow rules).
2. `dotfiles/hosts/<name>/claude-settings.json`: tracked host settings, e.g.
   Remote Control for all sessions on `office` only.
3. `dotfiles/local/claude-settings.json`: private, untracked settings.

Objects merge recursively, lists gain the entries they lack (host-specific
permission rules stay), and other values are replaced. Keys that no layer names,
such as generated auto-mode environment notes, stay as Claude wrote them. A
shared value changed with `/config` on one host is reset by the next update:
change it in the tracked file for every host, or in a later layer for one.
Removing an entry from a tracked list does not remove it from hosts that already
have it. Credentials, hooks, and project trust settings are not imported into this
repository. Existing files are backed up under
`~/.local/state/dotfiles/backups/assistants-*/`, unchanged files are reused, and
`CLAUDE_CONFIG_DIR` is respected when set. Claude settings need Python 3.6+;
the Codex theme needs Python 3.11+ to validate TOML and is skipped with a message
on older versions. Without Python the step is skipped. Codex's custom theme
controls syntax highlighting; Kitty supplies its terminal background. See the
[Codex theme documentation](https://learn.chatgpt.com/docs/cli-customization)
and [Claude Code theme documentation](https://code.claude.com/docs/en/terminal-config#match-the-color-theme).

## Maintenance and verification

Machines running the starting revision (`b4dcc97`) can migrate in place. Close editor sessions first
so an old process does not load a mixture of plugin versions during the update.
Use the actual checkout path if it lives outside `~/.config`:

```sh
cd ~/.config
git status --short
# Resolve tracked/untracked changes before pulling; keep private overrides in dotfiles/local/.
git -c submodule.recurse=false pull --ff-only
```

Before provisioning, select the role. On a server use
`./tools/dots role server`; on a workstation the default is suitable. Then run:

```sh
./tools/dots update --no-pull --backup
```

The first pull bootstraps `dots`, which was absent from the starting
revision. `--no-pull` applies that checkout immediately. `--backup` migrates an
old symlinked XDG `git/` directory into a real directory with a linked config;
it also preserves any other conflicting files before replacing them. Review
installer `skip:` messages when omitting `--backup`. Existing host selection
and `dotfiles/local/` files are retained; there is no need to repeat `--host`.

`tools` updates CLI core and regenerates cached completions. `editor` updates
Neovim and editor dependencies, restores the exact plugin commits, and compiles
the role's shared parsers. Server roles omit Python and Typst at both stages.
Old parser directories are preserved in state backups.
`agents` updates the two optional coding CLIs; native login/configuration and
the separately applied agent themes remain as described above. Leave `editor`
or `agents` out of a machine's targets where those features are not wanted. The removed
Vim submodule is no longer used or fetched; leftover submodule directories and
Git metadata can be reviewed and removed separately.

Linux tool ownership rules still apply. An older working Neovim supplied by
the site or installed outside this tool manager is preserved. Full editor
provisioning requires 0.12+; use a supported site module, or explicitly preview
and adopt an eligible user installation:

```sh
./tools/dots adopt --check nvim
./tools/dots adopt nvim
./tools/dots update --no-pull editor
```

Site/system binaries are protected even with `dots adopt`. Vim and older Neovim
remain usable as the basic fallback. `DOTFILES_NVIM_MODE=basic nvim` also opens
the fallback while repairing an incomplete full-editor update.

### Updates

```sh
dots outdated            # fetch; list incoming commits and available updates
dots update              # pull, relink, update this machine's default targets
dots update editor rg    # just these targets and tools
dots link                # configuration links only
dots status              # role, host, default targets, checkout state
dots targets tools editor packages   # change this machine's defaults
dots targets default     # back to the role default
```

| Target | Updates |
|---|---|
| `tools` | CLI core and cached shell completions |
| `editor` | Neovim tools, pinned plugins, parsers, spelling |
| `agents` | Codex CLI and Claude Code |
| `vscode` | declared VS Code extensions and settings (workstations) |
| `zotero` | locked zotero-mcp server and its Claude Code entry (workstations) |
| `packages` | every package of the user-level package managers found |
| `appstore` | Mac App Store apps (sudo) |
| `os` | OS updates (sudo, never restarts) |
| `all` | `tools editor agents vscode zotero packages` |

Tool names such as `rg` or `claude` select single tools. When no targets are
named, `update`, `outdated`, and `install` use the machine's defaults from the
ignored `dotfiles/local/targets` file, set with `dots targets`. Without that
file the role decides: `all` on workstations, `tools editor packages` on
servers. The role also determines whether Python and Typst belong to the
`tools` and `editor` targets.

Every `update` pulls first. Git uses the current branch's configured upstream
and requires a clean checkout with no local-only commits; updates fast-forward
without merging or rebasing local work, and submodules are left alone. After a
successful pull, `dots` executes the newly checked-out version of itself.
`--no-pull` applies the current checkout, local changes included, and `--backup`
preserves and replaces conflicting configuration entries. `dots outdated`
fetches refs and runs each target's preview; it leaves HEAD, configuration,
packages, and plugins unchanged, though Homebrew refreshes its package index.
Homebrew's index is refreshed once per run, not once per target.

A failed pull stops everything. After that, a failed step is reported and the
remaining steps still run; the summary lists what failed and `dots` exits
nonzero. Fix the reported issue and rerun `dots update --no-pull` with the
same targets. Private configuration and per-tool backup policies remain in the
underlying steps. `dots` runs only when invoked; shell and editor startup stay
offline.

`packages` upgrades every package of the user-level package managers on the
machine: Homebrew formulae and casks, all Pixi globals, global npm packages
(except `npm`/`corepack`, which belong to Node), uv tools, pipx, rustup,
`cargo install-update`, and fisher. Absent managers are skipped, and upgrades
run without confirmation prompts (`brew upgrade --yes`). `appstore` and `os`
need sudo and are never part of `all`; `os` installs `softwareupdate`, apt, or
dnf updates with `--agree-to-license`, `--yes`, or `--assumeyes`, and never
restarts. With the server role (clusters), only stacks under `$HOME` are
updated: Homebrew and npm run only when installed there, and `appstore` and
`os` never run, even when requested.

### Verification

Verify changes locally with:

```sh
python3 ~/.config/tests/check_dotfiles.py
```

The tests use disposable home directories and offline fixtures to check
installation/backups, configuration precedence, quiet noninteractive startup,
PATH handling, tool reuse, checksum failure recovery, and editor fallbacks.
They also exercise local Git remotes, self-update previews, migration from the
original installer, profile selection, and refusal to overwrite local work.
Python is needed only for tests, not shell startup or package installation.
After provisioning the full editor, test a Neovim upgrade against its plugins,
installed parser binaries, filetypes, formatting, and file saving with:

```sh
cd ~/.config
nvim --headless -i NONE -c "lua dofile('tests/check_nvim.lua')"
# With editor tools and spelling provisioned:
nvim --headless -i NONE -c "lua dofile('tests/check_languages.lua')"
# Real Typst build/preview; agent launches are mocked:
nvim --headless -i NONE -c "lua dofile('tests/check_workflows.lua')"
# Server role: verify Python/Typst stay inactive even if the tools are installed:
DOTFILES_ROLE=server nvim --headless -i NONE -c "lua dofile('tests/check_server.lua')"
```

The editor check uses and removes its own temporary files.

GitHub Actions runs the offline suite and explicitly provisions the full editor
with parsers and Typst build/preview tools on macOS, Linux x86_64, and Linux aarch64. The Linux jobs download
the manifest's exact Neovim archives and verify their checksums before executing
them. The workflow uses a disposable home and fails if provisioning changes the
plugin lockfile. Its first hosted run occurs after the workflow is pushed.

### Version pins

Pins are snapshots for reproducible setup, not a requirement to downgrade every
machine to the same version. Linux reuses working site/system tools; Homebrew
formulae are unpinned. Keep immutable release URLs and SHA-256 checksums together
so offline archives can be verified without trusting a moving `latest` download.

| Pin | Purpose and update policy |
| --- | --- |
| `tools/linux-releases.txt` | Verified fallback downloads. Update ordinary tools to reviewed stable releases; test the executable and shell/editor integration. |
| Linux x86_64 Neovim 0.12.5 | Compatibility hold: the latest [older-glibc build](https://github.com/neovim/neovim-releases) was tested on marc3a's glibc 2.28. Lift this hold only after testing a replacement on the cluster. |
| `nvim/lazy-lock.json` | Keep exact plugin commits so all machines restore the same setup. Refresh deliberately with `:Lazy update`, then run the editor/language checks before sharing the new lockfile. |
| Tree-sitter `main` commit | Uses the supported Neovim 0.12 API. Update the pinned plugin and parser binaries together through explicit provisioning. |
| Linux Tree-sitter CLI package | Pins a conda-forge build compatible with glibc 2.17+. Pixi resolves its C runtime in a private environment; the upstream Linux binaries currently require glibc 2.39. |
| Vendored `bash-preexec` 0.7.0 | Keeps history hooks offline and supports Bash 3.2 through 5.3. Review the diff against the [exact upstream revision](https://github.com/rcaloras/bash-preexec/blob/d866eeefdb8dfce075cbd4e37dc73c4deb4b0bd2/bash-preexec.sh) when updating. |
| German spelling checksum | Validates the downloaded dictionary. Its upstream URL is mutable, so an upstream change must fail verification until the new contents/checksum are reviewed. |
| CI action commits | Keep full commit SHAs for the action code executed by CI; the release comments identify which upstream tags to review for updates. |

The plugin lockfile is sufficient to choose versions; there is no additional
global stable-tag filter. This avoids trapping plugins on old release tags when
their maintained code lives on a branch. The supported full configuration uses
Neovim 0.12+; older editor versions use the basic fallback.

The root `.gitignore` is an allowlist because this checkout can also be the live
XDG directory. Unmanaged application data, private overrides, and generated
completions stay out of Git. `nvim/lazy-lock.json` pins the plugin setup.
JetBrains IDEs use `ideavim/ideavimrc`, which mirrors the Neovim options and
leader mappings with IDE actions; no submodule or IdeaVim plugin download is
needed.
