; Oppressor. A ball falls on a place that is marked by white corners and a "!". The corners close in, and
; when the place lights up, the action key hits the ball back if the bar is there. That gives +25%
; progress; a miss costs Control and progress. The bar covers the fish and that place if both fit; for
; the last moment the place goes first.
; The corners were measured in video frames. When exactly the game counts the key is not known: PRESS
; says how narrow the corners must be.
; Colours: samples in FischMacro by NoOnesZ (MIT licence). Checked against frames of public videos.
RODS["Oppressor"] := Oppressor
class Oppressor extends ReelController {
    static PRESS := 62                           ; width between the corners in pixels at 1080 (145 at first, 54 at the end)
    static LOOK := {dy: 0, rows: [-10, -6, -3], marks: [-28, -25, -21]
        , bar: p => Grey(p, 0x10, 0x32) || OneOf(p, [[0x6D808C, 20], [0x2A5A84, 18], [0x38638A, 16], [0xAEC4D2, 24]])     ; dark: the fish is outside
        , fish: [[0xA4B9CD, 22], [0xB04559, 24]]}
    Stretch := true
    place := "", wide := 0, seen := -9.0, pressed := -9.0, hits := 0
    Look(area, now) {
        if got := this.Corners(area)
            this.place := got[1], this.wide := got[2], this.seen := now
        else if now - this.seen > 0.25
            this.place := ""
        if this.place != "" && this.seen = now && now - this.pressed > 0.6 && (this.wide <= Oppressor.PRESS || got[3]) && this.x != "" && Abs(this.place - this.x) < this.half
            this.pressed := now, this.hits++, Tap(ACTION_KEY)
    }
    ; The four white corners as [middle, width in pixels at 1080, is it lit], or "".
    Corners(area) {
        u := ch / 1080, mid := area.h / 2, best := "", need := 7 * u, runs := [[], []]
        for i, sides in [[-26, -25, -24], [24, 25, 26]] {
            x := 0, from := -1
            while x <= area.w {
                on := false
                if x < area.w
                    for y in sides
                        on := on || Min((p := area.Px(x, Round(mid + y * u))) >> 16, p >> 8 & 255, p & 255) >= 196
                if on
                    from := from < 0 ? x : from
                else if from >= 0 {
                    if x - from >= need && x - from <= 30 * u
                        runs[i].Push([from, x - 1])
                    from := -1
                }
                x++
            }
        }
        for a in runs[1]
            for b in runs[1] {
                size := (b[2] - a[1]) / u
                if b[1] <= a[2] || size < 40 || size > 190 || Abs((a[2] - a[1]) - (b[2] - b[1])) > 4 * u
                    continue
                same := 0
                for c in runs[2]
                    same += Abs(c[1] - a[1]) <= 4 * u || Abs(c[2] - b[2]) <= 4 * u
                if same >= 2 && (best = "" || size < best[2])
                    best := [(a[1] + b[2]) / 2 / area.w, size, 0]
            }
        if best {                                ; lit: a light grey-blue beside the black "!" field
            x := best[1] * area.w, lit := 0
            for dx in [-20, 20]
                for y in [-14, 14]
                    p := area.Px(Clamp(Round(x + dx * u), 0, area.w - 1), Round(mid + y * u)), lit += Min(p >> 16, p >> 8 & 255, p & 255) >= 0x78
            best[3] := lit >= 3
        }
        return best
    }
    Aim(fish, lo) => this.place = "" ? fish : this.Best(fish, lo, [[this.place, this.wide < 100 ? 2.5 : 0.9]], [])
    Report() => this.hits ? ", ball hit back " this.hits " times" : ""
}
