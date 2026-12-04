# Sourced by every zsh (interactive or not): environment only, no output.
# Shared across hosts (Arch/KDE desktop, Ubuntu WSL laptop and desktop), so
# anything host-specific is guarded by what actually exists on the machine.

# XDG Base Directory spec
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
export XDG_DATA_DIRS="${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
export XDG_CONFIG_DIRS="${XDG_CONFIG_DIRS:-/etc/xdg:$XDG_CONFIG_HOME/xdg}"
export XDG_PROJECT_DIR="$HOME/Projects"
# Normally provided by systemd-logind; only fill it in when it is missing.
if [[ -z "$XDG_RUNTIME_DIR" && -d "/run/user/$UID" ]]; then
  export XDG_RUNTIME_DIR="/run/user/$UID"
fi
if [[ -z "$DBUS_SESSION_BUS_ADDRESS" && -S "$XDG_RUNTIME_DIR/bus" ]]; then
  export DBUS_SESSION_BUS_ADDRESS="unix:path=${XDG_RUNTIME_DIR}/bus"
fi

export DOTFILE_DIR="$XDG_DATA_HOME/dotfiles"

export LANG='en_US.UTF-8'
export LANGUAGE='en_US.UTF-8'
export LC_ALL='en_US.UTF-8'

export ENVIRONMENT='development'
export NODE_ENV='development'

if [[ -x "$HOME/.local/bin/brave" ]]; then
  # WSL: wrapper that opens links in Windows Brave
  export BROWSER="$HOME/.local/bin/brave"
else
  export BROWSER='brave'
fi
if (( $+commands[nvim] )); then
  export EDITOR='nvim'
else
  export EDITOR='vim'
fi
export PAGER='less'
export VISUAL='code'

export DOCKER_BUILDKIT=1
export CHROOT="$HOME/AUR/chroot"
export _JAVA_OPTIONS='-Dswing.aatext=true -Dsun.java2d.uiScale=2'

export CC='clang'
export CXX='clang++'
export CFLAGS="-std=c11 -pedantic -fPIC -O2 -fstack-protector -mtune=generic"
export CXXFLAGS="-std=c++17 -pedantic -fPIC -O2 -fstack-protector -mtune=generic"
export LDFLAGS="-fPIC"
export MAKEFLAGS="-j $(nproc)"
if [[ -d /usr/lib/R/lib ]]; then
  export LD_LIBRARY_PATH="/usr/lib/R/site-library/RInside/lib:/usr/lib/R/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
fi

export ANSIBLE_NOCOWS='1'
export DOTNET_CLI_TELEMETRY_OPTOUT=1
export GIT_MERGE_AUTOEDIT='no'
export SSH_NO_PQ_WARNING=1

# Tool homes: prefer the XDG location, fall back to the tool's legacy default
# when that is where it is installed on this host.
_xdg_or_legacy() { [[ -e "$1" || ! -e "$2" ]] && print -r -- "$1" || print -r -- "$2"; }
export CARGO_HOME="$(_xdg_or_legacy "$XDG_DATA_HOME/cargo" "$HOME/.cargo")"
export RUSTUP_HOME="$(_xdg_or_legacy "$XDG_DATA_HOME/rustup" "$HOME/.rustup")"
export NVM_DIR="$(_xdg_or_legacy "$XDG_DATA_HOME/nvm" "$HOME/.nvm")"
export PYENV_ROOT="$(_xdg_or_legacy "$XDG_DATA_HOME/pyenv" "$HOME/.pyenv")"
export BUN_INSTALL="$HOME/.bun"
export BUNENV_ROOT="$XDG_DATA_HOME/bunenv"
export PNPM_HOME="$XDG_DATA_HOME/pnpm"
unfunction _xdg_or_legacy

export RUST_BACKTRACE=1
export RUST_SRC_PATH="$RUSTUP_HOME/toolchains/nightly-x86_64-unknown-linux-gnu/lib/rustlib/src/rust/src"

export GOBIN="$HOME/Projects/go-workspace/bin"
export GOPATH="$HOME/Projects/go-workspace"
export GOSRC="$HOME/Projects/go-workspace/src"

export RVM_PATH="$XDG_DATA_HOME/rvm"
export rvm_path="$RVM_PATH"

if [[ -d /opt/android-sdk ]]; then
  export ANDROID_HOME=/opt/android-sdk
