# simple-pomo

A minimal Pomodoro timer for zsh, with a live countdown in the macOS menu bar.

- Progress bar in the terminal (via [caarlos0/timer](https://github.com/caarlos0/timer))
- Tab title shows the current mode
- macOS notification on completion (none when aborted)
- Optional [SwiftBar](https://github.com/swiftbar/SwiftBar) plugin: `⚡ 23:41` in the menu bar, with a Stop button

## Install

```sh
brew install caarlos0/tap/timer terminal-notifier
brew install --cask swiftbar   # optional
git clone https://github.com/daiki-kim/simple-pomo.git ~/.config/simple-pomo
~/.config/simple-pomo/install.sh
```

## Usage

| Command | |
|---|---|
| `work` / `work-s` | focus 50m / 25m |
| `rest` / `rest-s` | break 10m / 5m |
| `cycle` / `cycle-s` | focus ↔ break loop (50+10 / 25+5) |
| `pomo work 1h30m` | any duration (`90s`, `2m30s`, ...) |

## Config

Set before the `source` line in `~/.zshrc`:

```zsh
export POMO_ICON="$HOME/Pictures/icon.jpeg"   # notification icon
export POMO_SOUND=Crystal                     # notification sound
```

## Files

- `~/.pomo/state` — current session (read by the SwiftBar plugin)
- `~/.pomo/log` — completed sessions
