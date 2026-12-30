# Fisch AFK macro

An AutoHotkey v2 script that runs the fishing loop in the Roblox game Fisch: cast, shake, reel, repeat. It can also play the minigames of some special rods, and has a window with settings for each rod. It reads pixels on the screen and simulates mouse and keyboard input. It does not read game memory or inject anything.

> [!WARNING]
> Macros can get your account banned. There are community reports of Fisch bans for macro use, and the game is reported to have anti-AFK checks. This script does nothing to avoid detection. Use it at your own risk.

## Status

Early version. All testing in the real game was on one PC, on 26 to 30 December 2026. The log counts fights, not catches.

- **Longest run:** 3 hours 5 minutes with Pinion's Aria, 738 fights, 6 resets. It recovered from each reset by itself. In that run the script stood still once for almost 9 minutes. This was with an earlier build, which still looked for the power bar in `Instant`.
- **`Smart` shaking and the new `Instant` cast (now the defaults):** about 250 casts with Lemonade Serenade in 49 minutes, no resets. The longest run was 27 minutes with 143 fights. In about 90 casts the script had to shake, in the others the fish came by itself.
- **Pinion's Aria:** new steering since 30 December. In its last test, 6 real fights with 56 notes, checked in a recording, no note was missed, with at most 11 in a row. The test kept off easy fish on purpose to make those fights longer. It then made perfect catches of a Scylla (25 notes in a row, recorded) and a Witherbloom (29 in a row, from the log and the player's report). A first try at the Witherbloom was lost after 6 notes without a missed note: the fish got away before Resonance. Heavy programs in the background can make it miss notes. The version before it was checked frame by frame in recordings of 27 fights, all landed. They include a Megalodon as a perfect catch, with 13 notes in a row and the bar at times only 13% of the track wide.
- **Perfect casting at different ping:** on a mock window with an evenly moving power bar, 28 to 30 of 30 casts were perfect at each fixed delay from 10 to 300 ms, and 29 of 30 at 500 ms. The real bar moves less evenly, so expect less in the game. Changing ping was not tested.
- **The other special rods (26 of 28):** not used in the game yet. The table below shows what each rod was checked against. Expect some of them to need changes.

In simulation, a rod with 10% Resilience and 0 Control keeps the fish in the bar only about 75% of the time.

Not tested: other hold times for `Instant` than 300 ms, picking your own colours in the real game, other rod skins and other resolutions. The new window has passed its own tests, but has not been used during a real run yet.

## Setup

