#!/bin/bash
# Symlink dotfiles into place. Safe to re-run (idempotent).

DOTFILES="$HOME/.dotfiles"

# Home-level files
ln -s -f "$DOTFILES/homebrew/Brewfile" ~/Brewfile
ln -s -f "$DOTFILES/homebrew/Brewfile.linux" ~/Brewfile.linux
ln -s -f "$DOTFILES/git/.gitconfig" ~/.gitconfig
ln -s -f "$DOTFILES/tmux/.tmux.conf" ~/.tmux.conf

# Agent config (the agents submodule). AGENTS.md is the global instruction file
# shared by Claude Code, Codex and Antigravity (agy). Claude's settings.json is
# merged into a real local file (shared defaults + managed hooks; see
# agents/bin/sync-claude-settings); its SessionStart hook pulls this submodule
# each launch so all three stay current with the remote. bin/agent-note is the agents' shared progress log.
# A pre-existing real file (not a symlink) is moved aside to *.bak, not clobbered.
link_keep() {  # link_keep SRC DEST
  if [ -e "$2" ] && [ ! -L "$2" ]; then mv "$2" "$2.bak" && echo "Moved existing $2 to $2.bak"; fi
  ln -s -f "$1" "$2"
}
if [ -f "$DOTFILES/agents/AGENTS.md" ]; then
  CODEX_DIR="${CODEX_HOME:-$HOME/.codex}"
  mkdir -p ~/.claude "$CODEX_DIR" ~/.gemini ~/.local/bin
  link_keep "$DOTFILES/agents/AGENTS.md" ~/.claude/CLAUDE.md
  # settings.json is merged, not linked: Claude writes machine-local state into it.
  python3 "$DOTFILES/agents/bin/sync-claude-settings" || echo "Warning: Claude settings merge failed."
  link_keep "$DOTFILES/agents/AGENTS.md" "$CODEX_DIR/AGENTS.md"
  link_keep "$DOTFILES/agents/AGENTS.md" ~/.gemini/AGENTS.md
  link_keep "$DOTFILES/agents/bin/agent-note" ~/.local/bin/agent-note
  link_keep "$DOTFILES/agents/bin/agents-sync" ~/.local/bin/agents-sync
else
  echo "agents/ submodule not populated; run 'git submodule update --init' then re-run."
fi

# nvitop wrapper (keeps the MEM/UTL bar column in narrow panes; see nvitop/nvitop).
# Needs only `uv` at runtime; ~/.local/bin is on PATH via zsh/.zshrc.
mkdir -p ~/.local/bin
ln -s -f "$DOTFILES/nvitop/nvitop" ~/.local/bin/nvitop

# zsh (still the login shell; fish/nushell are opt-in via `fish`/`nu`)
ln -s -f "$DOTFILES/zsh/.zshrc" ~/.zshrc
ln -s -f "$DOTFILES/zsh/.zshenv" ~/.zshenv

# ~/.config apps.
# Note: for whole-dir symlinks use `ln -sfn` — without -n, `ln -sf` of a
# directory onto an existing dir (or dir-symlink) nests inside it instead of
# replacing it, which breaks re-runs. Elsewhere, symlink individual files into
# real dirs where the app writes its own state alongside the config.
mkdir -p ~/.config
ln -s -f -n "$DOTFILES/nvim" ~/.config/nvim
ln -s -f "$DOTFILES/starship.toml" ~/.config/starship.toml

# fastfetch
mkdir -p ~/.config/fastfetch
ln -s -f "$DOTFILES/fastfetch/config.jsonc" ~/.config/fastfetch/config.jsonc

# ghostty terminal (+ custom themes referenced by the config)
mkdir -p ~/.config/ghostty/themes
ln -s -f "$DOTFILES/ghostty/config" ~/.config/ghostty/config
for gtheme in "$DOTFILES"/ghostty/themes/*; do
  ln -s -f "$gtheme" ~/.config/ghostty/themes/"$(basename "$gtheme")"
done

# bat — config for auto light/dark (Catppuccin Latte/Mocha ship built-in in bat).
mkdir -p ~/.config/bat
ln -s -f "$DOTFILES/bat/config" ~/.config/bat/config

# fish — symlink config.fish and each function file individually (fish writes
# its own state into ~/.config/fish, so the directories stay real).
mkdir -p ~/.config/fish/functions
ln -s -f "$DOTFILES/fish/config.fish" ~/.config/fish/config.fish
for f in "$DOTFILES"/fish/functions/*.fish; do
  [ -e "$f" ] && ln -s -f "$f" ~/.config/fish/functions/
done

# nushell — config dir differs by OS (macOS: Library/Application Support;
# Linux: ~/.config), so ask nu where it wants its files. Symlink individual
# files (nu writes history etc. into that dir).
if command -v nu >/dev/null 2>&1; then
  NU_CFG="$(nu --no-config-file -c '$nu.default-config-dir' 2>/dev/null)"
  if [ -n "$NU_CFG" ]; then
    mkdir -p "$NU_CFG"
    ln -s -f "$DOTFILES/nushell/config.nu" "$NU_CFG/config.nu"
    ln -s -f "$DOTFILES/nushell/env.nu" "$NU_CFG/env.nu"
    # Generate starship + atuin init into nushell's vendor autoload dir.
    nu "$DOTFILES/nushell/gen-integrations.nu" 2>/dev/null || true
  fi
else
  echo "nushell not installed yet; skipping nu config symlinks (re-run after 'brew bundle')."
fi
