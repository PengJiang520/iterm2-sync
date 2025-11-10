#!/usr/bin/env bash
# Plan A + Git: OLD Mac — export prefs into a Git repo and push to remote
# Usage:
#   bash setup_iterm2_sync_old_mac_git.sh <REPO_URL> [SYNC_DIR]
# Example:
#   bash setup_iterm2_sync_old_mac_git.sh git@github.com:PengJiang520/iterm2-sync.git "$HOME/iterm2-sync"
set -Eeuo pipefail

if [ $# -lt 1 ]; then
  echo "Usage: $0 <REPO_URL> [SYNC_DIR]"
  exit 1
fi
REPO_URL="$1"
SYNC_DIR="${2:-$HOME/iterm2-sync}"
echo "==> Repo: $REPO_URL"
echo "==> Sync dir: $SYNC_DIR"

mkdir -p "$SYNC_DIR"

# If directory is empty or not a git repo, clone it
if [ ! -d "$SYNC_DIR/.git" ]; then
  echo "==> Cloning repository into $SYNC_DIR"
  rm -rf "$SYNC_DIR" && mkdir -p "$SYNC_DIR"
  git clone "$REPO_URL" "$SYNC_DIR"
else
  echo "==> Existing git repo detected"
  git -C "$SYNC_DIR" remote set-url origin "$REPO_URL"
  # Determine default branch
  DEFAULT_BRANCH="$(git -C "$SYNC_DIR" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's@^origin/@@' || echo main)"
  echo "==> Pulling latest from origin/$DEFAULT_BRANCH"
  git -C "$SYNC_DIR" pull --rebase origin "$DEFAULT_BRANCH" || true
fi

mkdir -p "$SYNC_DIR"/{fonts,dynamic-profiles,extras}

# Stop iTerm2 if running to avoid race conditions
pkill -x iTerm2 2>/dev/null || true

# Point iTerm2 to the custom folder and enable loading prefs from it
defaults write com.googlecode.iterm2 PrefsCustomFolder -string "$SYNC_DIR"
defaults write com.googlecode.iterm2 LoadPrefsFromCustomFolder -bool true
killall cfprefsd 2>/dev/null || true

# Launch and quit once so iTerm2 writes current prefs into the folder
open -a iTerm || open -a iTerm2 || true
sleep 2
pkill -x iTerm2 2>/dev/null || true

# Backup Dynamic Profiles (JSON) if any
SRC_DP="$HOME/Library/Application Support/iTerm2/DynamicProfiles"
if [ -d "$SRC_DP" ]; then
  echo "==> Copying DynamicProfiles -> $SYNC_DIR/dynamic-profiles"
  rsync -a --delete "$SRC_DP/" "$SYNC_DIR/dynamic-profiles/"
fi

# Backup commonly used fonts into the sync folder (adjust patterns as needed)
FONT_SRC="$HOME/Library/Fonts"
if [ -d "$FONT_SRC" ]; then
  echo "==> Copying fonts -> $SYNC_DIR/fonts (non-destructive)"
  mkdir -p "$SYNC_DIR/fonts"
  shopt -s nullglob
  for pat in "*Nerd*" "*Meslo*" "*JetBrainsMono*" "*Monaspice*" "*FiraCode*" "*Hack*" "*SFMono*"; do
    for f in "$FONT_SRC"/$pat; do
      cp -n "$f" "$SYNC_DIR/fonts/" || true
    done
  done
fi

# Optional: shell configs (helpful for prompts/themes)
[ -f "$HOME/.zshrc" ] && cp "$HOME/.zshrc" "$SYNC_DIR/extras/zshrc"
[ -f "$HOME/.p10k.zsh" ] && cp "$HOME/.p10k.zsh" "$SYNC_DIR/extras/p10k.zsh"

# Ensure a minimal .gitignore is present (you may edit later)
if [ ! -f "$SYNC_DIR/.gitignore" ]; then
  cat > "$SYNC_DIR/.gitignore" <<'EOF'
# You can exclude fonts if your repo is public
#fonts/
.DS_Store
EOF
fi

# Commit and push changes if any
echo "==> Committing and pushing changes"
git -C "$SYNC_DIR" add -A
if ! git -C "$SYNC_DIR" diff --cached --quiet; then
  MSG="chore(iterm2): update prefs, fonts, profiles $(date +%Y-%m-%dT%H:%M:%S)"
  # Determine default branch name (fallback to main)
  DEFAULT_BRANCH="$(git -C "$SYNC_DIR" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's@^origin/@@' || echo main)"
  CURRENT_BRANCH="$(git -C "$SYNC_DIR" rev-parse --abbrev-ref HEAD || echo "$DEFAULT_BRANCH")"
  if [ "$CURRENT_BRANCH" = "HEAD" ]; then
    CURRENT_BRANCH="$DEFAULT_BRANCH"
    git -C "$SYNC_DIR" checkout -B "$CURRENT_BRANCH" || true
  fi
  git -C "$SYNC_DIR" commit -m "$MSG" || true
  git -C "$SYNC_DIR" push -u origin "$CURRENT_BRANCH"
else
  echo "==> No changes to commit."
fi

echo "==> Done. This Mac is now syncing iTerm2 prefs via Git."
echo "    Repeat on the NEW Mac with the new_mac_git script."
