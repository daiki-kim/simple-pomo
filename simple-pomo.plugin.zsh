# simple-pomo — a minimal Pomodoro timer for zsh
#
#   pomo                  focus (= pomo work)
#   pomo work  [dur]      focus           alias: w
#   pomo rest  [dur]      break           alias: r
#   pomo cycle [w] [r]    focus/break loop alias: c
#   pomo -s <cmd>         use short presets
#   pomo status | stop | today | help
#
# Config (set before sourcing):
#   POMO_WORK=50m  POMO_REST=10m  POMO_SHORT_WORK=25m  POMO_SHORT_REST=5m
#   POMO_ICON   image path for the notification icon (optional)
#   POMO_SOUND  macOS notification sound (default: Crystal)
#
# State for the SwiftBar plugin: ~/.pomo/state   Log: ~/.pomo/log

zmodload zsh/datetime   # EPOCHSECONDS

POMO_DIR="$HOME/.pomo"
: ${POMO_WORK:=50m} ${POMO_REST:=10m} ${POMO_SHORT_WORK:=25m} ${POMO_SHORT_REST:=5m}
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

# _pomo_run <work|rest> <dur> [round]
_pomo_run() {
  local mode=$1 dur=$2 round=$3 label title msg secs end

  if [[ $mode == work ]]; then
    label="⚡ FOCUS";    title="⚡ Focus block complete"; msg="Session closed. Recharge 🔋"
  else
    label="🔋 RECHARGE"; title="🔋 Fully charged";        msg="Back to deep work ⚡"
  fi

  (( $+commands[timer] )) || { print "pomo: 'timer' not found (brew install caarlos0/tap/timer)"; return 1 }
  secs=$(_pomo_secs $dur) || { print "pomo: invalid duration '$dur'"; return 1 }
  if [[ -f $POMO_DIR/state ]] && kill -0 ${$(<$POMO_DIR/state)[4]} 2>/dev/null; then
    print "pomo: already running (pomo status / pomo stop)"; return 1
  fi
  end=$(( EPOCHSECONDS + secs ))

  mkdir -p $POMO_DIR
  print "$mode $end $dur $$ $round" > $POMO_DIR/state
  trap "rm -f $POMO_DIR/state; print -n '\e]0;\a'" EXIT
  print -n "\e]0;$label · $dur\a"   # tab title

  timer -n "$label" $dur
  # timer exits 0 even when killed: `pomo stop` removes the state file,
  # quitting the TUI early leaves the end time unreached
  if [[ ! -f $POMO_DIR/state ]] || (( EPOCHSECONDS < end )); then
    print -P "%F{244}⏹ aborted%f"; return 1
  fi

  _pomo_notify "$title" "$msg"
  print "$(date '+%F %H:%M') $mode $dur" >> $POMO_DIR/log
}

_pomo_state() {
  [[ -f $POMO_DIR/state ]] || return 1
  reply=(${(z)"$(<$POMO_DIR/state)"})
  kill -0 $reply[4] 2>/dev/null || { rm -f $POMO_DIR/state; return 1 }
}

_pomo_today() {
  local n=0
  [[ -f $POMO_DIR/log ]] && n=${#${(M)${(f)"$(<$POMO_DIR/log)"}:#$(date +%F) * work *}}
  print $n
}

_pomo_help() {
  cat <<EOF
usage: pomo [-s] [command] [args]

  pomo                  focus ($POMO_WORK)
  pomo work  [dur]  w   focus ($POMO_WORK)
  pomo rest  [dur]  r   break ($POMO_REST)
  pomo cycle [w] [r] c  focus/break loop until stopped
  pomo -s <cmd>         short presets ($POMO_SHORT_WORK / $POMO_SHORT_REST)

  pomo status           show remaining time
  pomo stop             stop the running timer
  pomo today            completed focus blocks today
  pomo help

durations: 50m, 1h30m, 90s, 2m30s ...
EOF
}

pomo() {
  local work=$POMO_WORK rest=$POMO_REST
  if [[ $1 == -s || $1 == --short ]]; then
    work=$POMO_SHORT_WORK rest=$POMO_SHORT_REST; shift
  fi
  local cmd=${1:-work}; (( $# )) && shift

  case $cmd in
    w|work)  _pomo_run work ${1:-$work} ;;
    r|rest)  _pomo_run rest ${1:-$rest} ;;
    c|cycle)
      local w=${1:-$work} r=${2:-$rest} round=1
      _pomo_secs $w >/dev/null && _pomo_secs $r >/dev/null || { print "pomo: invalid duration"; return 1 }
      while true; do
        print -P "%F{39}━━━ ⟳ ROUND $round ━━━%f"
        _pomo_run work $w $round || return
        _pomo_run rest $r $round || return
        (( round++ ))
      done ;;
    status)
      local -a reply
      _pomo_state || { print "idle · today: $(_pomo_today) focus blocks"; return 0 }
      local left=$(( reply[2] - EPOCHSECONDS )); (( left < 0 )) && left=0
      local icon=$([[ $reply[1] == work ]] && print "⚡ FOCUS" || print "🔋 RECHARGE")
      printf '%s  %02d:%02d left  (%s, ends %s)%s\n' "$icon" $((left/60)) $((left%60)) \
        $reply[3] "$(strftime %H:%M $reply[2])" "${reply[5]:+  ⟳ round $reply[5]}" ;;
    stop)
      local -a reply
      _pomo_state || { print "pomo: not running"; return 1 }
      rm -f $POMO_DIR/state   # marks the session as aborted
      pkill -TERM -P $reply[4] -x timer; print -P "%F{244}⏹ stopped%f" ;;
    today)   print "$(_pomo_today) focus blocks today" ;;
    h|help|-h|--help) _pomo_help ;;
    *) print "pomo: unknown command '$cmd'\n"; _pomo_help; return 1 ;;
  esac
}

# completion
_pomo() {
  local -a cmds=(
    'work:focus session' 'rest:break' 'cycle:focus/break loop'
    'status:show remaining time' 'stop:stop the running timer'
    'today:completed focus blocks today' 'help:show usage'
  )
  if (( CURRENT == 2 )); then
    _describe 'command' cmds
    compadd -- -s
  elif (( CURRENT == 3 )) && [[ $words[2] == -s ]]; then
    _describe 'command' cmds
  fi
}
(( $+functions[compdef] )) && compdef _pomo pomo
