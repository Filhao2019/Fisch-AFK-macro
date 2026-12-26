# Fisch AFK macro

An AutoHotkey v2 script that runs the fishing loop in the Roblox game Fisch: cast, shake, reel, repeat. It reads pixels on the screen and simulates mouse and keyboard input. It does not read game memory or inject anything.

> [!WARNING]
> Macros can get your account banned. There are community reports of Fisch bans for macro use, and the game is reported to have anti-AFK checks. This script does nothing to avoid detection. Use it at your own risk.

## Status

Tested only against a mock game window, not in Fisch itself. Real clicks, key presses, the hotkeys and the `Nav` shake mode have not been tested yet. In simulation, rods with low Resilience and low Control lose the fish often.

## Setup

1. Install [AutoHotkey v2](https://www.autohotkey.com/).
2. Set Windows display scaling to 100%. Turn off HDR, Night Light and colour filters.
3. Maximize Roblox and set graphics to 1. In Fisch, turn on **Allow Shake Button Misclicking**.
4. Open `FischMacro.ahk` in a text editor and set `CONTROL` and `RESILIENCE` from your rod's card.
5. Put the rod in slot 1, equip it, and point the camera down at the water.
6. Run the script and press `F1`.

## Hotkeys

| Key | Action |
|---|---|
| `F1` | Start |
| `F2` | Pause / resume |
| `F3` | Stop and reload the script |
| `Shift+F3` | Exit |
| `F4` | Show the scan boxes and the colour under the cursor |

## Calibration

- **Scan boxes:** press `F4` during a minigame. The lower box should fit the reel track. If not, update `R_BAR` with the positions shown at the track's corners.
- **Colours:** hover over the fish marker, bar and arrow, then update the `C_` values if they differ. Some rods use other colours.
- **Cast:** change `CAST_HOLD` in 50 ms steps until the power bar fills.
- **Reeling:** raise `BRAKE` by 0.05 if the bar overshoots. Lower `KP` if it jitters.
- **Slow bites:** raise `STALL_MS` if the script resets before a fish bites.

The default colours and scan regions come from existing public Fisch macros.
