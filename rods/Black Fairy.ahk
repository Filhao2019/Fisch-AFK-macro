; Black Fairy. Every 5 to 8 seconds a knife with a green top flies over a star above the bar. The
; action key pressed while it is over the middle gives +55% progress and stuns the fish.
; The bar is a dark frame on a dark track, so the script looks for its two light ends with an even
; dark area between them. The marker is a light blade. Checked against frames of public videos.
; Place and size of the knife: FischFlow by Dimasbdev; DeepFish by Yato has the same.
RODS["Black Fairy"] := BlackFairy
class BlackFairy extends ReelController {
    static LEAD := 0.03                          ; seconds from pressing to the game reacting
    static ZONE := [0.2969, 0.8249, 0.7031, 0.8861]
    static TOP := 0.5296, HALF := 259            ; height of the knife's green top; it starts this far from the middle
    blade := "", meet := Meeting(), pressed := -9.0
    static Track(area, &fish, &left, &right, &arrow) {
        fish := left := right := arrow := "", w := area.w, u := ch / 1080, mid := area.h / 2, list := Edges(area, [-11, -7, -3, 0, 3, 7, 11], 38, 5)
        wide := barWidth != "" ? barWidth : 0.30 + CONTROL, best := 0
        for i, a in list
            for j, b in list
                if b - a > Max(best, 0.12 * w) && Abs((b - a) / w - wide) < (barWidth != "" ? 0.05 : 0.18) && this.Flat(area, a, b, mid, u)
                    best := b - a, left := a / w, right := b / w
        fish := Flash(area, [-12, -6, 0, 6, 12, 21, 25, 29, 32], 7, 30, 11)
        if fish = ""
            fish := FindMark(area, [[0xB3B4B2, 16]], [15, 18, 21], 1)     ; only its lower end is light
    }
    ; The bar is even and dark; the track has the strings and the smoke.
    static Flat(area, a, b, mid, u) {
        even := 0
        loop 16 {
            x := Round(a + (b - a) * (A_Index - 0.5) / 16), lo := 999, hi := 0
            for y in [-8, -4, 0, 4, 8, 12]
                p := Lum(area.Px(x, Round(mid + y * u))), lo := Min(lo, p), hi := Max(hi, p)
            even += hi - lo <= 40 && hi < 190
        }
        return even >= 11
    }
    Look(area, now) {
        if !this.blade
            this.blade := Grab([0.5 - BlackFairy.HALF / 1920, BlackFairy.TOP - 5 / 1080, 0.5 + BlackFairy.HALF / 1920, BlackFairy.TOP + 48 / 1080])
        if now - this.pressed < 2
            return
        this.blade.Shot()
        if (at := this.Knife(this.blade)) = ""
            return
        this.meet.Add(this.blade.t, at), wait := this.meet.In(0.5, this.blade.t)
        if wait != "" && wait > -0.05 && wait - BlackFairy.LEAD < 0.012
            this.pressed := now, this.meet := Meeting(), Tap(ACTION_KEY)
    }
    ; The green top with the dark blade below it, as a share of the way, or "".
    Knife(area) {
        u := ch / 1080, x := 0, from := -1, to := -1
        while x < area.w + 6 {
            hits := 0
            if x < area.w
                for y in [2, 5, 8] {
                    p := area.Px(x, Round(y * u)), g := p >> 8 & 255
                    hits += ownGame.Length ? OneOf(p, ownGame) : g - (p & 255) >= 28 && g - (p >> 16) >= 8
                }
            if hits >= 2
                from := from < 0 ? x : from, to := x
            else if from >= 0 && x - to > 3 {
                m := (from + to) // 2, dark := 0
                for y in [30, 37, 45] {
                    p := area.Px(m, Min(area.h - 1, Round(y * u)))
                    dark += Max(p >> 16, p >> 8 & 255, p & 255) < 75
                }
                if to - from >= 2 && to - from <= 17 * u && dark >= 2
                    return m / area.w
                from := -1
            }
            x++
        }
        return ""
    }
}
