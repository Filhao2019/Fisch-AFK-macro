; Remembrance. A white fish to follow and a dark one that takes progress away while it is in the bar.
; The bar follows the white one. Moving aside to leave the dark one out was tried in simulated
; fights: it lost the white fish more often and caught less.
; Living mode has a light bar, Departed mode a dark one. This UI stands 33 pixels higher.
; Colours: samples in FischMacro by NoOnesZ (MIT licence) and wiki pictures.
RODS["Remembrance"] := Remembrance
class Remembrance extends ReelController {
    static LOOK := {dy: -33, bar: [[0x464646, 9], [0xCDCDCD, 34], [0x523330, 12]], rows: [-10, -5, 8]     ; red-brown: the white fish is outside
        , fish: [[0xF6FAFA, 18]], marks: [-25, -22, 22, 25]}
}
