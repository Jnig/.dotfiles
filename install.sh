#!/bin/bash
# Set up the dotfiles on macOS or Linux. Safe to run multiple times.
set -euo pipefail

DOTFILES="$HOME/.dotfiles"

link() {
  mkdir -p "$(dirname "$2")"
  # ln would create a link inside an existing directory.
  if [[ -d "$2" && ! -L "$2" ]]; then
    rm -rf -- "$2"
  fi
  ln -sfn "$1" "$2"
  echo "Linked $2"
}

# Shared (macOS + Linux)
link "$DOTFILES/zshrc"          ~/.zshrc
link "$DOTFILES/p10k.zsh"       ~/.p10k.zsh
link "$DOTFILES/tmux/tmux.conf" ~/.tmux.conf
link "$DOTFILES/ssh/rc"         ~/.ssh/rc
link "$DOTFILES/config/nvim"    ~/.config/nvim
link "$DOTFILES/config/claude/settings.json" ~/.claude/settings.json
link "$DOTFILES/config/agy/settings.json"    ~/.gemini/antigravity-cli/settings.json

# Keep Codex project trust changes local between installs.
mkdir -p ~/.codex
rm -rf -- ~/.codex/config.toml
install -m 600 "$DOTFILES/config/codex/config.toml" ~/.codex/config.toml

# macOS only
if [[ "$(uname)" == "Darwin" ]]; then
  link "$DOTFILES/config/ghostty"   ~/.config/ghostty
  link "$DOTFILES/config/aerospace" ~/.config/aerospace
  link "$DOTFILES/config/karabiner" ~/.config/karabiner
fi

# Packages (Brewfile skips the macOS apps on Linux)
if command -v brew >/dev/null; then
  brew bundle --file "$DOTFILES/Brewfile"

  # Helm plugins (not in Homebrew). helm diff is needed by helmfile diff/apply.
  # Helm 4 verifies plugin signatures by default; helm-diff is installed from source.
  if helm plugin list | grep -q '^diff\b'; then
    echo "Helm plugin: diff already installed"
  else
    helm plugin install https://github.com/databus23/helm-diff --verify=false
  fi
else
  echo "Homebrew not found, skipping packages. Install it from https://brew.sh and run this again." >&2
fi

# macOS system settings
if [[ "$(uname)" == "Darwin" ]]; then
  "$DOTFILES/setup-macos.sh"
fi
