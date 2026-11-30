#!/bin/bash
# simple-pomo installer (idempotent)
#   ./install.sh               install
#   ./install.sh --uninstall   remove the zshrc line and SwiftBar link
set -euo pipefail

REPO="$(cd "$(dirname "$0")" && pwd)"
ZSHRC="$HOME/.zshrc"
SOURCE_LINE="source \"${REPO/#$HOME/\$HOME}/simple-pomo.plugin.zsh\""
SWIFTBAR_DIR=$(defaults read com.ameba.SwiftBar PluginDirectory 2>/dev/null || true)

uninstall() {
  if grep -qF "simple-pomo.plugin.zsh" "$ZSHRC" 2>/dev/null; then
    cp "$ZSHRC" "$ZSHRC.bak-simple-pomo"
    sed -i '' -e '/^# simple-pomo$/d' -e '/simple-pomo\.plugin\.zsh/d' "$ZSHRC"
    echo "✓ removed source line from $ZSHRC (backup: $ZSHRC.bak-simple-pomo)"
    grep -q '^export POMO_' "$ZSHRC" && echo "· POMO_* settings left in $ZSHRC; remove them if you like"
  fi
  local link="${SWIFTBAR_DIR:-$HOME/.swiftbar}/pomo.1s.sh"
  if [[ -L $link && $(readlink "$link") == "$REPO/"* ]]; then
    rm "$link"
    echo "✓ removed SwiftBar plugin link"
  fi
  echo "Done. Session log kept in ~/.pomo (delete it if you like). Restart your shell."
}

if [[ ${1:-} == --uninstall ]]; then
  uninstall
  exit 0
fi

# 1. zshrc
if grep -qF "simple-pomo.plugin.zsh" "$ZSHRC" 2>/dev/null; then
  echo "✓ zshrc already sources simple-pomo"
else
  printf '\n# simple-pomo\n%s\n' "$SOURCE_LINE" >> "$ZSHRC"
  echo "✓ added source line to $ZSHRC"
fi

# 2. dependencies
command -v terminal-notifier >/dev/null || echo "· optional: brew install terminal-notifier (falls back to osascript)"

# 3. SwiftBar plugin (optional)
if [[ -d /Applications/SwiftBar.app ]]; then
  dir=$SWIFTBAR_DIR
  if [[ -z $dir ]]; then
    dir="$HOME/.swiftbar"
    defaults write com.ameba.SwiftBar PluginDirectory "$dir"
  fi
  mkdir -p "$dir"
  ln -sfn "$REPO/swiftbar/pomo.1s.sh" "$dir/pomo.1s.sh"
  echo "✓ linked SwiftBar plugin -> $dir/pomo.1s.sh"
  # The plugin only shows up while SwiftBar is running
  if pgrep -xq SwiftBar; then
    open -g "swiftbar://refreshallplugins"
    echo "✓ refreshed SwiftBar"
  else
    open -a SwiftBar
    echo "✓ launched SwiftBar (enable \"Launch at Login\" in its preferences to keep it running)"
  fi
else
  echo "· SwiftBar not installed (optional): brew install --cask swiftbar"
fi

echo "Done. Open a new shell or run: source ~/.zshrc"
