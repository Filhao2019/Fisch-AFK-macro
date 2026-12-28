; Lullaby. A pendulum swings over a ring above the bar. A press counts while a coloured part of the
; ring is lit; every other press costs 5% progress. Letting go is free. So the script presses only
; while a part is lit, and plans how long to hold until the next light. Works in all six modes.
; Colours: samples in FischMacro by NoOnesZ (MIT licence). Size of the ring: the same source, checked in the wiki GIFs.
RODS["Lullaby"] := Lullaby
class Lullaby extends ReelController {
    static LOOK := {dy: 0, also: [18], rows: [-12, -6, 6]
        , bar: p => Min(p >> 16, p >> 8 & 255, p & 255) >= 0xB8 && Max(p >> 16, p >> 8 & 255, p & 255) >= 0xF0 || OneOf(p, [[0xFDD6C7, 14], [0xFBE4C7, 18], [0xF0EED0, 16], [0xDDF2EE, 16], [0xFBF9FA, 7], [0x534B3D, 12]])        , fish: p => Max(p >> 16, p >> 8 & 255, p & 255) <= 0x34 || OneOf(p, [[0x262329, 18], [0x474147, 18]]), marks: [-25, -21, 21, 25]
        , marks2: [-22, -14, 14, 22]}            ; in front of dark scenery it shows only on the bar
    static RADIUS := 147                         ; of the ring, in pixels at 1080
    static FRESH := 0.11                         ; press only this long after a light came on: the shortest
                                                 ; one lasts 0.19 s, and a press needs time to arrive
    Stretch := true
    ring := "", drop := "", usual := [], before := [], lit := false, litAt := -9.0, unlitAt := -9.0, beat := 0.45, looks := 0
    down := false, until := 0.0
    Look(area, now) {
        if !this.ring
            this.ring := Grab([0.5 - 0.084, 0.8555 - 0.19, 0.5 + 0.084, 0.8555 - 0.02])
        this.ring.Shot(), this.See(this.ring, now)
    }
    ; Brightness on the ring in steps of 3 degrees, from left to right, for a ring whose middle is
    ; "drop" pixels below the middle of the bar.
    Rays(area, drop, radius) {
        u := ch / 1080, cy := area.h + 0.02 * ch + drop * u, out := []
        loop 47 {                                ; 159 to 21 degrees: the bar hides the rest
            a := (162 - 3 * A_Index) * 0.017453293
            x := Round(area.w / 2 + radius * u * Cos(a)), y := Round(cy - radius * u * Sin(a))
            p := x < 0 || y < 0 || x >= area.w || y >= area.h ? 0 : area.Px(x, y)
            out.Push(0.3 * (p >> 16) + 0.59 * (p >> 8 & 255) + 0.11 * (p & 255))
        }
        return out
    }
    ; The ring stands a little higher or lower on each screen: at the right height it is even across
    ; its width and different from what is inside and outside of it.
    FindRing(area) {
        best := 0, at := ""
        loop 16 {
            drop := -20 + 3 * (A_Index - 1), on := this.Rays(area, drop, 147), score := 0
            in1 := this.Rays(area, drop, 117), out1 := this.Rays(area, drop, 173), e0 := this.Rays(area, drop, 139), e1 := this.Rays(area, drop, 155)
            for i, v in on
                score += Abs(v - in1[i]) > 14 && Abs(v - out1[i]) > 14 && Abs(v - e0[i]) < 16 && Abs(v - e1[i]) < 16
            if score > best
                best := score, at := drop
        }
        return best >= 20 ? at : ""
    }
    See(area, now) {
        if this.drop = "" && (this.drop := this.FindRing(area)) = ""
            return
        rays := this.Rays(area, this.drop, Lullaby.RADIUS), run := bright := 0, lit := false, this.looks++
        for i, v in rays {
            if this.usual.Length < i
                this.usual.Push(v)
            ; The brightness without light: up slowly, and down once it stands still, because the
            ; pendulum also passes over the ring.
            still := this.before.Length >= i && Abs(v - this.before[i]) < 6
            this.usual[i] := v > this.usual[i] ? Min(v, this.usual[i] + 0.35) : still ? v : this.usual[i]
            if this.usual[i] >= 70
                run++, bright += v >= this.usual[i] + 24
            else
                lit := lit || run >= 4 && bright >= 0.6 * run, run := bright := 0
        }
        lit := lit || run >= 4 && bright >= 0.6 * run
        this.before := rays
        if lit && !this.lit && now - this.unlitAt > 0.08 {
            if now - this.litAt < 2
                this.beat += 0.4 * (now - this.litAt - this.beat)
            this.litAt := now
        }
        if this.lit && !lit
            this.unlitAt := now
        this.lit := lit, this.now := now
    }
    now := 0.0
    MayPress() => this.drop = "" ? this.looks = 0 : this.looks > 25 && this.lit && this.now - this.litAt < Lullaby.FRESH
    ; Presses only on a light. Then it chooses how long to hold, so that the bar is near the fish and
    ; slow when the next light comes.
    Push(target, x, v) {
        if this.down && running && !held         ; let go because the marker was hidden: wait for a light
            this.down := false
        if this.down {
            if this.t < this.until
                return true
            this.down := false
        }
        if !this.MayPress()
            return false
        a := this.a, long := Clamp(this.beat, 0.25, 0.9), least := 1e9, hold := 0
        loop 13 {
            d := long * (A_Index - 1) / 12, off := long - d, v1 := v + a * d
            end := x + v * d + a * d * d / 2 + v1 * off - a * off * off / 2, v2 := v1 - a * off
            cost := Abs(target - end - 0.35 * long * v2)
            if cost < least
                least := cost, hold := d
        }
        if hold < 0.03
            return false
        this.down := true, this.until := this.t + hold
        return true
    }
}
