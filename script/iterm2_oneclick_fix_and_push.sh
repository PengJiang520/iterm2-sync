#!/usr/bin/env bash
# One‑click fixer for "Failed to load settings from custom directory" in iTerm2
# Usage:
#   bash iterm2_oneclick_fix_and_push.sh [SYNC_DIR] [REPO_URL]
# Defaults:
#   SYNC_DIR=$HOME/iterm2-sync
#   REPO_URL=git@github.com:PengJiang520/iterm2-sync.git

set -Eeuo pipefail

SYNC_DIR="${1:-$HOME/iterm2-sync}"
REPO_URL="${2:-git@github.com:PengJiang520/iterm2-sync.git}"

echo "==> SYNC_DIR: $SYNC_DIR"
echo "==> REPO_URL: $REPO_URL"

mkdir -p "$SYNC_DIR"

# Prepare repo
if [ ! -d "$SYNC_DIR/.git" ]; then
  echo "==> Cloning repo into $SYNC_DIR"
  rm -rf "$SYNC_DIR" && mkdir -p "$SYNC_DIR"
  git clone "$REPO_URL" "$SYNC_DIR"
else
  echo "==> Existing git repo detected. Syncing remote URL & pulling latest."
  git -C "$SYNC_DIR" remote set-url origin "$REPO_URL"
  DEFAULT_BRANCH="$(git -C "$SYNC_DIR" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's@^origin/@@' || echo main)"
  git -C "$SYNC_DIR" pull --rebase origin "$DEFAULT_BRANCH" || true
fi

# Ensure iTerm2 isn't racing
pkill -x iTerm2 2>/dev/null || true
killall cfprefsd 2>/dev/null || true

# Export current machine's iTerm2 prefs into the sync dir (always fresh)
echo "==> Exporting current iTerm2 preferences"
defaults export com.googlecode.iterm2 - > "$SYNC_DIR/com.googlecode.iterm2.plist"
# Convert to binary for stability
plutil -convert binary1 "$SYNC_DIR/com.googlecode.iterm2.plist"
plutil -lint "$SYNC_DIR/com.googlecode.iterm2.plist"

# Dynamic Profiles (optional)
SRC_DP="$HOME/Library/Application Support/iTerm2/DynamicProfiles"
if [ -d "$SRC_DP" ]; then
  echo "==> Syncing DynamicProfiles"
  mkdir -p "$SYNC_DIR/dynamic-profiles"
  rsync -a --delete "$SRC_DP/" "$SYNC_DIR/dynamic-profiles/"
fi

# Fonts (optional, non-destructive copy; comment out if repo public)
FONT_SRC="$HOME/Library/Fonts"
if [ -d "$FONT_SRC" ]; then
  echo "==> Copying common fonts into $SYNC_DIR/fonts (non-destructive)"
  mkdir -p "$SYNC_DIR/fonts"
  shopt -s nullglob
  for pat in "*Nerd*" "*Meslo*" "*JetBrainsMono*" "*Monaspice*" "*FiraCode*" "*Hack*" "*SFMono*"; do
    for f in "$FONT_SRC"/$pat; do
      cp -n "$f" "$SYNC_DIR/fonts/" || true
    done
  done
fi

# Point iTerm2 at the sync dir
echo "==> Pointing iTerm2 to custom folder"
defaults write com.googlecode.iterm2 PrefsCustomFolder -string "$SYNC_DIR"
defaults write com.googlecode.iterm2 LoadPrefsFromCustomFolder -bool true
killall cfprefsd 2>/dev/null || true

# Ensure minimal .gitignore
if [ ! -f "$SYNC_DIR/.gitignore" ]; then
  cat > "$SYNC_DIR/.gitignore" <<'EOF'
.DS_Store
# If your repo is public, consider ignoring fonts/ to avoid license issues:
#fonts/
EOF
fi

echo "==> Committing & pushing"
git -C "$SYNC_DIR" add -A
if ! git -C "$SYNC_DIR" diff --cached --quiet; then
  DEFAULT_BRANCH="$(git -C "$SYNC_DIR" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's@^origin/@@' || echo main)"
  CURRENT_BRANCH="$(git -C "$SYNC_DIR" rev-parse --abbrev-ref HEAD || echo "$DEFAULT_BRANCH")"
  if [ "$CURRENT_BRANCH" = "HEAD" ]; then
    CURRENT_BRANCH="$DEFAULT_BRANCH"
    git -C "$SYNC_DIR" checkout -B "$CURRENT_BRANCH" || true
  fi
  git -C "$SYNC_DIR" commit -m "fix: ensure iTerm2 plist + profiles + fonts in sync dir"
  git -C "$SYNC_DIR" push -u origin "$CURRENT_BRANCH"
else
  echo "==> Nothing to commit."
fi

echo "==> Launching iTerm2"
open -a iTerm || open -a iTerm2 || true
echo "All done. If you still see the warning, quit iTerm2 once more and reopen."
