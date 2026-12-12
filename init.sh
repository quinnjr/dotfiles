#!/usr/bin/sh
# Dotfile bootstrap script using GNU Stow

set -e

export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"

if ! command -v stow >/dev/null 2>&1; then
  echo 'GNU Stow is not installed on this machine.'
  exit 1
fi

DOTFILE_DIR="$(cd "$(dirname "$0")" && pwd)"

# herdr keeps sockets, logs and sessions in its config dir: make it a real
# directory so stow links the files inside instead of symlinking the folder
# (which would put that runtime state in the repo).
mkdir -p "$XDG_CONFIG_HOME/herdr"

# systemd writes enablement symlinks (default.target.wants/) into its user unit
# dir: keep it a real directory so they never land in the repo.
mkdir -p "$XDG_CONFIG_HOME/systemd/user"

# Core components — always stowed
for component in git gtk kde tmux code claude opencode nvim gh bottom conky fish misc rustup zsh herdr hypr waybar rofi dunst kitty; do
  if [ -d "$DOTFILE_DIR/$component" ]; then
    echo "Stowing $component..."
    stow -d "$DOTFILE_DIR" -t "$HOME" --adopt "$component"
  fi
done

# Cargo config goes into $CARGO_HOME, wherever cargo lives on this host
# (same choice as .zshenv: the XDG location if present, else ~/.cargo).
if [ -z "${CARGO_HOME:-}" ]; then
  if [ -d "$XDG_DATA_HOME/cargo" ] || [ ! -d "$HOME/.cargo" ]; then
    CARGO_HOME="$XDG_DATA_HOME/cargo"
  else
    CARGO_HOME="$HOME/.cargo"
  fi
fi
echo "Stowing cargo into $CARGO_HOME..."
mkdir -p "$CARGO_HOME"
stow -d "$DOTFILE_DIR" -t "$CARGO_HOME" --adopt cargo

# WSL-only components: Windows interop (e.g. open links in Windows Brave)
if grep -qi microsoft /proc/sys/kernel/osrelease 2>/dev/null; then
  echo "Stowing wsl..."
  stow -d "$DOTFILE_DIR" -t "$HOME" --adopt wsl
fi

# Ensure zplug is installed (it installs oh-my-zsh and the other zsh plugins
# on the first interactive shell)
if [ ! -d "$XDG_DATA_HOME/zsh/zplug" ]; then
  git clone https://github.com/zplug/zplug "$XDG_DATA_HOME/zsh/zplug"
fi

# Ensure tmux plugin manager is installed
if [ ! -d "$XDG_DATA_HOME/tmux/plugins/tpm" ]; then
  git clone https://github.com/tmux-plugins/tpm "$XDG_DATA_HOME/tmux/plugins/tpm"
fi

# Optional components (pass as arguments, e.g. ./init.sh archlinux i3 gmail-mcp)
# gmail-mcp: after stowing, `pnpm add -g @quinnjr/gmail-mcp` and
# `systemctl --user enable --now gmail-mcp`
for component in "$@"; do
  if [ -d "$DOTFILE_DIR/$component" ]; then
    echo "Stowing $component..."
    stow -d "$DOTFILE_DIR" -t "$HOME" --adopt "$component"
  else
    echo "Warning: component '$component' not found, skipping."
  fi
done

echo "Done. Restart your shell to pick up changes."
