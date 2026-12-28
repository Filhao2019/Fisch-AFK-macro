; Fabulous Rod. Every third slash makes the bar 20% wider for about 3 seconds and tints it lilac.
; The script follows the width.
; Colours: samples in FischMacro by NoOnesZ (MIT licence) and wiki pictures.
RODS["Fabulous Rod"] := FabulousRod
class FabulousRod extends ReelController {
    static LOOK := {dy: 0, rows: [-12, -7, -2], marks: [-25, -21, 22, 25]
        , bar: p => Min(p >> 16, p >> 8 & 255, p & 255) >= 0xCE || OneOf(p, [[0xF9E0F0, 14], [0xF0EAF7, 13], [0xD9BDF5, 22], [0xC9B4D4, 14]])
        , fish: [[0xE8C1D1, 19]]}
    Stretch := true
}
