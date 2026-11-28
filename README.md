# simple-pomo

A minimal Pomodoro timer for zsh, with a live countdown in the macOS menu bar.

- Gradient progress bar in the terminal (amber→yellow for focus, green for breaks), pure zsh — no extra binaries
- Tab title shows the current mode
- macOS notification on completion (none when aborted)
- Optional [SwiftBar](https://github.com/swiftbar/SwiftBar) plugin: `⚡ 23:41` in the menu bar, with a Stop button

## Install

```sh
brew install terminal-notifier   # optional (falls back to osascript)
brew install --cask swiftbar   # optional
git clone https://github.com/daiki-kim/simple-pomo.git ~/.config/simple-pomo
~/.config/simple-pomo/install.sh
```

## Usage

Everything goes through a single `pomo` command (with tab completion).

| Command | Short | |
|---|---|---|
| `pomo` | | focus (50m) |
| `pomo work [dur]` | `w` | focus (50m) |
| `pomo rest [dur]` | `r` | break (10m) |
| `pomo cycle [work] [rest]` | `c` | focus ↔ break loop until stopped |
| `pomo -s <cmd>` | | short presets (25m / 5m), e.g. `pomo -s c` |
| `pomo status` | | remaining time |
| `pomo stop` | | stop the running timer (from any tab; Ctrl-C works too) |
| `pomo today` | | completed focus blocks today |
| `pomo help` | | usage |

Durations: `50m`, `1h30m`, `90s`, `2m30s`, ...

## Config

Set before the `source` line in `~/.zshrc`:

```zsh
export POMO_WORK=50m  POMO_REST=10m             # default preset
export POMO_SHORT_WORK=25m  POMO_SHORT_REST=5m  # `pomo -s` preset
export POMO_WORK_COLORS="#FF9F0A #FFD60A"       # focus bar gradient (from to)
export POMO_REST_COLORS="#1F9D55 #7EE081"       # break bar gradient
export POMO_ICON="$HOME/Pictures/icon.jpeg"     # notification icon
export POMO_SOUND=Crystal                       # notification sound
```

## Files

- `~/.pomo/state` — current session (read by the SwiftBar plugin)
- `~/.pomo/log` — completed sessions
