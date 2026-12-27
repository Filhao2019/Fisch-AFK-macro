; Lemonade Serenade. Every 0.5 s of holding squeezes a drop out of the bar and makes the bar
; narrower. Short releases do not lose a half-made drop, and the release after it is finished
; lets it fall: +5% progress if it lands on the bar about 1 s later, +1% beside it.
; Measured in recordings of the game: the quick taps that keep the bar on the fish make about
; one drop every 1.5 s by themselves. Longer presses make a few more, but lose the fish more
; often, and the catch takes longer (tests\rods.ahk). So the taps stay, and the script follows
; the width of the bar while it is squeezed.
RODS["Lemonade Serenade"] := LemonadeSerenade
class LemonadeSerenade extends ReelController {
    Stretch := true
}
