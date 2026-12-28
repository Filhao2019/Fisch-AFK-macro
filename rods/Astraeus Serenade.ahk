; Astraeus Serenade. Now and then ten stars fall on the bar. They hit it by themselves (+3% progress
; each), so there is nothing to do but to keep the bar on the fish.
; The bar is only a thin frame, yellow on the left and violet on the right, on a dark track. The script
; looks for the two ends in these colours; if they are not clear, for the long line along the top of the
; frame. The marker is dark with a light outline.
; Colours: the user's screenshot, the wiki picture. Checked against frames of public videos.
RODS["Astraeus Serenade"] := AstraeusSerenade
class AstraeusSerenade extends ReelController {
    static LOOK := {dy: 0, also: []}, top := ""  ; row of the line, once it was seen
    static Track(area, &fish, &left, &right, &arrow) {
        fish := left := right := arrow := "", w := area.w, u := ch / 1080, mid := area.h / 2, step := ch < 1000 ? 1 : 2
        x := 0, a := b := -1
        while x < w {                            ; the arrows have these colours too, but never in all rows
            p := area.Px(x, Round(mid - 8 * u))
            if a < 0 && Near(p, 0xD8C55B, 20) && this.Upright(area, x, 0xD8C55B, mid, u)
                a := x
            else if Near(p, 0x9E59FF, 20) && this.Upright(area, x, 0x9E59FF, mid, u)
                b := x
            x++
        }
        if a >= 0 && b - a > 0.12 * w
            left := a / w, right := (b + 1) / w
        else {
            span := this.top = "" ? "" : this.Line(area, this.top, w, u)
            if !span {                           ; in videos the bar stands a little lower or higher
                best := 0, y := Round(mid - 29 * u)
                while y <= mid - 9 * u {
                    n := 0, x := 0
                    while x < w
                        n += this.Bright(area, x, y, u), x += 12
                    if n > best
                        best := n, this.top := y
                    y++
                }
                span := best ? this.Line(area, this.top, w, u) : ""
            }
            if span
                left := span[1] / w, right := Min(1, (span[2] + 2) / w)
        }
        fish := this.Dark(area, mid, w, u, step)
    }
    ; The marker: dark between two light lines (0x98816E on a dark place), 4 to 6 pixels to each side.
    static Dark(area, mid, w, u, step) {
        rows := [], far := [Round(4 * u), Round(5 * u), Round(6 * u)], x := Round(0.012 * w), best := 4, sum := n := 0
        for y in [-14, -10, -5, 5, 10, 14]
            rows.Push(Round(mid + y * u))
        while x < 0.988 * w {
            hits := 0
            for y in rows {
                if (m := Lum(area.Px(x, y))) < 0x150 {
                    l := r := 0
                    for d in far
                        l := Max(l, Lum(area.Px(x - d, y))), r := Max(r, Lum(area.Px(x + d, y)))
                    hits += Min(l, r) - m > 60
                }
                if A_Index - hits > 1
                    break
            }
            if hits > best
                best := hits, sum := x, n := 1
            else if hits = best && n && x - sum / n < 6 * u
                sum += x, n++
            x += step
        }
        return n ? sum / n / w : ""
    }
    static Upright(area, x, colour, mid, u) {
        for y in [-16, -12, 0, 8, 12, 16]
            if !Near(area.Px(x, Round(mid + y * u)), colour, 20)
                return false
        return true
    }
    static Bright(area, x, y, u) => Lum(area.Px(x, y)) - Max(Lum(area.Px(x, Max(0, Round(y - 5 * u)))), Lum(area.Px(x, Round(y + 5 * u)))) > 48
    static Line(area, y, w, u) {
        On(x) => this.Bright(area, x, y, u) || this.Bright(area, x, y + 1, u)
        span := Widest(w, On, 40 * u, 10 * u)
        return span && span[2] - span[1] > 0.12 * w ? span : ""
    }
}
