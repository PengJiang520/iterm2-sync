#!/usr/bin/env bash
# Plan A + Git: NEW Mac — pull prefs from a Git repo and apply locally
# Usage:
#   bash setup_iterm2_sync_new_mac_git.sh <REPO_URL> [SYNC_DIR]
# Example:
#   bash setup_iterm2_sync_new_mac_git.sh git@github.com:PengJiang520/iterm2-sync.git "$HOME/iterm2-sync"
set -Eeuo pipefail

if [ $# -lt 1 ]; then
  echo "Usage: $0 <REPO_URL> [SYNC_DIR]"
  exit 1
fi
REPO_URL="$1"
SYNC_DIR="${2:-$HOME/iterm2-sync}"

echo "==> Repo: $REPO_URL"
echo "==> Sync dir: $SYNC_DIR"

# Install iTerm2 if missing (via Homebrew if available)
if [ ! -d "/Applications/iTerm.app" ] && [ ! -d "$HOME/Applications/iTerm.app" ]; then
  if command -v brew >/dev/null 2>&1; then
    echo "==> Installing iTerm2 via Homebrew..."
    brew install --cask iterm2
  else
    echo "!! Homebrew not found. Please install iTerm2 manually from https://iterm2.com"
  fi
fi

# Clone or update repo
if [ ! -d "$SYNC_DIR/.git" ]; then
  echo "==> Cloning repository into $SYNC_DIR"
  rm -rf "$SYNC_DIR" && mkdir -p "$SYNC_DIR"
  git clone "$REPO_URL" "$SYNC_DIR"
else
  echo "==> Existing git repo detected; pulling latest"
  # Determine default branch
  DEFAULT_BRANCH="$(git -C "$SYNC_DIR" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's@^origin/@@' || echo main)"
  git -C "$SYNC_DIR" pull --rebase origin "$DEFAULT_BRANCH" || true
fi

# Point iTerm2 at the sync dir and enable loading prefs
defaults write com.googlecode.iterm2 PrefsCustomFolder -string "$SYNC_DIR"
defaults write com.googlecode.iterm2 LoadPrefsFromCustomFolder -bool true
killall cfprefsd 2>/dev/null || true

# Install fonts from the sync folder
if [ -d "$SYNC_DIR/fonts" ]; then
  echo "==> Installing fonts from $SYNC_DIR/fonts -> ~/Library/Fonts"
  mkdir -p "$HOME/Library/Fonts"
  cp -n "$SYNC_DIR/fonts/"* "$HOME/Library/Fonts/" 2>/dev/null || true
fi

# Restore Dynamic Profiles to default location
if [ -d "$SYNC_DIR/dynamic-profiles" ]; then
  echo "==> Restoring Dynamic Profiles -> ~/Library/Application Support/iTerm2/DynamicProfiles"
  mkdir -p "$HOME/Library/Application Support/iTerm2/DynamicProfiles"
  rsync -a "$SYNC_DIR/dynamic-profiles/" "$HOME/Library/Application Support/iTerm2/DynamicProfiles/"
fi

echo "==> Launching iTerm..."
open -a iTerm || open -a iTerm2 || true
echo "==> If glyphs/icons look wrong, close and reopen iTerm after fonts finish indexing."
