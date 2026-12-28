; Record Breaker. Every 10 seconds a record shows up above the bar. A white notch turns on it, and
; the action key has to be pressed when the notch is on the yellow part of the pink zone. A miss
; costs progress and makes the bar slower.
; Colours: samples in FischMacro by NoOnesZ (MIT licence). The record was measured in five
; video frames: it stood at two different heights, so the script looks for its colourful middle.
RODS["Record Breaker"] := RecordBreaker
class RecordBreaker extends ReelController {
    static LEAD := 0.03                          ; seconds from pressing to the game reacting
    static ZONE_R := 126, NOTCH_R := 107         ; radius in pixels at 1080
    static LOOK := {dy: 0, bar: [[0xD44E50, 20], [0xD04553, 24], [0x4B1317, 12]], rows: [-12, -8, -4]     ; dark: the fish is outside
        , fish: p => (g := p >> 8 & 255) >= 0x40 && g <= 0x6C && (b := p & 255) >= g && b <= 0x7A && (p >> 16) >= 0x3A && (p >> 16) <= 0x9A, marks: [-4, 2, 6, 9]}
    disc := "", mid := "", looked := -9.0, meet := Meeting(), turned := "", last := 0, pressed := -9.0
    Look(area, now) {
        if !this.disc
            this.disc := Grab([0.42, 0.19, 0.58, 0.54])
        if now - this.pressed < 1.5
            return
        this.disc.Shot()
        if (wait := this.Turn(this.disc, this.disc.t)) != "" && wait - RecordBreaker.LEAD < 0.012
            this.pressed := now, this.meet := Meeting(), this.turned := "", Tap(ACTION_KEY)
    }
    ; Middle of the record as [x, y] in the picture, or "": a light spot with dark all around it.
    Middle(disc) {
        u := ch / 1080, x := disc.w / 2, y := Round(150 * u), best := ""
        while y < disc.h - 90 * u && best = "" {
            dark := light := 0
            loop 16 {
                a := A_Index * 0.392699, p := disc.Px(Round(x + 60 * u * Cos(a)), Round(y + 60 * u * Sin(a))), dark += Max(p >> 16, p >> 8 & 255, p & 255) < 80
                p := disc.Px(Round(x + 16 * u * Cos(a)), Round(y + 16 * u * Sin(a))), light += Max(p >> 16, p >> 8 & 255, p & 255) >= 90
            }
            if dark >= 15 && light >= 12
                best := y
            y += Max(2, Round(4 * u))
        }
        if best = ""
            return ""
        n := sx := sy := 0, r := Round(40 * u), step := Max(1, Round(2 * u)), j := -r    ; the middle of all light pixels there
        while j <= r {
            i := -r
            while i <= r {
                p := disc.Px(Round(x) + i, best + j)
                if Max(p >> 16, p >> 8 & 255, p & 255) >= 90
                    n++, sx += i, sy += j
                i += step
            }
            j += step
        }
        return n ? [Round(x) + sx / n, best + sy / n] : ""
    }
    ; Seconds until the notch is on the yellow part, or "".
    Turn(disc, t) {
        if t - this.looked > 0.25 || t < this.looked
            this.mid := this.Middle(disc), this.looked := t
        if !this.mid
            return ""
        zone := this.Angle(disc, RecordBreaker.ZONE_R, (r, g, b) => ownGame.Length ? OneOf(r << 16 | g << 8 | b, ownGame) : r > 195 && g > 165 && r - b > 55)
        notch := this.Angle(disc, RecordBreaker.NOTCH_R, (r, g, b) => Min(r, g, b) > 200)
        if zone = "" || notch = ""
            return ""
        ; Angles start again after a full turn: count on from the last one.
        this.turned := this.turned = "" ? notch : this.turned + Mod(notch - this.last + 540, 360) - 180, this.last := notch
        this.meet.Add(t, this.turned)
        if this.meet.In(0, t) = "" || Abs(speed := this.meet.speed) < 20
            return ""
        way := Mod((speed > 0 ? zone - notch : notch - zone) + 720, 360)
        return way / Abs(speed)
    }
    ; Middle of the things on a circle that fit, in degrees, or "".
    Angle(disc, radius, fits) {
        u := ch / 1080, sx := sy := n := 0
        loop 120 {
            a := A_Index * 3 * 0.017453293, x := Round(this.mid[1] + radius * u * Cos(a)), y := Round(this.mid[2] + radius * u * Sin(a))
            p := disc.Px(Clamp(x, 0, disc.w - 1), Clamp(y, 0, disc.h - 1))
            if fits(p >> 16, p >> 8 & 255, p & 255)
                sx += Cos(a), sy += Sin(a), n++
        }
        if !n || n > 14 || Sqrt(sx * sx + sy * sy) < 0.9 * n     ; more than one place: not the notch
            return ""
        return Mod(DllCall("msvcrt\atan2", "Double", sy, "Double", sx, "CDecl Double") * 57.29578 + 360, 360)
    }
}
