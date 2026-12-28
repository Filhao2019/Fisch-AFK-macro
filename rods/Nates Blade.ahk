; Nates Blade. The bar starts at 30% and gets wider all the time. The marker is a yellow fish.
; Colours: samples in FischMacro by NoOnesZ (MIT licence) and wiki pictures.
RODS["Nates Blade"] := NatesBlade
class NatesBlade extends ReelController {
    static LOOK := {dy: 0, rows: [-12, -6, 6], marks: [-8, -4, 0, 4]
        , bar: p => (r := p >> 16) >= 0x8E && (p >> 8 & 255) <= 0x38 && (p & 255) <= 0x3C && r - (p >> 8 & 255) >= 0x68
        , fish: p => (r := p >> 16) >= 0xC0 && (p >> 8 & 255) >= 0x54 && r - (p & 255) >= 0x64
        , bar2: [[0x7C0404, 15], [0x7F0404, 15]], fish2: [[0x860502, 10]]}
    Stretch := true
}
