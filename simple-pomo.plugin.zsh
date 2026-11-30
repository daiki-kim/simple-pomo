# simple-pomo — a minimal Pomodoro timer for zsh
#
#   pomo                  focus (= pomo work)
#   pomo work  [dur]      focus           alias: w
#   pomo rest  [dur]      break           alias: r
#   pomo cycle [w] [r]    focus/break loop alias: c
#   pomo -s <cmd>         use short presets
#   pomo status | stop | today | version | help
#
# Config (set before sourcing):
#   POMO_WORK=50m  POMO_REST=10m  POMO_SHORT_WORK=25m  POMO_SHORT_REST=5m
#   POMO_WORK_COLORS="#FF9F0A #FFD60A"  POMO_REST_COLORS="#1F9D55 #7EE081"
#   POMO_ICON   image path for the notification icon (optional)
#   POMO_SOUND  macOS notification sound (default: Crystal)
#
# State for the SwiftBar plugin: ~/.pomo/state   Log: ~/.pomo/log

zmodload zsh/datetime zsh/zselect   # EPOCHSECONDS, strftime / sub-second sleep

POMO_VERSION="0.1.0"
POMO_DIR="$HOME/.pomo"
: ${POMO_WORK:=50m} ${POMO_REST:=10m} ${POMO_SHORT_WORK:=25m} ${POMO_SHORT_REST:=5m}
: ${POMO_WORK_COLORS:="#FF9F0A #FFD60A"}   # amber -> yellow
: ${POMO_REST_COLORS:="#1F9D55 #7EE081"}   # green -> light green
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

