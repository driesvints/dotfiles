#!/bin/bash

echo "Setting up your Mac..."

# Check for Homebrew and install if we don't have it
# This also installs the Xcode Command Line Tools, which the steps below need for git
if ! command -v brew >/dev/null 2>&1; then
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

  echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> "$HOME/.zprofile"
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# Check for Oh My Zsh and install if we don't have it
if [ ! -d "$HOME/.oh-my-zsh" ]; then
  /bin/sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/HEAD/tools/install.sh)"
fi

# Removes .zshrc from $HOME (if it exists) and symlinks the .zshrc file from the .dotfiles
rm -rf "$HOME/.zshrc"
ln -sw "$HOME/.dotfiles/.zshrc" "$HOME/.zshrc"

# Removes the global agent instructions from $HOME (if they exist) and symlinks the AGENTS.md from the .dotfiles for every agent
AGENT_INSTRUCTION_FILES=(
  "$HOME/.claude/CLAUDE.md"     # Claude
  "$HOME/.codex/AGENTS.md"      # Codex
  "$HOME/.config/amp/AGENTS.md" # Amp
)
for agent_instruction_file in "${AGENT_INSTRUCTION_FILES[@]}"; do
  mkdir -p "$(dirname "$agent_instruction_file")"
  rm -rf "$agent_instruction_file"
  ln -s "$HOME/.dotfiles/ai/AGENTS.md" "$agent_instruction_file"
done

# Install the versioned Git and SSH configuration.
"$HOME/.dotfiles/install-configs.sh"

# Update Homebrew recipes
brew update

# Install all our dependencies with bundle (See Brewfile)
brew bundle --file ./Brewfile

# Switch the dotfiles remote from HTTPS to SSH now that 1Password is installed
dotfiles_remote="$(git -C "$HOME/.dotfiles" remote get-url origin)"
if [[ "$dotfiles_remote" == https://github.com/* ]]; then
  git -C "$HOME/.dotfiles" remote set-url origin "git@github.com:${dotfiles_remote#https://github.com/}"
fi

# Open 1Password so its SSH agent can be enabled
open -a 1Password
