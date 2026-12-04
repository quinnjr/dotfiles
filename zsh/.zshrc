# Interactive shells. Shared across hosts: every optional tool is guarded so a
# host only loads what it has installed.

typeset -U path fpath

# ── oh-my-zsh ────────────────────────────────────────────────────────────────
if [[ -d "$XDG_DATA_HOME/oh-my-zsh" ]]; then
  export ZSH="$XDG_DATA_HOME/oh-my-zsh"
else
  export ZSH="$HOME/.oh-my-zsh"
fi
ZSH_CUSTOM="${ZSH_CUSTOM:-$ZSH/custom}"
ZSH_COMPDUMP="$XDG_CACHE_HOME/zsh/zcompdump-${ZSH_VERSION}"
[[ -d "${ZSH_COMPDUMP:h}" ]] || mkdir -p "${ZSH_COMPDUMP:h}"
ZSH_THEME="gallifrey"
zstyle ':omz:update' mode auto
ENABLE_CORRECTION="true"
COMPLETION_WAITING_DOTS="true"

# Own completion functions; must be on fpath before oh-my-zsh runs compinit.
fpath+=("$XDG_DATA_HOME/zsh/functions")
[[ -d "$BUNENV_ROOT/completions" ]] && fpath+=("$BUNENV_ROOT/completions")
[[ -d "$ZSH_CUSTOM/plugins/zsh-completions/src" ]] && fpath+=("$ZSH_CUSTOM/plugins/zsh-completions/src")

plugins=(
  git
  git-extras
  git-flow-avh
  gitignore
  colored-man-pages
  command-not-found
  extract
  claude-bedrock
)
# Third-party plugins (cloned into $ZSH_CUSTOM/plugins by init.sh).
# zsh-syntax-highlighting must stay last.
for _p in zsh-autosuggestions zsh-syntax-highlighting; do
  [[ -d "$ZSH_CUSTOM/plugins/$_p" ]] && plugins+=("$_p")
done
unset _p
# claude-bedrock is optional too: skip it where it isn't installed.
[[ -d "$ZSH_CUSTOM/plugins/claude-bedrock" ]] || plugins=(${plugins:#claude-bedrock})

if [[ -f "$ZSH/oh-my-zsh.sh" ]]; then
  source "$ZSH/oh-my-zsh.sh"
else
  print -u2 "zshrc: oh-my-zsh not found at $ZSH (run \$DOTFILE_DIR/init.sh)"
  autoload -Uz compinit && compinit -d "$ZSH_COMPDUMP"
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
[[ -s "$ZSH/completions/_bun" ]] && . "$ZSH/completions/_bun"
[[ -s "$BUN_INSTALL/_bun" ]] && . "$BUN_INSTALL/_bun"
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
if [[ -s "$XDG_DATA_HOME/claude-profile/claude-profile.sh" ]]; then
  . "$XDG_DATA_HOME/claude-profile/claude-profile.sh"
  # Default to the "work" profile where it exists (sets CLAUDE_CONFIG_DIR)
  [[ -d "$(_cp_data_dir)/work" ]] && claude-profile use work >/dev/null
  # Keep the profile-aware claude() so the wrapper below can delegate to it
  functions -c claude _cp_claude

  # --yolo → --dangerously-skip-permissions;
  # --profile <name> → run this one invocation under another claude-profile
  claude() {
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
fi
