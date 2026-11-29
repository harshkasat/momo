# Momo

A tiny pixel cat that lives in your Mac's menu bar and tells you when memory is getting out of hand.

Momo types away at its desk while memory is fine, sighs when it gets tight, and hammers the keys when it is time to close something. Click the cat to see what is using your memory and quit it with one click.

<p align="center">
  <img src="docs/menubar.gif" alt="The menu bar cat in its three moods: typing calmly with a teal screen, slumped with an amber screen, and hammering the keys with a red screen" width="720">
</p>

<p align="center">
  <img src="docs/popover.png" alt="Momo's popover: the pixel cat at its desk, the memory meter, and the heaviest apps with a close button on each" width="420">
</p>

## What it does

- **A cat in the menu bar** that shows memory health at a glance, in three moods:

  | Mood | When | The cat |
  | --- | --- | --- |
  | All good | Memory is comfortable | Types calmly, blinks, the screen glows teal |
  | Getting tight | Memory is running low or the Mac is swapping | Slows down, ears droop, the screen turns amber |
  | Time to free some memory | The Mac is under real pressure | Hammers the keys, the screen flashes red |

- **A glass popover** with the memory meter, swap, and the heaviest apps. An app's helper processes are folded into one row ("Arc, 31 helpers"), and a dev server running in a terminal shows which terminal it lives in.
- **Quit with one click.** The close button quits an app the normal way (like Cmd-Q, so it still asks about unsaved work). If the app is still open after 8 seconds, the row offers Force quit, with a confirmation. When the row disappears, Momo shows how much memory you freed.
- **Never quits what macOS needs.** Finder, the Dock, Spotlight, WindowServer, other system processes and Momo itself show a lock instead of a close button. Memory Momo cannot read (system processes) is shown as one "System and other" row.
- **One alert when it matters.** A notification appears only when the cat turns angry, at most once every 30 minutes. Clicking it opens the popover.
- **Open at login**, from a switch in the popover.

## How it decides the mood

The mood is the worst of three signals, read every 5 seconds and whenever macOS reports a pressure change:

1. **macOS's own memory pressure level** (normal, warning, critical).
2. **Free memory**: 45% or more is fine, 30 to 45% is tight, under 30% is angry.
3. **Swap**: actively swapping is tight; more swap than half your RAM while free memory is under 40% is angry. Swap size alone does not count, because it stays high long after the Mac has recovered.

To keep the cat from flickering, a worse mood shows after 10 seconds, and a better mood only after memory has been clearly better for a full minute. Every threshold is a share of RAM, so it fits any Mac.

Per-app memory is the same number as Activity Monitor's "Memory" column (it includes compressed memory).

## Privacy

Momo makes no network connections and stores nothing. It reads memory statistics from macOS and, for your own processes, their name, path and memory use. The only permission it asks for is notifications.

## Requirements

- macOS 26 or later
- Xcode or the Command Line Tools (`xcode-select --install`); Swift 6.2

## Build and install

```bash
git clone https://github.com/harshkasat/momo.git
cd momo
scripts/bundle.sh --install   # builds, signs for this Mac, copies to ~/Applications and starts it
```

`scripts/bundle.sh` without `--install` only builds `build/Momo.app`. The app is signed ad-hoc for your own Mac; it is not notarized.

Run the tests:

```bash
scripts/test.sh
```

Option-click the cat to cycle through the moods (tight, angry, fine, then back to live readings). Handy for checking the animations.

## Project layout

```
Sources/MomoCore/   Memory readings, mood rules, process grouping, the cat's pixel art (no UI; unit-tested)
Sources/Momo/       The menu bar app: status item, popover, animations, quitting, alerts, login item
Tests/              Unit tests (Swift Testing)
scripts/            bundle.sh (build and install), test.sh (run tests), render-art.sh (docs/menubar.gif)
```

## License

[MIT](LICENSE)
