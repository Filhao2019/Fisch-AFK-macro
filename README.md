# Fisch AFK macro

An AutoHotkey v2 script that runs the fishing loop in the Roblox game Fisch: cast, shake, reel, repeat. It can also play the minigames of some special rods. It reads pixels on the screen and simulates mouse and keyboard input. It does not read game memory or inject anything.

> [!WARNING]
> Macros can get your account banned. There are community reports of Fisch bans for macro use, and the game is reported to have anti-AFK checks. This script does nothing to avoid detection. Use it at your own risk.

## Status

Early version. All testing in the real game was on one PC, on 26 and 27 December 2026:

- **Longest run:** 36 minutes, 148 fights, no resets. That was with `CAST_MODE := "Perfect"` and an earlier build of this version. The log counts fights, not catches.
- **Instant casting (now the default):** in a 23 minute run it had 59 fights and 24 resets, then stopped by itself. The likely cause is scenery mistaken for the power bar. The script now ignores shapes that stand still, but **that fix has only been tested on saved recordings, not in the game**.
- **Perfect casting at different ping:** on a mock window with an evenly moving power bar, 28 to 30 of 30 casts were perfect at each fixed delay from 10 to 300 ms, and 29 of 30 at 500 ms. The real bar moves less evenly, so expect less in the game. Changing ping was not tested.

In simulation, a rod with 10% Resilience and 0 Control keeps the fish in the bar only about 75% of the time.

- **Special rods and the shorter wait after a catch:** not played in the game yet. See the table below for what each rod was checked against.

Not tested: runs of an hour or more, white control bars in the game, the `Nav` shake mode and other resolutions.

## Setup

1. Install [AutoHotkey v2](https://www.autohotkey.com/).
2. Set Windows display scaling to 100%. Turn off HDR, Night Light and colour filters.
3. Make Roblox full screen or maximized and set graphics to 1. In Fisch, turn on **Allow Shake Button Misclicking**.
4. Put the rod in slot 1, equip it and stand close to open water, facing it. The power bar beside your character must be visible. Keep grass and white scenery out of view where you can.
5. Turn off shift lock and zoom out of first person. Otherwise the clicks turn the camera.
6. Run `FischMacro.ahk` and press `F1`.

7. For a special rod, also do the steps in the next section.

Optional: set `CONTROL` at the top of the script to the value on your rod's card. The script also measures the bar width in each fight.

## Special rods

Some rods change the reeling minigame. Each has its own file in the `rods` folder:

1. Download the file of your rod and put it in a folder called `rods` next to `FischMacro.ahk`. You only need the one you use.
2. Set `ROD` at the top of `FischMacro.ahk` to the file name without `.ahk`, for example `global ROD := "Pinion's Aria"`. It is set to `"Lemonade Serenade"` now. Use `""` for normal reeling.

| Rod | What the script does | Checked against |
|---|---|---|
| Lemonade Serenade | Follows the bar while it is squeezed. The quick taps make the lemon drops by themselves | Recordings of 5 real fights, simulation |
| Pinion's Aria | Puts the bar under the next note, and keeps the fish in it if both fit | Simulation, drawn pictures |
| Tranquility Rod | Presses D F J K when a note reaches the line. Leave the keys and the falling direction on their defaults | Drawn pictures |
| Dreambreaker | Notices when the controls are swapped, and swaps too | Simulation |
| Requiem | Presses and lets go every 0.2 s for the bonus. Raise `PRESS` and `PAUSE` in its file if the line snaps | Simulation, one wiki picture |
| MiguRod | Moves the bar away from the "!" marks before the slash. Does not play the Shift counterattack | Simulation, wiki picture and GIF |

If a rod is not followed, use `F4` to read its colours and change `Skins` in its file, in the same order as `BAR_SKINS`. Rod skins with other colours need this too.

To add a rod: copy a file in `rods`, change the class, and add an `#Include` line under `RODS` in `FischMacro.ahk`. `tests\rods.ahk` plays simulated fights and shows if the file beats normal reeling.

The rules of the rods come from [fischipedia.org](https://fischipedia.org/wiki/Fishing_Rods). The note colour, the lane layout and the click speed for Requiem come from DeepFish by Yato.

## Hotkeys

| Key | Action |
|---|---|
| `F1` | Start |
| `F2` | Pause / resume |
| `F3` | Stop and reload the script |
| `Shift+F3` | Exit |
| `F4` | Show the scan boxes and the colour under the cursor |

## Casting modes

Set `CAST_MODE` at the top of the script:

- `"Instant"` (default): lets go as soon as the power bar shows up. Fast, but the casts are short and rarely perfect.
- `"Perfect"`: waits for the green zone. It measures the delay between letting go and the game reacting, and remembers it in `FischMacro.ini`.
- `"Timed"`: always holds for `CAST_HOLD` ms.

## When it gets stuck

Without a fight for a while, the script puts the rod away, takes it out again and casts. After 5 of these resets in a row (`MAX_RESETS`) it stops and shows a message. `FischMacro.log` shows what happened before that. Set `LOG_ON := false` to turn the log off.

## Calibration

Settings are at the top of `FischMacro.ahk`. Save the file and press `F3` to load a change.

- **Perfect mode misses the green zone:** the delay is learned after each cast, so give it a few casts. To set it by hand, use `AUTO_LEAD := false` and change `RELEASE_LEAD` (ms). Raise it if the script lets go too late.
- **Power bar not found:** the script lets go after about 1.6 seconds and carries on.
- **Control bar not followed:** some rods use other colours. Press `F4`, hover over the bar and its arrow, and add a line to `BAR_SKINS`.
- **Bar overshoots the fish:** lower `BRAKE` by 0.1.
- **Scan boxes:** press `F4` during a fight. The lower box should fit the reel track. If not, update `R_BAR`.
- **Casts start too early after a catch:** the script shortens the wait after a catch (`CATCH_PAUSE`) until a cast fails once, then goes back a step.
- **Slow bites:** raise `STALL_MS` and `SHAKE_MAX` if the script resets before a fish bites.

The default colours and regions come from existing public Fisch macros and from measurements in the game.