elif [[ -d "$HOME/Android/Sdk" ]]; then
  export ANDROID_HOME="$HOME/Android/Sdk"
fi
if [[ -n "$ANDROID_HOME" ]]; then
  export ANDROID_SDK_ROOT="$ANDROID_HOME"
fi

# XDG relocations. Only point a tool at an XDG file/dir that exists, so hosts
# still using the default location (e.g. ~/.gnupg, ~/.npmrc) keep working.
export CCACHE_DIR="$XDG_CACHE_HOME/ccache"
export DVDCSS_CACHE="$XDG_DATA_HOME/dvdcss"
export LESSHISTFILE="$XDG_CACHE_HOME/less/history"
export MPLAYER_HOME="$XDG_CONFIG_HOME/mplayer"
export MYSQL_HISTFILE="$XDG_DATA_HOME/mysql_history"
export NODE_REPL_HISTORY="$XDG_DATA_HOME/node_repl_history"
export GTK_RC_FILES="$XDG_CONFIG_HOME/gtk-1.0/gtkrc"
export GTK2_RC_FILES="$XDG_CONFIG_HOME/gtk-2.0/gtkrc"
export GTK3_RC_FILES="$XDG_CONFIG_HOME/gtk-3.0/gtkrc"
[[ -d "$XDG_CONFIG_HOME/gnupg" ]] && export GNUPGHOME="$XDG_CONFIG_HOME/gnupg"
[[ -f "$XDG_CONFIG_HOME/less/lesskey" ]] && export LESSKEY="$XDG_CONFIG_HOME/less/lesskey"
[[ -f "$XDG_CONFIG_HOME/npm/npmrc" ]] && export NPM_CONFIG_USERCONFIG="$XDG_CONFIG_HOME/npm/npmrc"
[[ -f "$XDG_CONFIG_HOME/screen/screenrc" ]] && export SCREENRC="$XDG_CONFIG_HOME/screen/screenrc"
[[ -f "$XDG_CONFIG_HOME/wgetrc" ]] && export WGETRC="$XDG_CONFIG_HOME/wgetrc"
if [[ -f "$XDG_CONFIG_HOME/vim/vimrc" ]]; then
  # Neovim uses ~/.config/nvim/init.lua; this only affects plain vim.
  export VIMRC="$XDG_CONFIG_HOME/vim/vimrc"
  export VIMINIT='if !has("nvim") | let $VIMRC="$XDG_CONFIG_HOME/vim/vimrc" | source $VIMRC | endif'
fi
if [[ -n "$XDG_RUNTIME_DIR" ]]; then
  export RANDFILE="$XDG_RUNTIME_DIR/rnd"
  export RXVT_SOCKET="$XDG_RUNTIME_DIR/urxvtd"
fi

# Desktop (X11/Wayland) toolkit settings
export CHROMIUM_USER_FLAGS="--force-device-scale-factor=2 --cipher-suite-blacklist=0x0001,0x0002,0x0004,0x0005,0x0017,0x0018,0xc002,0xc007,0xc00c,0xc011,0xc016,0xff80,0xff81,0xff82,0xff83"
export QT_AUTO_SCREEN_SCALE_FACTOR=1
export QT_SCREEN_SCALE_FACTORS=1
export SAL_USE_VCLPLUGIN='gtk'

export ZSH_HOME="$XDG_DATA_HOME/zsh"
export ZPLUG_HOME="$XDG_DATA_HOME/zsh/zplug"
export ZPLUG_CACHE_DIR="$XDG_CACHE_HOME/zplug"
export ENHANCD_DIR="$XDG_DATA_HOME/enhancd"

# Base PATH; interactive tool paths are added in .zshrc.
typeset -U path
path=("$HOME/.local/bin" $path)
[[ -f "$CARGO_HOME/env" ]] && . "$CARGO_HOME/env"
# uv's env script (adds ~/.local/bin)
[[ -f "$HOME/.local/bin/env" ]] && . "$HOME/.local/bin/env"

# oh-my-zsh runs compinit; skip Ubuntu's duplicate in /etc/zsh/zshrc
skip_global_compinit=1

# Secrets (API tokens etc.) stay out of git: zsh/.secrets is gitignored.
[[ -f "$DOTFILE_DIR/zsh/.secrets" ]] && . "$DOTFILE_DIR/zsh/.secrets"
