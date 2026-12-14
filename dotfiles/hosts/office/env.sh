# Environment shared by every node using this host/cluster profile.
# Use office's own agent (ssh-agent.sh), not one forwarded by the SSH login.
if [ -S "$HOME/.ssh/agent.sock" ]; then export SSH_AUTH_SOCK="$HOME/.ssh/agent.sock"; fi
