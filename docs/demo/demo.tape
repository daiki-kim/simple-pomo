# Demo GIF for the README.  Regenerate from the repo root:
#   vhs docs/demo/demo.tape
# One fast-forwarded `pomo cycle` round, then Ctrl-C in round 2.

Output docs/demo.gif

Set Shell zsh
Set FontFamily "Menlo"
Set FontSize 20
Set Width 1200
Set Height 270
Set Padding 28
Set Theme "Catppuccin Mocha"
Set TypingSpeed 70ms
Set PlaybackSpeed 2.0

Hide
Type "source docs/demo/setup.zsh && clear"
Enter
Sleep 500ms
Show

Sleep 500ms
Type "pomo cycle 8s 4s"
Sleep 600ms
Enter

Wait+Screen@30s /ROUND 2/
Sleep 2.5s
Ctrl+C
Sleep 3s
