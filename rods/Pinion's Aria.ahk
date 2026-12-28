; Pinion's Aria. Notes fall onto the bar every 1 to 2 s. A note caught by the bar gives progress,
; Control and a slower fish; a missed one takes them away. Seven in a row start Resonance, in
; which the fish follows the bar. The bar follows the fish, leaves it for a note as late as it
; can, and goes back when the note has landed. The first note to land always goes first.
RODS["Pinion's Aria"] := PinionsAria
class PinionsAria extends ReelController {
    ; --- Steering ---
    static SAFETY := 0.12                        ; seconds to be at a note before it lands. Higher: leaves the
                                                 ; fish earlier and misses fewer notes
    static COVER := 0.6                          ; how far from the middle of the bar a note may land, as a
                                                 ; share of half the bar. 1 = its very edge
    static AFTER := 0.0                          ; seconds to stay after a note has landed
    ; --- Notes, measured in a recording of the game: at 1920 x 1080, single ones are 34 x 60 pixels
    ; and double ones 62 x 60. Blue at the bottom, pink at the top, falling at an even speed ---
    static TOP := 0.15, BOTTOM := 0.772          ; look for them between these heights: above the bird
    static LANDS := 0.858                        ; height of the lower end of a note when it is caught
    static FALLS := 0.593                        ; first guess of the speed, screen heights per second
    ; --- Bar and marker, measured in pictures of the game ---
    static ZONE := [0.2974, 0.8222, 0.7026, 0.8852]     ; the rail, with the ends of the marker above and below it
    static EDGE := 0xB5E2FC                      ; side borders of the bar
    Stretch := true
    Smallest := 0.045, Longest := 900            ; misses and a Megalodon's rampage shrink the bar; big fish take long

    ; The bar changes its look: a gradient in which blue is always full, unlike on the pale rail; dull
    ; with two bright borders while the fish is outside; and red to pink for half a second after a
    ; missed note. That last one shows best just above and below the rail, where the bar sticks out.
    static Track(area, &fish, &left, &right, &arrow) {
        fish := this.Fish(area), left := right := arrow := ""
        w := area.w, y := area.h // 2, x := 0, from := -1, l := 0, r := -1, sides := []
        while x < w + 12 {
            p := x < w ? area.Px(x, y) : 0
            if (p & 255) > 0xF4 && (p >> 16) > 0x94 && (p >> 16) < 0xE4 && (p >> 8 & 255) > 0x98 && (p >> 8 & 255) < 0xF0 {
                if from < 0
                    from := x, side := Near(p, this.EDGE, 8)
                to := x
            } else if from >= 0 && x - to > 8 {  ; the dark sides of the marker are narrower
                if to - from > r - l
                    l := from, r := to
                if side && to - from < 9
                    sides.Push((from + to) / 2)
                from := -1
            }
            x += 2
        }
        if r - l < w * 0.08 {
            if sides.Length = 2
                l := sides[1], r := sides[2]
            else {
                above := Floor(area.h * 0.265), below := Floor(area.h * 0.824), l := 0, r := x := from := -1
                while (x += 2) < w + 16
                    if x < w && this.Bright(area.Px(x, above)) && this.Bright(area.Px(x, below)) {
                        if from < 0
                            from := x
                        to := x
                    } else if from >= 0 && x - to > 12 {
                        if to - from > r - l
                            l := from, r := to
                        from := -1
                    }
            }
        }
        if r - l >= w * 0.05 && r - l < w * 0.95
            left := l / w, right := Min(1, (r + 1) / w)
    }
    static Bright(p) => (p >> 16) > 0x98 || (p >> 8 & 255) > 0x98 || (p & 255) > 0x98
    ; The marker is taller than the bar: cyan at the top, purple at the bottom. Two of three heights
    ; have to fit, so a note in front of one end does not hide it.
    static Fish(area) {
        w := area.w, h := area.h
        for part in [0.13, 0.88] {
            x := 0, from := -1, y := Floor(h * part)
            while x < w + 2 {
                p := x < w ? area.Px(x, y) : 0
                if part < 0.5 ? this.Cyan(p) : this.Purple(p) {
                    if from < 0
                        from := x
                    to := x
                } else if from >= 0 {
                    if to - from >= w * 0.004 && to - from <= w * 0.016 {
                        m := (from + to) // 2
                        if this.Cyan(area.Px(m, Floor(h * 0.265))) || part < 0.5 && this.Purple(area.Px(m, Floor(h * 0.88)))
                            return ((from + to) / 2 + 0.5) / w
                    }
                    from := -1
                }
                x += 2
            }
        }
        return ""
    }
    static Cyan(p) => (p & 255) > 0xF0 && (p >> 16) < 0x9A && (p >> 8 & 255) > 0xD0
    static Purple(p) => (p & 255) > 0xF0 && (p >> 16) > 0xB8 && (p >> 16) < 0xDC && (p >> 8 & 255) > 0x76 && (p >> 8 & 255) < 0x9F

