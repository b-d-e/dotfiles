# >>> dotfiles: launch fish for interactive shells (no chsh needed) >>>
# fish is the intended interactive shell, but on managed/enterprise hosts chsh
# often can't change the login shell from zsh to fish. This tracked zshrc is
# symlinked to ~/.zshrc by symlinks.sh, so a zsh *login* shell (e.g. `ssh rod`)
# reaches here and hands off to fish when it's installed. zsh remains the
# fallback if fish is absent. Runs before oh-my-zsh so the handoff is fast.
# (Mirrors the bash rc-guard in bootstrap.sh's add_fish_exec_guard.)
if [[ -z "${__DOTFILES_FISH_LAUNCHED:-}" ]] && [[ -o interactive ]]; then
  export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"
  if [[ -z "${FISH_VERSION:-}" ]] && command -v fish >/dev/null 2>&1; then
    export __DOTFILES_FISH_LAUNCHED=1
    exec fish
  fi
fi
# <<< dotfiles: launch fish for interactive shells <<<

# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH

# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time Oh My Zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
ZSH_THEME="robbyrussell"

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
# HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
# zstyle ':omz:update' mode auto      # update automatically without asking
# zstyle ':omz:update' mode reminder  # just remind me to update when it's time

# Uncomment the following line to change how often to auto-update (in days).
# zstyle ':omz:update' frequency 13

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# You can also set it to another string to have that shown instead of the default red dots.
# e.g. COMPLETION_WAITING_DOTS="%F{yellow}waiting...%f"
# Caution: this setting can cause issues with multiline prompts in zsh < 5.7.1 (see #5765)
# COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
# HIST_STAMPS="mm/dd/yyyy"

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(git)

# Put brew on PATH early (macOS: /opt/homebrew or /usr/local; Linux: linuxbrew),
# then paint the system-info banner up front so it appears immediately while
# oh-my-zsh finishes loading below (oh-my-zsh's compinit is ~200ms; fastfetch ~10ms).
for _brew in /home/linuxbrew/.linuxbrew/bin/brew /opt/homebrew/bin/brew /usr/local/bin/brew; do
  [[ -x $_brew ]] && eval "$("$_brew" shellenv)" && break
done
unset _brew

# system info banner (config: ~/.config/fastfetch/config.jsonc)
command -v fastfetch >/dev/null && fastfetch

source $ZSH/oh-my-zsh.sh

# User configuration

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Preferred editor for local and remote sessions
# if [[ -n $SSH_CONNECTION ]]; then
#   export EDITOR='vim'
# else
#   export EDITOR='nvim'
# fi

# Compilation flags
# export ARCHFLAGS="-arch $(uname -m)"

# Set personal aliases, overriding those provided by Oh My Zsh libs,
# plugins, and themes. Aliases can be placed here, though Oh My Zsh
# users are encouraged to define aliases within a top-level file in
# the $ZSH_CUSTOM folder, with .zsh extension. Examples:
# - $ZSH_CUSTOM/aliases.zsh
# - $ZSH_CUSTOM/macos.zsh
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"
alias vim="nvim"

# Modern CLI replacements (only if installed).
if command -v eza >/dev/null; then
  alias ls="eza --icons --group-directories-first"
  alias ll="eza -l --icons --git --group-directories-first"
  alias la="eza -la --icons --git --group-directories-first"
  alias lt="eza --tree --level=2 --icons"
fi
command -v bat >/dev/null && alias cat="bat"
# Agent CLIs: kick off a background, rate-limited sync of agent config + notes
# (agents/bin/agents-sync), then run the tool. Claude does this via its SessionStart hook.
_agents_sync() { command -v agents-sync >/dev/null 2>&1 && (agents-sync >/dev/null 2>&1 &); }
unalias codex agy 2>/dev/null
codex() { _agents_sync; command codex --approve-for-me "$@"; }
agy() { _agents_sync; command agy "$@"; }

# zoxide: smarter `cd` (adds `z` / `zi`).
command -v zoxide >/dev/null && eval "$(zoxide init zsh)"

# fzf: Ctrl-R history, Ctrl-T files, Alt-C cd. Also backs zoxide's `zi`.
command -v fzf >/dev/null && source <(fzf --zsh)

# Added by LM Studio CLI (lms)
export PATH="$PATH:/Users/shil6499/.lmstudio/bin"
# End of LM Studio CLI section

eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"

