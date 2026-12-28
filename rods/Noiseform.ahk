; Noiseform. Now and then three zones come up on the track: a square, a circle and a triangle. A big
; sign flashes three times in the middle of the screen and tells which one is right: a white square, a
; green circle or a dark triangle. Then a beam strikes: +20% progress in the right zone; a wrong one makes
; the bar narrower, and four wrong ones end the fight. The bar goes to the right zone and takes the fish
; along if both fit. Without a clear sign it stays with the fish.
; What each sign looks like and means: DeepFish by Yato. The zones were checked in a video frame, the big
; sign only in drawn pictures. In videos the bar stands at two heights; both are tried.
; Colours: the user's screenshot, samples in FischMacro by NoOnesZ (MIT licence). Checked against frames of public videos.
RODS["Noiseform"] := Noiseform
class Noiseform extends ReelController {
    static LOOK := {dy: -29, rows: [-15, -13, 13, 15], gap: 22, marks: [-14, -6, 0, 6, 14], side: 9
        , bar: p => (g := p >> 8 & 255) >= 0xAC && g - (p >> 16) >= 0x20 && g - (p & 255) >= 0x14 || OneOf(p, [[0x33A95F, 9], [0x2C894D, 6], [0x93AD9F, 14], [0xB0DFC8, 22], [0x8ADBB1, 18]])
        , fish: p => (g := p >> 8 & 255) <= 0x5C && (p >> 16) <= 0x12 && (p & 255) <= 0x2A && g >= (p >> 16)}
    Stretch := true
    static SIZE := 150                           ; half the height of the big sign, in pixels at 1080; its middle is at 0.5, 0.52
    middle := "", old := [], kind := "", votes := 0, said := -9.0, zones := Map(), seen := -9.0, went := 0, last := ""
    Look(area, now) {
        if !this.middle {
            r := 1.3 * Noiseform.SIZE
            this.middle := Grab([0.5 - r / 1080 * ch / cw, 0.52 - r / 1080, 0.5 + r / 1080 * ch / cw, 0.52 + r / 1080])
        }
        found := this.Zones3(area)
        if found.Count >= 2 {
            for name, x in found
                this.zones[name] := x
            this.seen := now
        } else if now - this.seen > 0.6 && this.zones.Count
            this.zones := Map(), this.kind := "", this.votes := 0
        this.Stretch := !this.zones.Count, Noiseform.LOOK.gap := this.zones.Count ? 110 : 22     ; a zone hides a part of the bar
        this.middle.Shot(), sign := this.Sign(this.middle, now)
        if sign != "" {
            this.votes := sign = this.last ? this.votes + 1 : 1, this.last := sign
            if this.votes >= 2                   ; twice the same: not a passing effect
                this.went += this.kind = "" && this.zones.Has(sign), this.kind := sign, this.said := now
        }
        if this.kind != "" && now - this.said > 4
            this.kind := ""
    }
    ; White signs on the track, as Map("SQ" or "CIR" or "TRI", place). Told apart by how wide they are in
    ; their upper, middle and lower third.
    Zones3(area) {
        u := ch / 1080, w := area.w, mid := area.h / 2, y1 := Round(mid - 15 * u), y2 := Round(mid + 15 * u), x := 0, from := -1, found := Map()
        while x <= w {
            n := 0
            if x < w {
                y := y1
                while y <= y2
                    p := area.Px(x, y), n += Min(p >> 16, p >> 8 & 255, p & 255) >= 0xB4, y += 1
            }
            if n >= 2
                from := from < 0 ? x : from
            else if from >= 0 {
                wide := x - from
                if wide >= 10 * u && wide <= 32 * u && (name := this.Shape(area, from, x - 1, y1, y2)) != ""
                    found[name] := (from + x) / 2 / w
                from := -1
            }
            x++
        }
        return found
    }
    Shape(area, x1, x2, y1, y2) {
        rows := [], y := y1
        while y <= y2 {
            x := x1, first := -1, last := -1
            while x <= x2
                p := area.Px(x, y), (Min(p >> 16, p >> 8 & 255, p & 255) >= 0xB4 ? (first := first < 0 ? x : first, last := x) : 0), x++
            if first >= 0
                rows.Push(last - first + 1)
            else if rows.Length > 3
                break
            else
                rows := []
            y++
        }
        n := rows.Length, wide := x2 - x1 + 1
        if n < 0.6 * wide || n > 1.5 * wide
            return ""
        third := Max(1, n // 3), a := b := c := 0
        loop third
            a += rows[A_Index] / third, b += rows[(n - third) // 2 + A_Index] / third, c += rows[n - third + A_Index] / third
        if a < 0.62 * c && b < c
            return "TRI"
        if Min(a, b, c) > 0.8 * wide
            return "SQ"
        return b >= a && b >= c && a > 0.45 * b ? "CIR" : ""
    }
    ; Which sign came up in the middle of the screen since a moment ago, or "". It compares 15 x 15 places
    ; with a picture from 0.12 to 0.5 s earlier.
    Sign(pic, now) {
        new := [], loopY := -1.25
        while loopY < 1.26 {
            loopX := -1.25
            while loopX < 1.26 {
                new.Push(pic.Px(Clamp(Round(pic.w / 2 + loopX * Noiseform.SIZE * ch / 1080), 0, pic.w - 1), Clamp(Round(pic.h / 2 + loopY * Noiseform.SIZE * ch / 1080), 0, pic.h - 1)))
                loopX += 0.179
            }
            loopY += 0.179
        }
        while this.old.Length && now - this.old[1][1] > 0.5
            this.old.RemoveAt(1)
        got := ""
        for o in this.old
            if now - o[1] >= 0.12 {
                got := this.Compare(o[2], new)
                break
            }
        if !this.old.Length || now - this.old[this.old.Length][1] >= 0.03
            this.old.Push([now, new])
        return got
    }
    Compare(old, new) {
        inside := Map("SQ", 0, "CIR", 0, "TRI", 0), size := Map("SQ", 0, "CIR", 0, "TRI", 0), all := light := green := 0, side := Round(Sqrt(new.Length))
        for i, p in new {
            x := -1.25 + Mod(i - 1, side) * 0.179, y := -1.25 + (i - 1) // side * 0.179, q := old[i]
            d := Lum(p) - Lum(q), tint := (p >> 8 & 255) - ((p >> 16) + (p & 255)) / 2 - ((q >> 8 & 255) - ((q >> 16) + (q & 255)) / 2)
            on := Abs(d) > 40 || tint > 25
            if on
                all++, light += d, green += tint
            for name, fits in Map("SQ", Max(Abs(x), Abs(y)) <= 1, "CIR", x * x + y * y <= 1, "TRI", y >= -0.95 && y <= 0.95 && Abs(x) <= 0.55 + 0.5 * y)
                size[name] += fits, inside[name] += fits && on
        }
        if all < 40
            return ""
        light /= all, green /= all, name := green > 25 ? "CIR" : light > 40 ? "SQ" : light < -40 ? "TRI" : ""
        if name = ""
            return ""
        both := inside[name]                     ; the changed places must have the form of this sign, not of another one
        fit := both / (size[name] + all - both)
        for other in ["SQ", "CIR", "TRI"]
            if other != name && inside[other] / (size[other] + all - inside[other]) > fit
                return ""
        return fit > 0.72 ? name : ""
    }
    Aim(fish, lo) => this.kind = "" || !this.zones.Has(this.kind) ? fish : this.Best(fish, lo, [[this.zones[this.kind], 3]], [])
    Report() => this.went ? ", went to " this.went " zones" : ""
}
