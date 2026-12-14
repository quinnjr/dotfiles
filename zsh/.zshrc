# Interactive shells. Shared across hosts: every optional tool is guarded so a
# host only loads what it has installed.

typeset -U path fpath

# ── Plugins: zplug, with oh-my-zsh loaded through it ─────────────────────────
# oh-my-zsh settings, read by its libs
ZSH_CACHE_DIR="$XDG_CACHE_HOME/zsh/oh-my-zsh"
[[ -d "$ZSH_CACHE_DIR/completions" ]] || mkdir -p "$ZSH_CACHE_DIR/completions"
ENABLE_CORRECTION="true"
COMPLETION_WAITING_DOTS="true"

# Own completion functions; must be on fpath before compinit.
fpath+=("$XDG_DATA_HOME/zsh/functions" "$ZSH_CACHE_DIR/completions")
# Generated completions from tools that install their own (e.g. `bun completions`
# writes _bun here when the directory exists)
[[ -d "$XDG_DATA_HOME/zsh-completions" ]] || mkdir -p "$XDG_DATA_HOME/zsh-completions"
fpath+=("$XDG_DATA_HOME/zsh-completions")
[[ -d "$BUNENV_ROOT/completions" ]] && fpath+=("$BUNENV_ROOT/completions")

if [[ -f "$ZPLUG_HOME/init.zsh" ]]; then
  source "$ZPLUG_HOME/init.zsh"
  # oh-my-zsh's own scripts (omz command, some plugins) expect $ZSH
  export ZSH="$ZPLUG_REPOS/robbyrussell/oh-my-zsh"

  zplug 'zplug/zplug', hook-build:'zplug --self-manage'

  # oh-my-zsh: all of its libs, the plugins below and the theme
  zplug 'lib/*', from:oh-my-zsh
  omz_plugins=(
    'plugins/colored-man-pages'
    'plugins/command-not-found'
    'plugins/extract'
    'plugins/git'
    'plugins/git-extras'
    'plugins/git-flow-avh'
    'plugins/gitignore'
  )
  for plugin in $omz_plugins; do
    zplug $plugin, from:oh-my-zsh
  done
  unset plugin omz_plugins
  zplug 'themes/gallifrey', from:oh-my-zsh, as:theme

  zplug 'quinnjr/zsh-claude-bedrock'
  zplug 'b4b4r07/enhancd', use:init.sh
  zplug 'Tarrasch/zsh-autoenv'
  zplug 'zsh-users/zsh-completions'
  zplug 'zsh-users/zsh-autosuggestions'
  zplug 'zsh-users/zsh-syntax-highlighting', defer:2

  if ! zplug check; then
    zplug install
  fi
  zplug load

  # Make enhancd fall back to builtin cd when there's no TTY
  # (interactive filters like fzf/fzy require a terminal)
  if (( ${+functions[__enhancd::cd]} )); then
    functions[__enhancd::cd::orig]="${functions[__enhancd::cd]}"
    __enhancd::cd() {
      if [[ ! -t 1 ]]; then
        builtin cd "$@"
      else
        __enhancd::cd::orig "$@"
      fi
    }
  fi
else
  print -u2 "zshrc: zplug not found at $ZPLUG_HOME (run \$DOTFILE_DIR/init.sh)"
  autoload -Uz compinit && compinit -d "$XDG_CACHE_HOME/zsh/zcompdump-$ZSH_VERSION"
fi

autoload -U +X bashcompinit && bashcompinit
autoload -U add-zsh-hook is-at-least clear-scrollback-buffer load-nvm

# ── History ──────────────────────────────────────────────────────────────────
# Set after oh-my-zsh, which would otherwise override these.
HISTFILE="$XDG_STATE_HOME/zsh/history"
[[ -d "${HISTFILE:h}" ]] || mkdir -p "${HISTFILE:h}"
HISTSIZE=50000
SAVEHIST=50000
setopt appendhistory sharehistory histignorealldups extendedglob

# ── Keys and completion ──────────────────────────────────────────────────────
bindkey -e
bindkey '\e[3~' delete-char
zle -N clear-scrollback-buffer
bindkey '^L' clear-scrollback-buffer

