# simple-pomo — a minimal Pomodoro timer for zsh
#
#   pomo work [dur]          focus (default 50m)
#   pomo rest [dur]          break (default 10m)
#   pomo cycle [work] [rest] focus/break loop until aborted
#
# Config (set before sourcing):
#   POMO_ICON   image path for the notification icon (optional)
#   POMO_SOUND  macOS notification sound (default: Crystal)
#
# State for the SwiftBar plugin: ~/.pomo/state   Log: ~/.pomo/log

zmodload zsh/datetime   # EPOCHSECONDS

POMO_DIR="$HOME/.pomo"
: ${POMO_SOUND:=Crystal}

# "1h30m" / "50m" / "90s" -> seconds
_pomo_secs() {
  local d=$1 total=0 n
  while [[ $d =~ '^([0-9]+)([hms])' ]]; do
    n=$match[1]
    case $match[2] in h) (( total += n*3600 ));; m) (( total += n*60 ));; s) (( total += n ));; esac
    d=${d#$MATCH}
  done
  [[ -z $d && $total -gt 0 ]] && print $total
}

_pomo_notify() {
  local -a args=(-title "$1" -message "$2" -sound "$POMO_SOUND")
  [[ -n $POMO_ICON && -f $POMO_ICON ]] && args+=(-appIcon "$POMO_ICON")
  if (( $+commands[terminal-notifier] )); then
    terminal-notifier "${args[@]}"
  else
    osascript -e "display notification \"$2\" with title \"$1\" sound name \"$POMO_SOUND\""
  fi
}

pomo() {
  local mode=${1:-work} dur=$2 label title msg secs end

  case $mode in
    work) dur=${dur:-50m}; label="⚡ FOCUS"
          title="⚡ Focus block complete"; msg="Session closed. Recharge 🔋" ;;
    rest) dur=${dur:-10m}; label="🔋 RECHARGE"
          title="🔋 Fully charged"; msg="Back to deep work ⚡" ;;
    cycle)
      local round=1
      while true; do
        print -P "%F{39}━━━ ⟳ ROUND $round ━━━%f"
        POMO_ROUND=$round pomo work ${2:-50m} || return
        POMO_ROUND=$round pomo rest ${3:-10m} || return
        (( round++ ))
      done ;;
    *) print "usage: pomo [work|rest|cycle] [duration]"; return 1 ;;
  esac

  (( $+commands[timer] )) || { print "pomo: 'timer' not found (brew install caarlos0/tap/timer)"; return 1 }
  secs=$(_pomo_secs $dur) || { print "pomo: invalid duration '$dur'"; return 1 }
  end=$(( EPOCHSECONDS + secs ))

  mkdir -p $POMO_DIR
  print "$mode $end $dur $$ ${POMO_ROUND:-}" > $POMO_DIR/state
  trap "rm -f $POMO_DIR/state; print -n '\e]0;\a'" EXIT
  print -n "\e]0;$label · $dur\a"   # tab title

  timer -n "$label" $dur
  # timer exits 0 even when killed, so judge by elapsed time
  (( EPOCHSECONDS >= end )) || { print -P "%F{244}⏹ aborted%f"; return 1 }

  _pomo_notify "$title" "$msg"
  print "$(date '+%F %H:%M') $mode $dur" >> $POMO_DIR/log
}

alias work='pomo work' rest='pomo rest' work-s='pomo work 25m' rest-s='pomo rest 5m'
alias cycle='pomo cycle' cycle-s='pomo cycle 25m 5m'
