; Webweaver Rod. The venom and the spiders work by themselves, so the script keeps to the fish.
; The track is grey in the middle, the bar dark red. It stands 60 pixels higher than others.
; Colours: samples in FischMacro by NoOnesZ (MIT licence).
RODS["Webweaver Rod"] := WebweaverRod
class WebweaverRod extends ReelController {
    static LOOK := {dy: -60, bar: p => (p >> 8 & 255) <= 0x18 && (p >> 16) >= 0x2C && (p >> 16) <= 0xA0 && (p & 255) <= 0x3E, rows: [-4, -1, 2, 5], gap: 24, also: []
        , fish: [[0x700709, 34], [0xB40B0F, 34]], marks: [-28, -25, 21, 25]}
    Smallest := 0.05
}
