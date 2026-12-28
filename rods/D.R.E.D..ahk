; D.R.E.D. Two fish at once: a blue one and a white one. With both on the bar the progress is twice as
; fast as with one, so the bar covers both when they fit. If they do not, it keeps to the nearer one.
; The bar is dark grey on a light, scratched metal track.
; Colours: the user's screenshot, samples in FischMacro by NoOnesZ (MIT licence). Checked against frames of public videos.
RODS["D.R.E.D."] := Dred
class Dred extends ReelController {
    static LOOK := {dy: 0}, both := ["", ""]
    static Track(area, &fish, &left, &right, &arrow) {
        fish := left := right := arrow := "", w := area.w, u := ch / 1080, mid := area.h / 2, rows := []
        for y in [-20, 6, 10, 14]
            rows.Push(Clamp(Round(mid + y * u), 0, area.h - 1))
        On(x) {
            hits := 0
            for y in rows
                hits += Grey(area.Px(x, y), 0, 0x66)
            return hits >= 3
        }
        if (span := Widest(w, On, 50 * u, 10 * u)) && span[2] - span[1] > 0.12 * w
            left := span[1] / w, right := Min(1, (span[2] + 2) / w)
        blue := FindMark(area, p => (b := p & 255) >= 0x84 && b - (p >> 16) >= 0x18 && b - (p >> 8 & 255) >= 6 && (p >> 8 & 255) >= 0x5A, [-15, -5, 0, 5, 15], 1)
        white := this.White(area, mid, u), this.both := [blue, white], fish := blue != "" ? blue : white
    }
    ; A thin white line with the dark body of the fish to its right.
    static White(area, mid, u) {
        x := Round(5 * u), best := 5, sum := n := 0, d := Max(2, Round(4 * u)), ys := []
        for y in [-20, -15, -10, -5, 0, 5, 10, 15, 20]
            ys.Push(Clamp(Round(mid + y * u), 0, area.h - 1))
        while x < area.w - 8 * u {
            hits := 0
            for y in ys {
                hits += Grey(area.Px(x, y), 0x90, 255) && Lum(area.Px(x + d, y)) < 190 && Lum(area.Px(x + Round(6 * u), y)) < 190 && Lum(area.Px(x - d, y)) < 330
                if A_Index - hits > 3
                    break
            }
            if hits > best
                best := hits, sum := x, n := 1
            else if hits = best && n && x - sum / n < 6 * u
                sum += x, n++
            x += 1
        }
        return n ? (sum / n + 3 * u) / area.w : ""
    }
    Aim(fish, lo) {
        a := Dred.both[1], b := Dred.both[2]
        if a = "" || b = ""
            return fish
        if Abs(a - b) < 1.75 * this.half         ; both fit
            return (a + b) / 2
        return this.x != "" && Abs(b - this.x) < Abs(a - this.x) - 0.05 ? b : a
    }
}
