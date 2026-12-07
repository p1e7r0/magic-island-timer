<p align="center">
  <img src="docs/icon.png" width="128" alt="Magic Island icon">
</p>

<h1 align="center">Magic Island</h1>

<p align="center">
  A timer that lives around the notch of your Mac, in the style of the iOS Dynamic Island.<br>
  Black and orange, no Dock icon, no menu bar icon.
</p>

<p align="center">
  <strong>English</strong> · <a href="README.it.md">Italiano</a>
</p>

<p align="center">
  <img src="docs/island-compact.png" width="640" alt="A running timer next to the notch">
</p>

## What it does

- **No timer**: the island is invisible. Move the pointer over the notch and your favorites appear.
- **Running timer**: a timer icon on the left of the notch and an orange countdown on the right.
- **Click the island**: it expands with pause and cancel.
- **Custom timer**: pick any duration with − and + (or by scrolling) and start it.
- **Time is up**: the island opens, pulses and chimes until you click it.

| Favorites | Custom timer |
| --- | --- |
| <img src="docs/island-favorites.png" width="400" alt="Favorites shown under the notch"> | <img src="docs/island-custom.png" width="400" alt="Custom timer editor"> |

| Expanded timer | Settings |
| --- | --- |
| <img src="docs/island-expanded.png" width="400" alt="Expanded timer with pause and cancel"> | <img src="docs/settings.png" width="260" alt="Settings window with favorites and keyboard shortcuts"> |

The pictures above are rendered from the app's own views.

## Requirements

- macOS 14 or later
- Xcode 16 or later (Swift 6 toolchain) to build it

## Install

Clone this repository, then from its folder:

```bash
bin/install.sh
```

The script builds the app, copies it to `~/Applications/MagicIsland.app`, links the `island` command into `~/.local/bin` and starts the island. Make sure `~/.local/bin` is in your `PATH`.

### Start at login

```bash
bin/login-item.sh on
```

This adds a launch agent that opens the island at every login. Remove it with `bin/login-item.sh off`.

## Commands

The fastest way to start a timer is the `island` command with no arguments: it starts the last timer again.

```
island                  start the last timer
island 25               25 minutes (also 90s, 1h30m, 2:30)
island 10 pasta         timer with a name
island focus            start a favorite by name (a prefix is enough: island f)
island pause            pause / resume
island stop             stop the timer
island status           remaining time
island list             list the favorites
island save tea 3m      save a favorite
island rm tea           delete a favorite
island settings         open the settings
island quit             quit the island
```

Commands that start a timer open the island by themselves when it is not running.

## Keyboard shortcuts

| Keys | Action |
| --- | --- |
| ⌃⌥⌘T | start the last timer |
| ⌃⌥⌘1 … ⌃⌥⌘9 | start the favorite in that position |
| ⌃⌥⌘P | pause / resume |
| ⌃⌥⌘X | stop the timer |
| ⌃⌥⌘, | open the settings |

Shortcuts work while the island is running. The same list is shown in the settings.

## Favorites

Open the settings from the gear in the island, with `island settings` or with ⌃⌥⌘, to add, rename, reorder (drag) and delete favorites. Durations accept `25m`, `90s`, `1h30m` or `2:30`.

Favorites, the last timer and the running timer are stored in `~/Library/Application Support/MagicIsland/store.json`.

## Good to know

- The app follows the system language: Italian when it comes first, English otherwise.
- On a Mac without a notch the island hangs from the top centre of the screen. This mode has not been tested on real hardware yet.
- Magic Island is an independent project, not affiliated with Apple.

## Uninstall

```bash
bin/login-item.sh off
```

```bash
island quit
```

```bash
rm -rf ~/Applications/MagicIsland.app ~/.local/bin/island ~/Library/Application\ Support/MagicIsland
```

## Development

```bash
swift test
```

- `Sources/IslandCore`: durations, favorites, timer, commands and storage.
- `Sources/MagicIsland`: the app (panel over the notch, SwiftUI views, settings, shortcuts).
- `Sources/IslandCommandLine`: the `island` command.
- `bin/make-icon.swift`: redraws the app icon (`swift bin/make-icon.swift`).

## License

Released under the [MIT license](LICENSE).
