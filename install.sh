#!/bin/bash
# simple-pomo installer (idempotent)
set -euo pipefail

REPO="$(cd "$(dirname "$0")" && pwd)"
ZSHRC="$HOME/.zshrc"
SOURCE_LINE="source \"${REPO/#$HOME/\$HOME}/simple-pomo.plugin.zsh\""

# 1. zshrc
if grep -qF "simple-pomo.plugin.zsh" "$ZSHRC" 2>/dev/null; then
  echo "✓ zshrc already sources simple-pomo"
else
  printf '\n# simple-pomo\n%s\n' "$SOURCE_LINE" >> "$ZSHRC"
  echo "✓ added source line to $ZSHRC"
fi

# 2. dependencies
command -v timer >/dev/null || echo "! 'timer' not found: brew install caarlos0/tap/timer"
command -v terminal-notifier >/dev/null || echo "· optional: brew install terminal-notifier (falls back to osascript)"

# 3. SwiftBar plugin (optional)
if [[ -d /Applications/SwiftBar.app ]]; then
  dir=$(defaults read com.ameba.SwiftBar PluginDirectory 2>/dev/null || true)
  if [[ -z $dir ]]; then
    dir="$HOME/.swiftbar"
    defaults write com.ameba.SwiftBar PluginDirectory "$dir"
  fi
  mkdir -p "$dir"
  ln -sfn "$REPO/swiftbar/pomo.1s.sh" "$dir/pomo.1s.sh"
  echo "✓ linked SwiftBar plugin -> $dir/pomo.1s.sh"
else
  echo "· SwiftBar not installed (optional): brew install --cask swiftbar"
fi

echo "Done. Open a new shell or run: source ~/.zshrc"
