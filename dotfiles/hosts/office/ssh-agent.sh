#!/bin/sh
# office's own SSH agent on a fixed socket, run by launchd
# (launchd/dotfiles.ssh-agent.plist). Agents in tmux outlive the SSH login
# that started them, and with it any forwarded agent; this one stays. It
# holds the passphrase-less ~/.ssh/id_ed25519_agents, which GitHub, marc3a,
# and anny accept. `ssh-add` other keys to it by hand when needed.
set -eu
sock=$HOME/.ssh/agent.sock
key=$HOME/.ssh/id_ed25519_agents
rm -f "$sock"
/usr/bin/ssh-agent -D -a "$sock" &
agent=$!
trap 'kill "$agent" 2>/dev/null' TERM INT HUP
tries=0
while [ ! -S "$sock" ] && [ "$tries" -lt 50 ]; do sleep 0.1; tries=$((tries + 1)); done
if [ -r "$key" ]; then SSH_AUTH_SOCK=$sock /usr/bin/ssh-add -q "$key" || :; fi
wait "$agent"