1. Install [AutoHotkey v2](https://www.autohotkey.com/).
2. Set Windows display scaling to 100%. Turn off HDR, Night Light and colour filters.
3. Make Roblox full screen or maximized and set graphics to 1.
4. Put the rod in slot 1, equip it and stand close to open water, facing it. For `Perfect` casts the power bar beside your character must be visible, so keep grass and white scenery out of view where you can.
5. Turn off shift lock and zoom out of first person.
6. Run `FischMacro.ahk`. Keep the `ui` and `rods` folders next to it.
7. Choose your rod in the window and press `F1`. Shaking works by itself (next section).

Optional: set **Control** to the value on your rod's card. The script also measures the bar width in each fight.

## Rod profiles

Each rod has its own settings, which are saved in `FischProfiles.ini`. Choose a rod in the window to load them. You can add your own profiles. With **Auto-save** on (the default) every change is saved at once. With it off, the script uses a change only after you press **Save**.

**Shaking** has three values:

- `Smart` (default): waits up to 2 seconds for the fish. Only if it does not come by itself, the script shakes as described under `Shake`. Works with any Lure Speed, also when a bait changes it.
- `Disabled`: for a rod with 100% Lure Speed or more, bait and enchants included. No shake prompt shows up, so the script only waits for the fish.
- `Shake`: for a rod below 100%. Right after the cast, the script turns on UI navigation in Roblox and presses Enter until the fight starts. Type the key that turns UI navigation on in Roblox (`\` unless you changed it). It is the same for all rods.

The script no longer clicks on the prompts. In one run it clicked on scenery, which turned the camera, and the next five casts failed.

## Special rods

Some rods change the reeling minigame. Each has its own file in the `rods` folder:

1. Download the file of your rod and put it in a folder called `rods` next to `FischMacro.ahk`. You only need the one you use.
2. Choose the rod in the window. `Other rod` is normal reeling.

| Rod | What the script does | Checked against |
|---|---|---|
| Lemonade Serenade | Follows the bar while it is squeezed. The quick taps make the lemon drops by themselves | Recordings of 5 real fights, simulation |
| Pinion's Aria | Goes for a perfect catch, so notes come before the fish. Follows the fish, moves under each note before it lands, and keeps both if they fit. After 7 notes in a row it goes from note to note and thinks one note ahead. `SAFETY` in its file sets how early it leaves the fish | 7 recorded real fights, recordings of 6 other fights, simulation |
| Tranquility Rod | Presses D F J K when a note reaches the line. Leave the keys and the falling direction on their defaults | Drawn pictures |
| Dreambreaker | Notices when the controls are swapped, and swaps too | Simulation |
| Requiem | Presses and lets go every 0.2 s for the bonus. Raise `PRESS` and `PAUSE` in its file if the line snaps | Simulation, one wiki picture |
| MiguRod | Moves the bar away from the "!" marks before the slash. Does not play the Shift counterattack | Simulation, wiki picture and GIF |
| Bellona's Waraxe | Reels both fish at once: left button for the left bar, right button for the right one | Drawn fights. Track position from a video frame |
| Stellarwave Melody | Clicks the zodiac signs in the order in which they show up | Drawn fights |
| Oppressor | Presses the action key when the corners around the ball close in. **The right moment is a guess** (`PRESS` in its file) | Colour samples, drawn fights. Bar and marker found in 4 of 4 video frames |
| Record Breaker | Presses the action key when the notch is on the yellow part | Colour samples, drawn fights. Record found in 5 of 5 video frames, at both heights. Bar and marker found in 7 of 9 video frames |
| Black Fairy | Presses the action key when the knife is over the star | Colour samples, drawn fights. Bar and marker found in 7 of 9 video frames |
| Xorcist | Right-clicks every 4 seconds to spend static | Colour samples, drawn fights. Bar and marker found in 7 of 9 video frames |
| Castbound | Follows the bar while it gets narrower | Wiki picture, colour samples, simulation. Bar and marker found in 3 of 3 video frames |
| Lullaby | Presses only while a part of the ring is lit | Two wiki GIFs (2 of its 6 modes), simulation. Bar and marker found in 2 of 4 video frames |
| Remembrance | Follows the white fish | Wiki pictures, colour samples, drawn fights. Bar and marker found in 3 of 4 video frames |
| Chasm-Stalker | Follows the fish, also through whirlpools | Colour samples, drawn fights. Bar and marker found in 4 of 5 video frames |
| Noiseform | Goes to the zone that the big sign shows. **The sign was only tested with drawn pictures** | Colour samples, drawn fights. Bar and marker found in 8 of 8 video frames |
| Doomsekkar Rod | Keeps the bar on the fish, which sets off the bombs | Drawn fights. Bar and marker found in 6 of 6 video frames |
| Tryhard Rod | Follows the fish with a very narrow bar. The rod needs a Control enchantment | Wiki GIF, colour samples. Bar and marker found in 2 of 2 video frames |
| Nates Blade | Follows the bar while it gets wider | Wiki picture and GIF, simulation. Bar and marker found in 9 of 9 video frames |
| Ruinous Oath | Follows the bar while it gets narrower and turns red | Two wiki GIFs, simulation. Bar and marker found in 2 of 2 video frames |
| Halibut Harpoon | Keeps the fish and the "!" in the bar together, if they fit | Wiki picture, colour samples, simulation. Bar and marker found in 2 of 2 video frames |
| Webweaver Rod | Keeps the bar on the fish | Colour samples, drawn fights. Bar and marker found in 11 of 12 video frames |
| Fabulous Rod | Follows the bar while it changes its width | Wiki picture and GIF. Bar and marker found in 1 of 1 video frames |
| D.R.E.D. | Keeps both fish on the bar if they fit, otherwise the nearer one | One video frame, colour samples, drawn pictures |
| Verdant Oath | Keeps the fish in the green part, away from the wood | A screenshot from the game, bar and marker found in 7 of 7 video frames, simulation |
| Astraeus Serenade | Keeps the bar on the fish. The stars hit by themselves | The colours of a screenshot, the wiki picture, two video frames |
| Masterline Rod | Keeps the bar on the fish. The rays hit by themselves. A passive borrowed from another rod is not played | The colours of a screenshot, the wiki picture, four video frames |

Record Breaker and Black Fairy need the key for Special Action. It is Shift unless you changed it in Fisch; set it on the Minigame page.

### Skins and other colours

Each rod has recommended colours for its normal look. If you use a skin, or the script does not follow the bar:

1. On the Minigame page, set **Colours to look for** to `My own colours`.
2. Reel one fish by yourself and press `F6` while you can see the bar and the fish marker. This saves a picture of the lower part of the game as `FischBar.bmp`.
3. Press **Pick colours...**. Click the bar, then the thin fish marker. For some rods there is a third step for the thing in the minigame, such as the "!" of Halibut Harpoon.
4. After each click the window says what to do next, and lines show where the script sees the bar and the marker. If they fit, press **Use these colours**.

The third choice, `None: look for lines`, finds the edges of the bar and the marker instead of colours. Use it if you cannot pick colours. It needs the right **Control** value and is less exact: on single video frames of the special rods it found the bar in about one of three.

Set it back to `Recommended` at any time. Your picks are kept for each profile. Tranquility Rod has no bar, so there is nothing to pick.

To add a rod: copy a file in `rods`, change the class, add an `#Include` line under `RODS` in `FischMacro.ahk`, and a line to `Profiles.Rods` and `RodHelp` in `ui\SettingsUI.ahk`. `tests\rods.ahk` plays simulated fights and shows if the file beats normal reeling. `tests\loop.ahk` checks casting, shaking and pausing without the game.

The rules of the rods come from [fischipedia.org](https://fischipedia.org/wiki/Fishing_Rods). The lane layout and the click speed for Requiem come from DeepFish by Yato. The keyboard-only shaking follows what FischMate does; no code was copied from either.

The bar colours of 14 rods and the layout of Stellarwave Melody and Lullaby come from [FischMacro by NoOnesZ](https://github.com/NoOnesZ/FischMacro) (MIT licence). The place of Black Fairy's knife and the buttons for Bellona's Waraxe come from [FischFlow by Dimasbdev](https://github.com/Dimasbdev/Fisch-Flow-Macro). The idea to look for lines, the meaning of Noiseform's signs and some bar colours come from DeepFish by Yato. The code was written new.

## Legionnaire Lamprey

This fish attacks the bar while you reel it, and a fight of about 60 seconds follows the catch. Tick **Dodge its attacks and play its boss fight** on the Minigame page (off by default, the same for all profiles). Turn it off again for other fish: scenery or rod effects can look like an attack. You need `rods\Legionnaire Lamprey.ahk`.

- **Red swords and orange fields:** the bar leaves just in time and goes back to the fish.
- **Boss fight:** starts by itself after the catch. To repeat it, talk to the Overseer and press `F1` when the bar is on the screen.
- **Arrows from the sides are not dodged.** How they fly is not known yet.

**Not used in the game yet.** Swords, fields, health and spears were read correctly in the video frames that show them clearly (11 checks in 7 frames). In simulation 0 to 6% of the attacks hit in the boss fight instead of about 20%, but the timing (1 second of warning) comes from the wiki and the reach of a sword is a guess. The log notes each loss of health in the boss fight and what was on the screen.

## Hotkeys

| Key | Action |
|---|---|
| `F1` | Start |
| `F2` | Pause / resume |
| `F3` | Stop and reload the script |
| `Shift+F3` | Exit |
| `F4` | Show the scan boxes and the colour under the cursor |
| `F6` | Save a picture for picking your own colours |

## Casting modes

Choose one in the window:

- `Instant` (default): holds the button for a short fixed time (300 ms, can be changed for each rod) and lets go, without looking at the power bar. Fast, but the casts are short and rarely perfect.
- `Perfect`: waits for the green zone. It measures the delay between letting go and the game reacting, and remembers it in `FischMacro.ini`.
- `Timed`: the same as `Instant` with its own, longer time (1000 ms).

## When it gets stuck

Without a fight for a while, the script puts the rod away, takes it out again and casts. After 5 of these resets in a row it stops and shows a message. `FischMacro.log` shows what happened before that. The log can be turned off in the window.

## Calibration

Most settings are in the window. Colours and scan boxes are at the top of `FischMacro.ahk`: save the file and press `F3` to load a change.

- **Perfect mode misses the green zone:** the delay is learned after each cast, so give it a few casts. To set it by hand, turn off the automatic delay on the Cast page and change the release lead (ms). Raise it if the script lets go too late.
- **Power bar not found in Perfect mode:** the script lets go after about 1.6 seconds and carries on.
- **Control bar not followed:** pick your own colours, see "Skins and other colours".
- **Bar overshoots the fish:** lower the brake value by 0.1.
- **Scan boxes:** press `F4` during a fight. The lower box should fit the reel track. If not, update `R_BAR`.
- **Casts start too early after a catch:** the script shortens the wait after a catch until a cast fails once, then goes back a step. If it still happens, change the hold time on the Cast page.
- **Slow bites:** raise the stall time (`Disabled`) or the shake time (`Smart` and `Shake`) if the script resets before a fish bites.

The default colours and regions come from existing public Fisch macros and from measurements in the game.
