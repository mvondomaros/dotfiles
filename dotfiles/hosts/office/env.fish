# Homebrew and shared defaults already configure this Mac.
# Use office's own agent (ssh-agent.sh), not one forwarded by the SSH login.
test -S $HOME/.ssh/agent.sock; and set -gx SSH_AUTH_SOCK $HOME/.ssh/agent.sock