_pomo_rgb() { print $(( 16#${1[2,3]} )) $(( 16#${1[4,5]} )) $(( 16#${1[6,7]} )) }

# _pomo_bar <icon> <name> <dur> <end_epoch> <total_secs> <from_hex> <to_hex>
# Draws a gradient progress bar until the end time, then collapses it
# into a one-line summary. Returns 1 if aborted (Ctrl-C or `pomo stop`).
_pomo_bar() {
  setopt localoptions localtraps
  local icon=$1 name=${(r:8:)2} dur=$3 end=$4 total=$5
  local label="$icon $name"
  local -a c1=($(_pomo_rgb $6)) c2=($(_pomo_rgb $7)) cells
  # the rest of the line takes ~45 cols; never wrap (wrapping breaks \r redraws)
  local width=$(( ${COLUMNS:-80} - 46 )) i r g b
  (( width > 40 )) && width=40
  (( width < 10 )) && width=10

  # precompute one colored cell per column
  for (( i = 0; i < width; i++ )); do
    r=$(( c1[1] + (c2[1] - c1[1]) * i / (width - 1) ))
    g=$(( c1[2] + (c2[2] - c1[2]) * i / (width - 1) ))
    b=$(( c1[3] + (c2[3] - c1[3]) * i / (width - 1) ))
    cells+=($'\e'"[38;2;${r};${g};${b}m█")
  done

  local aborted=0 left elapsed filled ends=$(strftime %H:%M $end)
  trap 'aborted=1' INT
  print -n '\e[?25l'   # hide cursor
  while true; do
    left=$(( end - EPOCHSECONDS )); (( left < 0 )) && left=0
    elapsed=$(( total - left ))
    filled=$(( elapsed * width / total ))
    printf '\r\e[K\e[1m%s\e[0m  %s\e[38;5;238m%s\e[0m %3d%%  %02d:%02d left \e[38;5;244m· ends %s\e[0m' \
      "$label" "${(j::)cells[1,filled]}" "${(l:width-filled::░:)}" \
      $(( elapsed * 100 / total )) $(( left / 60 )) $(( left % 60 )) $ends
    (( left == 0 )) && break
    [[ -f $POMO_DIR/state ]] || aborted=1   # `pomo stop`
    (( aborted )) && break
    zselect -t 50 2>/dev/null   # 0.5s; Ctrl-C interrupts it
  done
  # replace the bar with a summary line
  local span="$(strftime %H:%M $(( end - total ))) → $(strftime %H:%M $EPOCHSECONDS)"
  if (( aborted )); then
    printf '\r\e[K\e[38;5;244m⏹ %s  %-4s  %s  aborted at %d%%\e[0m\n' \
      "$label" $dur "$span" $(( elapsed * 100 / total ))
  else
    printf '\r\e[K\e[38;2;%d;%d;%dm✓\e[0m \e[1m%s\e[0m  %-4s  \e[38;5;244m%s\e[0m\n' \
      $c2[1] $c2[2] $c2[3] "$label" $dur "$span"
  fi
  print -n '\e[?25h'   # show cursor
  (( ! aborted ))
}

_pomo_notify() {
  local -a args=(-title "$1" -message "$2" -sound "$POMO_SOUND")
  [[ -n $POMO_ICON && -f $POMO_ICON ]] && args+=(-appIcon "$POMO_ICON")
  # terminal-notifier can fail (e.g. permission lost after an upgrade); fall back to osascript
  (( $+commands[terminal-notifier] )) && terminal-notifier "${args[@]}" >/dev/null 2>&1 && return
  osascript -e "display notification \"$2\" with title \"$1\" sound name \"$POMO_SOUND\""
}

# _pomo_run <work|rest> <dur> [round]
_pomo_run() {
  local mode=$1 dur=$2 round=$3 icon name title msg colors secs end

  if [[ $mode == work ]]; then
    icon="⚡️"; name="FOCUS";    title="⚡️ Focus block complete"; msg="Session closed. Recharge 🔋"
    colors=$POMO_WORK_COLORS
  else
    icon="🔋"; name="RECHARGE"; title="🔋 Fully charged";        msg="Back to deep work ⚡️"
    colors=$POMO_REST_COLORS
  fi

  secs=$(_pomo_secs $dur) || { print "pomo: invalid duration '$dur'"; return 1 }
  if [[ -f $POMO_DIR/state ]] && kill -0 ${$(<$POMO_DIR/state)[4]} 2>/dev/null; then
    print "pomo: already running (pomo status / pomo stop)"; return 1
  fi
  end=$(( EPOCHSECONDS + secs ))

  mkdir -p $POMO_DIR
  print "$mode $end $dur $$ $round" > $POMO_DIR/state
  trap "rm -f $POMO_DIR/state; print -n '\e]0;\a'" EXIT
  print -n "\e]0;$icon $name · $dur\a"   # tab title

  _pomo_bar $icon $name $dur $end $secs ${=colors} || return 1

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
  pomo version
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
      local icon=$([[ $reply[1] == work ]] && print "⚡️ FOCUS" || print "🔋 RECHARGE")
      printf '%s  %02d:%02d left  (%s, ends %s)%s\n' "$icon" $((left/60)) $((left%60)) \
        $reply[3] "$(strftime %H:%M $reply[2])" "${reply[5]:+  ⟳ round $reply[5]}" ;;
    stop)
      local -a reply
      _pomo_state || { print "pomo: not running"; return 1 }
      rm -f $POMO_DIR/state   # the running bar sees this and aborts
      print -P "%F{244}⏹ stopped%f" ;;
    today)   print "$(_pomo_today) focus blocks today" ;;
    v|version|-v|--version) print "simple-pomo $POMO_VERSION" ;;
    h|help|-h|--help) _pomo_help ;;
    *) print "pomo: unknown command '$cmd'\n"; _pomo_help; return 1 ;;
  esac
}

# completion
_pomo() {
  local -a cmds=(
    'work:focus session' 'rest:break' 'cycle:focus/break loop'
    'status:show remaining time' 'stop:stop the running timer'
    'today:completed focus blocks today' 'version:show version' 'help:show usage'
  )
  if (( CURRENT == 2 )); then
    _describe 'command' cmds
    compadd -- -s
  elif (( CURRENT == 3 )) && [[ $words[2] == -s ]]; then
    _describe 'command' cmds
  fi
}
if (( $+functions[compdef] )); then compdef _pomo pomo; fi
