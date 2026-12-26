# Fisch AFK macro

An AutoHotkey v2 script that runs the fishing loop in the Roblox game Fisch: cast, shake, reel, repeat. It reads pixels on the screen and simulates mouse and keyboard input. It does not read game memory or inject anything.

> [!WARNING]
> Macros can get your account banned. There are community reports of Fisch bans for macro use, and the game is reported to have anti-AFK checks. This script does nothing to avoid detection. Use it at your own risk.

## Status

Early version, tested briefly in the real game at 1920x1080 with one rod (yellow control bar, about 50% wide):

- **Casting:** all 8 casts on the saved recordings were PERFECT. Two of the last five took about 8 seconds to release.
- **Loop:** the longest run was 5 full cycles in a row. In that run the fish never left the control bar while the bar was visible (98% of checks).

On a mock window, perfect casts went from 7 of 120 with the first version to 120 of 120. That dropped to 36 of 40 with more input delay, and to 14 of 40 when the power bar moved at an uneven speed.

In simulation, a rod with 10% Resilience and 0 Control keeps the fish in the bar only about 75% of the time.

Not tested in the game: pausing, a fish escaping the bar, white control bars, the `Nav` shake mode, other resolutions and long sessions.

## Setup

1. Install [AutoHotkey v2](https://www.autohotkey.com/).
2. Set Windows display scaling to 100%. Turn off HDR, Night Light and colour filters.
3. Make Roblox full screen or maximized and set graphics to 1. In Fisch, turn on **Allow Shake Button Misclicking**.
4. Put the rod in slot 1, equip it and face the water. The power bar beside your character must be visible.
5. Run `FischMacro.ahk` and press `F1`.

Optional: set `CONTROL` at the top of the script to the value on your rod's card. The script also measures the bar width in each fight.

## Hotkeys

| Key | Action |
|---|---|
| `F1` | Start |
| `F2` | Pause / resume |
| `F3` | Stop and reload the script |
| `Shift+F3` | Exit |
| `F4` | Show the scan boxes and the colour under the cursor |

## Calibration

Settings are at the top of `FischMacro.ahk`. Save the file and press `F3` to load a change.

- **Casts go past the top:** raise `RELEASE_LEAD` by 5. If they stop too low, lower it by 5.
- **Power bar not found:** the script falls back to holding for `CAST_HOLD` ms. `CAST_MODE := "Timed"` always does that.
- **Control bar not followed:** some rods use other colours. Press `F4`, hover over the bar and its arrow, and add a line to `BAR_SKINS`.
- **Bar overshoots the fish:** lower `BRAKE` by 0.1.
- **Scan boxes:** press `F4` during a fight. The lower box should fit the reel track. If not, update `R_BAR`.
- **Slow bites:** raise `STALL_MS` if the script resets before a fish bites.

The default colours and regions come from existing public Fisch macros and from measurements in the game.
