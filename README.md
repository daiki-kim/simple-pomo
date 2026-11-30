# simple-pomo

[![CI](https://github.com/daiki-kim/simple-pomo/actions/workflows/ci.yml/badge.svg)](https://github.com/daiki-kim/simple-pomo/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

A minimal Pomodoro timer for zsh, with a live countdown in the macOS menu bar.

![demo](docs/demo.gif)

<sub>One `pomo cycle` round, fast-forwarded.</sub>

## Features

- **One command** — `pomo` with subcommands and tab completion
- **Gradient progress bar** — amber → yellow for focus, green for breaks; pure zsh, no extra binaries
- **Session log on screen** — finished blocks collapse into one-line summaries
- **Notifications** on completion (none when aborted)
- **Menu bar countdown** (optional) — a [SwiftBar](https://github.com/swiftbar/SwiftBar) plugin shows `⚡️ 23:41`, with a Stop button

<img src="docs/swiftbar.png" alt="SwiftBar menu bar plugin">

## Requirements

- macOS (notifications, SwiftBar plugin)
- zsh 5.x
- A terminal with 24-bit color support
- Optional: [`terminal-notifier`](https://github.com/julienXX/terminal-notifier) (falls back to `osascript`), [SwiftBar](https://github.com/swiftbar/SwiftBar)

## Install

```sh
brew install terminal-notifier   # optional
brew install --cask swiftbar     # optional
git clone https://github.com/daiki-kim/simple-pomo.git ~/.config/simple-pomo
~/.config/simple-pomo/install.sh
```

`install.sh` adds a `source` line to `~/.zshrc`, links the SwiftBar plugin and starts SwiftBar. It is safe to run again.

The countdown only shows while SwiftBar is running, so turn on **Launch at Login** in SwiftBar's preferences.

<details>
<summary>Using a plugin manager instead</summary>

The file follows the `*.plugin.zsh` convention, so any manager works.

```zsh
# oh-my-zsh
git clone https://github.com/daiki-kim/simple-pomo.git ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/simple-pomo
# then add `simple-pomo` to plugins=(...)

# antidote
antidote bundle daiki-kim/simple-pomo

# zinit
zinit light daiki-kim/simple-pomo
```

For the menu bar, link `swiftbar/pomo.1s.sh` into your SwiftBar plugin folder and start SwiftBar (`open -a SwiftBar`).
</details>

## Usage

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
| `pomo version` | | show version |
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

## Troubleshooting

**No countdown in the menu bar**

- Make sure SwiftBar is running: `open -a SwiftBar`
- Check the plugin folder: `defaults read com.ameba.SwiftBar PluginDirectory` should contain `pomo.1s.sh`
- On MacBooks with a notch, items can hide behind it when the menu bar is crowded. Remove some icons to check.
- Check that SwiftBar is allowed to show in the menu bar (System Settings → Menu Bar)

## Uninstall

```sh
~/.config/simple-pomo/install.sh --uninstall
rm -rf ~/.config/simple-pomo ~/.pomo
```

## Development

The demo GIF is generated with [VHS](https://github.com/charmbracelet/vhs):

```sh
vhs docs/demo/demo.tape
```

## License

[MIT](LICENSE)
