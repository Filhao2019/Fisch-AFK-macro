; Ruinous Oath. On a perfect catch the bar gets narrower and turns from white to red; when the fish
; leaves it, it is white and wide again. The script follows the width. Normal marker.
; Colours measured in the pictures on fischipedia.org.
RODS["Ruinous Oath"] := RuinousOath
class RuinousOath extends ReelController {
    static LOOK := {dy: 0, rows: [-10, -5, 6], fish: [[0x434B5B, 17]], marks: [-27, -22, 22, 27], faint: true
        , bar: [[0xF6F6F6, 12], [0xFF1414, 26], [0xFF4646, 28], [0xFF7878, 28], [0xFFAAAA, 28], [0xFFD7D7, 24], [0x4A3A2D, 10]]}     ; brown: the fish is outside
    Stretch := true, Smallest := 0.05
}
