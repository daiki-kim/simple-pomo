#!/bin/bash
# <swiftbar.title>Pomo</swiftbar.title>
# <swiftbar.desc>Shows the remaining time of the zsh `pomo` timer</swiftbar.desc>
# <swiftbar.hideAbout>true</swiftbar.hideAbout>
# <swiftbar.hideRunInTerminal>true</swiftbar.hideRunInTerminal>
# <swiftbar.hideLastUpdated>true</swiftbar.hideLastUpdated>
# <swiftbar.hideDisablePlugin>true</swiftbar.hideDisablePlugin>
# <swiftbar.hideSwiftBar>true</swiftbar.hideSwiftBar>

STATE="$HOME/.pomo/state"
LOG="$HOME/.pomo/log"
FONT="font=Menlo size=13"
# Stop action (invoked from the menu)
if [[ $1 == stop && -f $STATE ]]; then
  read -r _ _ _ pid _ < "$STATE"
  rm -f "$STATE"   # marks the session as aborted
  /usr/bin/pkill -TERM -P "$pid" -x timer
  exit 0
fi

today=$(grep -c "^$(date +%F) .* work " "$LOG" 2>/dev/null); today=${today:-0}

if [[ -f $STATE ]]; then
  read -r mode end dur pid round < "$STATE"
  # stale state (shell gone)
  if ! kill -0 "$pid" 2>/dev/null; then rm -f "$STATE"; exec "$0"; fi

  left=$(( end - $(date +%s) )); (( left < 0 )) && left=0
  mmss=$(printf '%02d:%02d' $((left / 60)) $((left % 60)))
  if [[ $mode == work ]]; then
    icon="⚡"; name="FOCUS"; color="#FFB000,#FFC94D"
  else
    icon="🔋"; name="RECHARGE"; color="#30D158,#5AE27A"
  fi

  echo "$icon $mmss | $FONT"
  echo "---"
  echo "$name · $dur${round:+  ⟳ round $round} | color=$color"
  echo "Ends at $(date -r "$end" +%H:%M) | $FONT"
  echo "Today: $today focus blocks | $FONT"
  echo "---"
  echo "⏹ Stop | bash=\"$0\" param1=stop terminal=false refresh=true"
else
  echo "| sfimage=bolt.horizontal.circle"
  echo "---"
  echo "Idle — run \`pomo\` | $FONT"
  echo "Today: $today focus blocks | $FONT"
fi
