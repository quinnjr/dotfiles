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

# Ensure oh-my-zsh and the third-party zsh plugins .zshrc loads are installed
# (same lookup as .zshrc: the XDG location, else an existing ~/.oh-my-zsh)
if [ ! -d "$XDG_DATA_HOME/oh-my-zsh" ] && [ -d "$HOME/.oh-my-zsh" ]; then
  ZSH="$HOME/.oh-my-zsh"
else
  ZSH="$XDG_DATA_HOME/oh-my-zsh"
fi
if [ ! -d "$ZSH" ]; then
  git clone https://github.com/ohmyzsh/ohmyzsh.git "$ZSH"
fi
for repo in zsh-users/zsh-autosuggestions zsh-users/zsh-syntax-highlighting zsh-users/zsh-completions; do
  if [ ! -d "$ZSH/custom/plugins/${repo#*/}" ]; then
    git clone "https://github.com/$repo.git" "$ZSH/custom/plugins/${repo#*/}"
  fi
done
if [ ! -d "$ZSH/custom/plugins/claude-bedrock" ]; then
  git clone https://github.com/quinnjr/zsh-claude-bedrock.git "$ZSH/custom/plugins/claude-bedrock"
fi

# Ensure tmux plugin manager is installed
if [ ! -d "$XDG_DATA_HOME/tmux/plugins/tpm" ]; then
  git clone https://github.com/tmux-plugins/tpm "$XDG_DATA_HOME/tmux/plugins/tpm"
fi

# Optional components (pass as arguments, e.g. ./init.sh archlinux i3)
for component in "$@"; do
  if [ -d "$DOTFILE_DIR/$component" ]; then
    echo "Stowing $component..."
    stow -d "$DOTFILE_DIR" -t "$HOME" --adopt "$component"
  else
    echo "Warning: component '$component' not found, skipping."
  fi
done

echo "Done. Restart your shell to pick up changes."
