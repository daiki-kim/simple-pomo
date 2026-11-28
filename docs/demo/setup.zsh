# Minimal shell setup for recording the demo GIF (sourced by demo.tape)
PROMPT='%F{39}❯%f '
source "${${(%):-%x}:A:h:h:h}/simple-pomo.plugin.zsh"
POMO_DIR=$(mktemp -d)        # don't touch the real ~/.pomo
terminal-notifier() { : }    # no notifications while recording
