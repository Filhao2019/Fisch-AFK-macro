; Tryhard Rod. The narrowest bar of all: 13 to 17% of the track with a Control enchantment. The rod
; needs one. No minigame of its own.
; Colours: samples in FischMacro by NoOnesZ (MIT licence) and the wiki GIF.
RODS["Tryhard Rod"] := TryhardRod
class TryhardRod extends ReelController {
    static LOOK := {dy: 0, bar: [[0xB00709, 18], [0x920519, 18], [0xCE0405, 18], [0xEE0205, 18], [0x3F0807, 10]], rows: [-6, 6, 12]
        , fish: [[0x5F0304, 12], [0x4C0F16, 12]], marks: [-10, -5, 5, 10]}
    Smallest := 0.02
}
