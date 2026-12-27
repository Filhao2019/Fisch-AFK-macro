; Dreambreaker. After about 40% progress the controls are swapped: holding pushes the bar left.
; The script does not look for that moment. It compares how the bar moves with how it should
; move and swaps its own controls when the bar keeps going the other way.
RODS["Dreambreaker"] := Dreambreaker
class Dreambreaker extends ReelController {
    doubt := 0.0
    Step(fish, bar, dt) {
        old := this.a, hold := super.Step(fish, bar, dt)
        if bar != "" && Abs(this.miss) < 0.05 && this.x > this.half + 0.02 && this.x < 1 - this.half - 0.02
            this.doubt := 0.9 * this.doubt - Clamp(this.miss, -0.004, 0.004)
        if this.doubt < 0.008
            return hold
        this.dir := -this.dir, this.doubt := 0.0, this.a := Max(old, BAR_ACCEL)
        for s in this.sent                       ; these pushed the other way than was thought
            s[2] := -s[2]
        return !hold
    }
}
