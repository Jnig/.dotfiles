# Install with: brew bundle --file ~/.dotfiles/Brewfile
# Show installed packages missing from this file: brew bundle cleanup --file ~/.dotfiles/Brewfile

# CLI tools (macOS + Linux)
brew "cmake"
brew "curl"
brew "eza"
brew "fd"
brew "fzf"
brew "git"
brew "helm"
brew "helmfile"
brew "htop"
brew "jq"
brew "kubectx"         # also installs kubens
brew "kubernetes-cli"  # kubectl
brew "neovim"
brew "tree-sitter-cli" # required by nvim-treesitter main branch
brew "node"
brew "python"
brew "ripgrep"
brew "ruff"
brew "stylua"
brew "tmux"
brew "universal-ctags"
brew "wget"
brew "gh"


# macOS apps
if OS.mac?
  tap "nikitabobko/tap", trusted: { casks: ["aerospace"] }

  cask "aerospace"
  cask "font-jetbrains-mono" # for non-Ghostty apps (Ghostty bundles JetBrains Mono + Nerd Font symbols)
  cask "ghostty"
  cask "karabiner-elements"
  cask "maccy"
  cask "obsidian"
  cask "time-out"
end