(( $+commands[dircolors] )) && eval "$(dircolors -b)"
zstyle ':completion:*:default' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*:*:kill:*:processes' list-colors '=(#b) #([0-9]#)*=0=01;31'
zstyle ':completion:*:kill:*' command 'ps -u $USER -o pid,%cpu,tty,cputime,cmd'
zstyle -e ':completion:*:(ssh|scp|sftp|rsh|rsync):hosts' hosts \
  'reply=(${=${${(f)"$(cat {/etc/ssh_,~/.ssh/known_}hosts(|2)(N) /dev/null)"}%%[# ]*}//,/ })'

# ── SSH agent ────────────────────────────────────────────────────────────────
# Keep a working agent we already have (e.g. forwarded over SSH); otherwise
# use the systemd user agent (Arch: ssh-agent.socket, Ubuntu: openssh_agent);
# otherwise start one agent and share it across terminals.
_ssh_agent_alive() { [[ -n "$SSH_AUTH_SOCK" ]] && { ssh-add -l >/dev/null 2>&1; (( $? != 2 )); }; }
if ! _ssh_agent_alive; then
  if [[ -S "$XDG_RUNTIME_DIR/ssh-agent.socket" ]]; then
    export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/ssh-agent.socket"
  elif [[ -S "$XDG_RUNTIME_DIR/openssh_agent" ]]; then
    export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/openssh_agent"
  else
    _ssh_env="$HOME/.ssh/agent-environment"
    [[ -f "$_ssh_env" ]] && . "$_ssh_env" >/dev/null
    if ! _ssh_agent_alive; then
      echo "Initialising new SSH agent..."
      (umask 077; ssh-agent | sed 's/^echo/#echo/' >| "$_ssh_env")
      . "$_ssh_env" >/dev/null
      ssh-add
    fi
    unset _ssh_env
  fi
fi
unfunction _ssh_agent_alive
if [[ -x /usr/bin/ksshaskpass ]]; then
  export SSH_ASKPASS=/usr/bin/ksshaskpass
  export SSH_ASKPASS_REQUIRE=prefer
fi
export GPG_TTY=$TTY

# ── PATH ─────────────────────────────────────────────────────────────────────
# (N-/) keeps only directories that exist on this host.
path=(
  "$HOME/bin"(N-/)
  "$HOME/.opencode/bin"(N-/)
  "$PNPM_HOME/bin"(N-/)
  "$PNPM_HOME"(N-/)
  "$PYENV_ROOT/bin"(N-/)
  "$BUNENV_ROOT/bin"(N-/)
  "$BUN_INSTALL/bin"(N-/)
  /usr/local/cuda/bin(N-/)
  /usr/local/bin
  $path
  "$HOME/.pulumi/bin"(N-/)
  /var/lib/snapd/snap/bin(N-/)
  /snap/bin(N-/)
  /opt/dart-sdk/bin(N-/)
  /opt/mssql-tools18/bin(N-/)
)
if [[ -n "$ANDROID_HOME" ]]; then
  path+=("$ANDROID_HOME/platform-tools"(N-/) "$ANDROID_HOME/cmdline-tools/latest/bin"(N-/))
fi

# ── Language/version managers ────────────────────────────────────────────────
[[ -s "$NVM_DIR/nvm.sh" ]] && . "$NVM_DIR/nvm.sh"
[[ -s "$NVM_DIR/bash_completion" ]] && . "$NVM_DIR/bash_completion"
if (( $+commands[pyenv] )); then
  eval "$(pyenv init - --no-rehash zsh)"
  [[ -d "$PYENV_ROOT/plugins/pyenv-virtualenv" ]] && eval "$(pyenv virtualenv-init - zsh)"
fi
(( $+commands[bunenv] )) && eval "$(bunenv init -)"
# bun completions: _bun is autoloaded from $XDG_DATA_HOME/zsh-completions (on
# fpath above). This exact comment keeps `bun completions` from appending a
# source line to this file (it checks for the "# bun completions" marker).
[[ -s "$RVM_PATH/scripts/rvm" ]] && . "$RVM_PATH/scripts/rvm"

# ── Tool integrations ────────────────────────────────────────────────────────
[[ -s /usr/share/doc/find-the-command/ftc.zsh ]] && . /usr/share/doc/find-the-command/ftc.zsh
(( $+commands[direnv] )) && eval "$(direnv hook zsh)"
# Generated completion scripts are cached (generating them costs ~100ms each
# per shell) and rebuilt when the tool's binary is newer than the cache.
_cached_completion() {
  local name=$1; shift
  local cache="$XDG_CACHE_HOME/zsh/completion-$name.zsh"
  if [[ ! -s "$cache" || "${commands[$name]}" -nt "$cache" ]]; then
    "$@" >| "$cache" 2>/dev/null || { rm -f "$cache"; return; }
  fi
  . "$cache"
}
(( $+commands[ng] )) && _cached_completion ng ng completion script
(( $+commands[kubectl] )) && _cached_completion kubectl kubectl completion zsh
unfunction _cached_completion
# zoxide: frecency-based cd replacement
(( $+commands[zoxide] )) && eval "$(zoxide init zsh --cmd cd)"

# Autostart herdr in fresh terminals, attaching to the last persistent session.
# Skipped inside herdr panes (HERDR_ENV=1) and in non-TTY/dumb terminals.
# Disabled 2026-07-29.
# if [[ -z $HERDR_ENV && -t 0 && -t 1 && $TERM != dumb ]] && (( $+commands[herdr] )); then
#   exec herdr
# fi

# ── Aliases and functions ────────────────────────────────────────────────────
[[ -s "$ZSH_HOME/alias" ]] && . "$ZSH_HOME/alias"

alias gitclean='git fetch -p && git branch -vv | grep ": gone]" | awk "{print \$1}" | xargs git branch -D'
[[ -f "$HOME/.local/bin/toggle-bedrock" ]] && alias bedrock="source ~/.local/bin/toggle-bedrock"

# ripgrep: AI tools pass grep's -E (extended regexp), which rg reads as
# --encoding. ripgrep-alias handles that properly where installed; otherwise
# drop a bare -E (rg's default syntax already is extended).
if [[ -s "$XDG_DATA_HOME/ripgrep-alias/rg.sh" ]]; then
  . "$XDG_DATA_HOME/ripgrep-alias/rg.sh"
elif (( $+commands[rg] )); then
  rg() { command rg "${@:#-E}"; }
fi

# aws: `aws sll` → `aws sso login --profile lexmata-management`
# A function (not an alias) so the shorthand can sit under an existing command name.
if (( $+commands[aws] )); then
  aws() {
    if [[ "$1" == "sll" ]]; then
      shift
      command aws sso login --profile lexmata-management "$@"
    else
      command aws "$@"
    fi
  }
fi

# Advita: refresh MFA short-term AWS credentials
alias advita-login='aws-mfa --profile advita'
# Same, using the TOTP secret stored in libsecret
advita-aws-login() {
  ~/.local/bin/aws-mfa-auto --profile advita --secret "$(secret-tool lookup service aws key mfa-secret)" "$@"
}

# WSL: use the Windows adb server (which owns the USB devices). The Windows
# host IP changes across WSL restarts in NAT mode, so resolve it each shell.
WIN_ADB_EXE="/mnt/c/Users/syphn/AppData/Local/Microsoft/WinGet/Packages/Google.PlatformTools_Microsoft.Winget.Source_8wekyb3d8bbwe/platform-tools/adb.exe"
if [[ -x "$WIN_ADB_EXE" ]]; then
  export ADB_SERVER_SOCKET="tcp:$(ip route show default | awk '{print $3; exit}'):5037"
  # (Re)start the Windows adb server listening on all interfaces (-a); a server
  # started by Android Studio/Windows tools binds only to localhost.
  adb-win-restart() {
    "$WIN_ADB_EXE" kill-server >/dev/null 2>&1
    "$WIN_ADB_EXE" -a start-server >/dev/null 2>&1 && echo "Windows adb server listening on 0.0.0.0:5037"
  }
else
  unset WIN_ADB_EXE
fi

# ── Claude Code ──────────────────────────────────────────────────────────────
# claude-profile: manage Claude Code configuration profiles
if [[ -s "${XDG_DATA_HOME:-$HOME/.local/share}/claude-profile/claude-profile.sh" ]]; then
  # Source the library and wrap its claude()/claude-profile(). Claude Code's
  # shell snapshots drop every function whose name starts with a single "_",
  # so its `!` and Bash-tool shells get these wrappers without the _cp_*
  # helpers; each wrapper calls claude-profile-load again when they're missing.
  claude-profile-load() {
    . "${XDG_DATA_HOME:-$HOME/.local/share}/claude-profile/claude-profile.sh" || return
    # Keep the library's functions so the wrappers below can delegate to them
    functions -c claude _cp_claude
    functions -c claude-profile _cp_claude_profile

    claude-profile() {
      if (( ! $+functions[_cp_claude_profile] )); then
        claude-profile-load || return
      fi
      _cp_claude_profile "$@"
    }

    # --yolo → --dangerously-skip-permissions;
    # --profile <name> → run this one invocation under another claude-profile
    claude() {
      if (( ! $+functions[_cp_claude] )); then
        claude-profile-load || return
      fi
      local args=() profile=""
      while (( $# )); do
        case "$1" in
          --yolo) args+=(--dangerously-skip-permissions) ;;
          --profile) profile="$2"; shift ;;
          --profile=*) profile="${1#--profile=}" ;;
          *) args+=("$1") ;;
        esac
        shift
      done
      if [[ -n "$profile" ]]; then
        local dir="$(_cp_data_dir)/$profile"
        if [[ ! -d "$dir" ]]; then
          print -u2 "claude: profile '$profile' does not exist"
          return 1
        fi
        CLAUDE_CONFIG_DIR="$dir" _cp_claude "${args[@]}"
      else
        _cp_claude "${args[@]}"
      fi
    }
  }
  claude-profile-load
  # Default to the "work" profile where it exists (sets CLAUDE_CONFIG_DIR)
  if [[ -d "$(_cp_data_dir)/work" ]]; then
    claude-profile use work >/dev/null
  fi
fi
