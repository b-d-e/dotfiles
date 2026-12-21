# dotfiles

`b-d-e`'s dotfiles

![ghostty running fish with the fastfetch banner and starship prompt on the Catppuccin Latte theme](assets/ghostty.png)

### Pre-Requisites

Installed:
- `zsh` shell
- `homebrew` 
- `github` creds setup

### Installation 

#### __with__ sudo

```bash
git clone --recursive git@github.com:b-d-e/dotfiles.git ~/.dotfiles && cd .dotfiles && sh bootstrap.sh
```

You may be asked to enter your password several times.

The `--recursive` clone pulls in (over SSH) the [`agents`](https://github.com/b-d-e/agents)
submodule: global agent instructions (`AGENTS.md`), which `symlinks.sh` links to
`~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md` and `~/.gemini/AGENTS.md`, plus
`agent-note` in `~/.local/bin`.

#### __without__ sudo (shared clusters, managed hosts)

```bash
sh bootstrap.sh --no-sudo
```

Installs everything in userspace — no root, no Homebrew:

- CLI stack via `cargo install` (`starship`, `eza`, `bat`, `ripgrep`, `fd`,
  `zoxide`, `atuin`, `nushell`) — compiled from source, so the first run is slow.
- `neovim` + `fastfetch` from prebuilt tarballs into `~/.local`.
- fish is made the interactive shell via an `exec fish` guard appended to
  `~/.bashrc`/`~/.profile` (no `chsh`, no `/etc/shells`). The guard is
  loop-safe and only fires for interactive sessions once fish is on `PATH`.
- `--no-sudo` is auto-enabled if `sudo` isn't installed. Even in normal mode, a
  failed `chsh` (common on managed Macs) falls back to the same rc guard.

`fish` and `tmux` have no clean no-root binary, so the installer pulls them from
`conda-forge`: it reuses an existing `conda`/`mamba`/`micromamba`, or bootstraps
[`micromamba`](https://mamba.readthedocs.io/en/latest/user_guide/micromamba.html)
(a single static binary — no Python, no shell hook) into `~/.local`, installs
into a self-contained prefix, and symlinks the binaries onto `PATH`. If every
route fails it prints exact manual steps. The fish guard activates once fish is
on `PATH`.

### Shells

`fish` is the default login shell (bootstrap runs `chsh`). `zsh` and `nushell`
are installed and configured too — `zsh`'s config is kept as a fallback
(`chsh -s "$(command -v zsh)"`); try `nushell` by just typing `nu`.

All three share the [starship](https://starship.rs) prompt (`starship.toml`)
and, where supported, [atuin](https://atuin.sh) history. The prompt needs a
Nerd Font — `font-jetbrains-mono-nerd-font` (Brewfile on macOS; auto-downloaded
on Linux) — which the tracked `ghostty/config` selects for the terminal.

- `fastfetch` shows a system-info banner on new shells (`fastfetch/config.jsonc`).

**Theme:** Catppuccin, auto day/night. `ghostty` follows the macOS light/dark
appearance (`Latte` ⇄ `Mocha`, with a softened light background — see
`ghostty/themes/Catppuccin Latte Soft`); `eza` and `starship` draw with the terminal's
ANSI palette so they follow along; `bat` matches via `bat/config`
(`--theme=auto:system`).

### CLI stack

Shared across all three shells (installed via the Brewfiles):

- [`zoxide`](https://github.com/ajeetdsouza/zoxide) — smarter `cd` (`z` / `zi`)
- [`eza`](https://github.com/eza-community/eza) — modern `ls` (`ls`/`ll`/`la`/`lt`, with icons + git status)
- [`bat`](https://github.com/sharkdp/bat) — `cat` with syntax highlighting
- [`ripgrep`](https://github.com/BurntSushi/ripgrep) — fast recursive search (`rg`)
- [`fzf`](https://github.com/junegunn/fzf) — fuzzy finder: `Ctrl-R` history, `Ctrl-T` files, `Alt-C` cd (also backs zoxide's `zi`)
- [`fd`](https://github.com/sharkdp/fd) — fast, friendly `find`

- `nvitop` — wrapper around [`nvitop`](https://github.com/XuehaiPan/nvitop) (`nvitop/nvitop`, symlinked to `~/.local/bin`). Runs via `uv run --script` (pinned version, no install needed); below 100 cols it collapses the GPU table column by column (least useful first) so the MEM/UTL bars stay visible down to ~30 cols, and lifts the stock 79-col floor to 20. `NVITOP_NO_ELIDE=1` or `uvx nvitop` for stock.

### AI CLIs

`bootstrap.sh` installs the [OpenAI Codex CLI](https://developers.openai.com/codex/cli)
via its official standalone installer (`utils/install-codex.sh`): a userspace
binary in `~/.local/bin`, so it needs no root and works in `--no-sudo` mode too.
Re-running bootstrap upgrades it. The install is non-interactive and never
fatal — a failure warns and bootstrap carries on.

Because `~/.local/bin` is already on `PATH` in all three shells, no shell config
is touched (in particular the installer doesn't append a `PATH` block to
`~/.zshrc`, which is a symlink into this repo). Sign in once per machine with
`codex login`; auth lives in `~/.codex/auth.json` and is deliberately untracked.
Skip the install with `DOTFILES_SKIP_CODEX=1`, or relocate it with
`CODEX_INSTALL_DIR`. A `codex` already installed by brew/npm is left alone —
remove it if you'd rather have one copy, since `PATH` order decides which runs.

Claude Code, Codex and Antigravity (`agy`) share one global instruction file,
`AGENTS.md`, from the [`agents`](https://github.com/b-d-e/agents) submodule (see
Installation above). Agents log one-line progress notes with `agent-note`;
setting up a host's notes log is described in that repo's README.

### Neovim

[AstroNvim](https://astronvim.com) v4 (`nvim/`, symlinked to `~/.config/nvim`);
plugins are pinned in `nvim/lazy-lock.json`.

**Markdown preview** — [`peek.nvim`](https://github.com/toppair/peek.nvim) renders
the current buffer live (KaTeX + mermaid) in a webview window: `<Leader>mp` toggles
it, or `:PeekOpen` / `:PeekClose`. Needs `deno` (Brewfile); lazy builds the preview
app on install.

On macOS the preview opens centred and takes focus, so `nvim/scripts/peek-tile.js`
tiles the terminal and the preview as halves of the current screen and hands focus
back, putting the terminal where it was on close. It drives the accessibility API,
so the terminal needs Accessibility permission (System Settings → Privacy &
Security → Accessibility). Note these are tiled windows on the desktop, not a
native fullscreen Split View — macOS exposes no API for pairing two windows into
one fullscreen Space, so a fullscreen terminal drops out of fullscreen while the
preview is up and returns to it afterwards. Tweak the `tile` table at the top of
`nvim/lua/plugins/peek.lua` to change the split ratio or turn the behaviour off.
