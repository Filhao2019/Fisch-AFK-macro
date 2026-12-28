; Chasm-Stalker. A whirlpool pulls the fish now and then and makes the bar a little narrower while
; the bar is on it. Staying with the fish is worth more than avoiding it, so the script does that.
; Colours: samples in FischMacro by NoOnesZ (MIT licence).
RODS["Chasm-Stalker"] := ChasmStalker
class ChasmStalker extends ReelController {
    static LOOK := {dy: 0, rows: [-12, -6, 6], marks: [-12, -8, 8, 12]
        , bar: p => (r := p >> 16) >= 0x86 && r < 0xC0 && r - (g := p >> 8 & 255) >= 0x40 && g >= 0x2C && (p & 255) - g < 24
        , fish: p => (r := p >> 16) >= 0x68 && r <= 0x85 && r - (g := p >> 8 & 255) >= 0x36 && g >= 0x26 && g <= 0x42}
    Stretch := true
}
