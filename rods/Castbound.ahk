; Castbound. On a perfect catch the bar slowly gets narrower; once the fish leaves it, it stays
; narrow. The script follows the width and keeps to the fish. The marker is a violet sword.
; Colours: samples in FischMacro by NoOnesZ (MIT licence) and the wiki picture.
RODS["Castbound"] := Castbound
class Castbound extends ReelController {
    static LOOK := {dy: 0, rows: [-12, -6, 0], marks: [-17, -12, 0]
        , bar: p => (m := Max(p >> 16, p >> 8 & 255, p & 255)) >= 0xC4 && m - Min(p >> 16, p >> 8 & 255, p & 255) >= 0x2C     ; bright and colourful
        , fish: p => (b := p & 255) >= 0x70 && (g := p >> 8 & 255) <= 0x44 && b - g >= 0x44 && (p >> 16) <= 0x84}
    Stretch := true, Smallest := 0.05
}
