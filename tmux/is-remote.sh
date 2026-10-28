#!/bin/sh
# Exit successfully for remote hosts. RunPod's proxy and user switches can
# discard SSH variables, so also recognise its pod ID or machine marker file.
# Set DOTFILES_REMOTE=1 (remote) or =0 (local) before starting tmux to override.
case "${DOTFILES_REMOTE:-}" in
    1) exit 0 ;;
    0) exit 1 ;;
esac

[ -n "${SSH_CONNECTION:-}${SSH_CLIENT:-}${SSH_TTY:-}${RUNPOD_POD_ID:-}" ] ||
    [ -f /etc/runpod.txt ]