    ; --- Notes: x along the track; y in the picture above the bar, 0 = its top and 1 = its bottom ---
    static LAND => (this.LANDS - this.TOP) / (this.BOTTOM - this.TOP)
    notes := [], sky := "", goal := "", now := 0.0, scanned := 0.0
    landed := 0, reached := 0, caught := 0, missed := 0, flashEnd := 0.0, thin := 9.0, thick := 0.0
    Look(area, now) {
        z := PinionsAria.ZONE, found := []
        if !this.sky
            this.sky := Grab([z[1], PinionsAria.TOP, z[3], PinionsAria.BOTTOM])
        if now - this.scanned > 0.03             ; copying this area is slow: every second time is enough
            this.scanned := now, this.sky.Shot(), found := this.Find(this.sky)
        this.Follow(found, now)
        if now < this.flashEnd && (flash := this.Flash(area))
            this.caught += flash > 0, this.missed += flash < 0, this.flashEnd := 0.0
    }
    ; After a caught note the bar turns white for a moment (its green goes from about 195 to 210),
    ; after a missed one red. Returns 1, -1 or 0.
    Flash(area) {
        red := green := blue := 0
        loop 20 {
            p := area.Px(Round(Clamp(this.px + this.half * (A_Index - 10.5) / 13, 0, 0.99) * area.w), area.h // 2)
            red += (p >> 16) / 20, green += (p >> 8 & 255) / 20, blue += (p & 255) / 20
        }
        return red - blue > 30 ? -1 : green > 203 && blue > 240
    }
    static IsNote(p) => ownGame.Length ? OneOf(p, ownGame) : (p & 255) > 0xEA && (p >> 16) > 0xA4 && (p >> 16) < 0xDC && (p >> 8 & 255) > 0xB2 && (p >> 8 & 255) < 0xD6
    ; Things with the colours and the width of a note, as [middle, lower end].
    Find(area) {
        found := [], parts := [], w := area.w, h := area.h, y := 4
        while y < h {
            x := 0
            while x < w {
                if PinionsAria.IsNote(area.Px(x, y)) {
                    for g in parts               ; the thin stem can fall between two looks
                        if y - g[4] < 56 && Max(g[2], x) - Min(g[1], x) < w * 0.092 {
                            g[1] := Min(g[1], x), g[2] := Max(g[2], x), g[4] := y
                            x += 6
                            continue 2
                        }
                    parts.Push([x, x, y, y])
                }
                x += 6
            }
            y += 11
        }
        for g in parts {
            if g[2] - g[1] < w * 0.022 || g[4] - g[3] > w * 0.09
                continue
            low := g[4]
            loop 11 {                            ; its exact lower end
                x := g[1], y := g[4] + A_Index, hit := false
                while y < h && x <= g[2] && !hit
                    hit := PinionsAria.IsNote(area.Px(x, y)), x += 4
                if !hit
                    break
                low := y
            }
            if low < h - 3                       ; else it is partly out of the picture
                found.Push([(g[1] + g[2]) / 2 / w, low / h])
        }
        return found
    }
    ; Follows each note and works out when it lands. Only what comes down is a note; scenery in
    ; those colours stays where it is.
    Follow(found, now) {
        this.now := now, speed := PinionsAria.FALLS / (PinionsAria.BOTTOM - PinionsAria.TOP)
        for f in found {
            for n in this.notes
                if Abs(n.x - f[1]) < 0.04 && f[2] >= n.y - 0.03 && f[2] < n.y + 0.35 {
                    n.x := f[1], n.y := f[2], n.t := now
                    if n.falls := n.falls || n.y - n.y0 > 0.04
                        n.land := now + (PinionsAria.LAND - n.y) * (now - n.t0 + 0.25) / (n.y - n.y0 + 0.25 * speed)
                    continue 2
                }
            this.notes.Push({x: f[1], y: f[2], t: now, y0: f[2], t0: now, falls: false, land: 0, done: false})
        }
        i := this.notes.Length
        while i > 0 {                            ; the last part of the way it is out of the picture
            n := this.notes[i]
            if n.falls && now >= n.land {
                if !n.done
                    n.done := true, this.landed++, this.reached += Abs(n.x - this.px) <= this.half, this.flashEnd := now + 0.2
                if now > n.land + PinionsAria.AFTER
                    this.notes.RemoveAt(i)
            } else if now - n.t > (n.falls && n.y > 0.8 ? 2 : 0.3)
                this.notes.RemoveAt(i)
            i--
        }
    }
    SetWidth(width) {
        super.SetWidth(width), this.thin := Min(this.thin, width), this.thick := Max(this.thick, width)
    }
    ; px and pv: where the bar will be, and how fast, when a click sent now takes effect.
    Aim(fish, lo) {
        first := next := ""
        for n in this.notes
            if n.falls
                if first = "" || n.land < first.land
                    next := first, first := n
                else if next = "" || n.land < next.land
                    next := n
        if first = ""
            return fish
        ; The place nearest to the fish that still has the note in the bar. If the fish fits in
        ; too, this keeps both. If the note after it is too close behind, lean towards that one.
        spot := this.Under(first, fish, lo)
        if next != "" {
            after := this.Under(next, fish, lo)
            if this.Travel(after - spot, 0) + PinionsAria.SAFETY > next.land - first.land
                spot := this.Under(first, after, lo)
        }
        if this.goal != first && first.land - this.now - this.lag > this.Travel(spot - this.px, this.pv) + PinionsAria.SAFETY
            return fish                          ; there is still time
        this.goal := first                       ; from here on until it has landed
        return spot
    }
    Under(note, wish, lo) {
        reach := PinionsAria.COVER * this.half
        return Clamp(Clamp(wish, note.x - reach, note.x + reach), lo, 1 - lo)
    }
    ; Seconds until the note is under the bar, on the way to a place this far off, starting at speed
    ; v: full push, then braking. The edge of the bar gets there while it still brakes.
    Travel(far, v) {
        if far < 0
            far := -far, v := -v
        a := this.a, b := a * BRAKE, wait := 0, edge := (0.95 - PinionsAria.COVER) * this.half
        if v > 0 && v * v / (2 * b) > far        ; too fast to stop there: goes past it and comes back
            wait := v / b, far := v * v / (2 * b) - far, v := 0
        top := Sqrt(2 * (far + v * v / (2 * a)) * a * b / (a + b))
        return wait + (top - v) / a + Max(top - Sqrt(2 * b * edge), 0) / b
    }
    Report() => ", " this.landed " notes, caught " this.caught ", missed " this.missed ", bar under " this.reached ", bar width "
        . (this.thick ? Round(this.thin, 2) " to " Round(this.thick, 2) : "unknown")
}
