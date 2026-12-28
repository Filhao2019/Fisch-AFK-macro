; Stellarwave Melody. At the start of a fight 12 zodiac signs come up along the track, one about
; every 0.2 s. They come in the order in which they have to be clicked, so the script notes the order
; and does not have to know the signs. The 12 stars above light up one by one and tell if a click
; counted. The marker hangs from a white or orange note above the bar.
; Places and colours: FischMacro by NoOnesZ (MIT licence), from recordings at 1920 x 1080.
RODS["Stellarwave Melody"] := StellarwaveMelody
class StellarwaveMelody extends ReelController {
    static ZONE := [0.2969, 0.8555 - 72 / 1080, 0.7031, 0.8555 + 37 / 1080]
    static MID := 11.5                           ; the bar stands this much lower than the normal one
    Stretch := true
    ; Bar: light blue over pink to violet, read near its upper edge, where no sign reaches.
    static Track(area, &fish, &left, &right, &arrow) {
        left := right := arrow := "", w := area.w, u := ch / 1080, bar := 72 * u + this.MID * u
        x := 0, from := -1, to := -1, l := 0, r := -1, y1 := Round(bar - 20 * u), y2 := Round(bar - 18 * u)
        while x < w {
            if this.IsBar(area.Px(x, y1)) && this.IsBar(area.Px(x, y2)) {
                if from < 0 || x - to > 27 * u
                    from := x
                to := x
                if to - from > r - l
                    l := from, r := to
            }
            x += 2
        }
        if r - l > 0.14 * w
            left := l / w, right := Min(1, (r + 2) / w)
        fish := this.Note(area, bar, u)
        if fish = ""                            ; its light blue line
            fish := FindMark(area, [[0xAFDAE8, 20]], [bar / u - area.h / 2 / u - 24, bar / u - area.h / 2 / u - 10, bar / u - area.h / 2 / u + 10])
    }
    static IsBar(p) => (b := p & 255) >= 105 && b >= (p >> 8 & 255) + 12 || (p >> 16) > 225 && (p >> 8 & 255) > 225 && b > 225
    static IsNote(p) => (r := p >> 16) >= 232 && ((g := p >> 8 & 255) >= 222 && (p & 255) >= 222 || r - (p & 255) >= 55 && g >= 75 && g <= 220)
    ; The head of the note: a filled disc about 20 pixels wide. The marker is a little to its right.
    static Note(area, bar, u) {
        votes := Map(), best := 0, at := ""
        y := Round(bar - 76 * u)
        while y < bar - 27 * u {
            if y >= 0 {
                x := 0, from := -1
                while x <= area.w {
                    if x < area.w && this.IsNote(area.Px(x, y))
                        from := from < 0 ? x : from
                    else if from >= 0 {
                        if x - from >= 12 * u && x - from <= 27 * u {
                            k := Round((from + x) / 2 / (6 * u)), votes[k] := votes.Get(k, 0) + 1
                            for near in [k - 1, k, k + 1]
                                if (n := votes.Get(near, 0) + votes.Get(near + 1, 0)) > best
                                    best := n, at := (from + x) / 2
                        }
                        from := -1
                    }
                    x += 2
                }
            }
            y += 3
        }
        return best >= 4 ? Min(1, (at + 6.6 * u) / area.w) : ""
    }
    ; --- The wheel ---
    static STARS := [0.0304, 0.0852, -141], SIGNS := [-0.1150, 0.1119]     ; first and step along the track; height from the bar
    sky := "", order := [], shown := Map(), clicked := 0, tried := -9.0
    Look(area, now) {
        if !this.sky
            this.sky := Grab([0.2969 - 0.16 * 0.4062, 0.8555 - 142 / 1080, 0.7031 + 0.16 * 0.4062, 0.8555 + 34 / 1080])
        this.sky.Shot(), next := this.Wheel(this.sky, now)
        if next
            this.tried := now, ClickAt((0.2969 + 0.4062 * (StellarwaveMelody.SIGNS[1] + (next - 1) * StellarwaveMelody.SIGNS[2])) * cw, 0.8555 * ch + StellarwaveMelody.MID * ch / 1080)
    }
    ; Returns the place (1 to 12) to click now, or 0.
    Wheel(sky, now) {
        lit := this.Lit(sky)
        if lit = "" {                            ; no stars: no wheel
            this.order := [], this.shown := Map(), this.clicked := 0
            return 0
        }
        loop 12 {
            seen := this.Sign(sky, A_Index)
            if seen = 1 && (n := this.shown[A_Index] := this.shown.Get(A_Index, 0) + 1) = 2
                this.order.Push(A_Index)         ; from the second look on: not a passing slash
            else if seen = 0 && this.shown.Get(A_Index, 0) < 2
                this.shown[A_Index] := 0
        }
        if lit > this.clicked
            this.clicked := lit, this.tried := -9.0
        if lit >= this.order.Length || now - this.tried < 0.45
            return 0
        return this.order[lit + 1]
    }
    ; How many stars are lit from the left, or "" if there are no stars.
    Lit(sky) {
        u := ch / 1080, w := 780 * u, x0 := 0.16 * 780 * u, stars := lit := 0
        for dy in [0, -4, 4, -9, 9] {
            y := Round((142 + StellarwaveMelody.MID + StellarwaveMelody.STARS[3] + dy) * u), stars := lit := 0
            loop 12 {
                p := sky.Px(Round(x0 + w * (StellarwaveMelody.STARS[1] + (A_Index - 1) * StellarwaveMelody.STARS[2])), Clamp(y, 0, sky.h - 1))
                r := p >> 16, g := p >> 8 & 255, b := p & 255, white := Min(r, g, b) > 170
                stars += white || b >= g + 38 && r >= g
                lit += white && lit = A_Index - 1
            }
            if stars >= 11
                return lit
        }
        return ""
    }
    ; 1 = a sign is there, 0 = nothing, 2 = hidden or clicked. A sign makes the columns uneven; the bar
    ; and the track are even from top to bottom.
    Sign(sky, n) {
        u := ch / 1080, w := 780 * u, xc := 0.16 * 780 * u + w * (StellarwaveMelody.SIGNS[1] + (n - 1) * StellarwaveMelody.SIGNS[2])
        yc := (142 + StellarwaveMelody.MID) * u, total := cols := white := px := 0, x := xc - 27 * u
        while x <= xc + 27 * u {
            sum := sq := m := 0, y := yc - 15 * u
            while y <= yc + 15 * u {
                p := sky.Px(Clamp(Round(x), 0, sky.w - 1), Round(y)), g := p >> 8 & 255
                sum += g, sq += g * g, m++, white += g > 215 && (p >> 16) > 215 && (p & 255) > 215
                y += 3 * u
            }
            px += m, total += Sqrt(Max(0, sq / m - (sum / m) ** 2)), cols++, x += 3 * u
        }
        return white > 0.2 * px ? 2 : total / cols >= 6 ? 1 : total / cols <= 4 ? 0 : 2
    }
}
