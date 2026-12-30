; Pinion's Aria. Notes fall onto the bar. A note caught by the bar gives progress, Control and a slower
; fish; a missed one takes them away. A fish landed without a missed note is a perfect catch, also
; if it left the bar on the way. So notes go first: the bar stays with the fish and leaves it as late
; as it safely can. Seven notes in a row start Resonance: the bar shrinks to a tenth of the track and
; the fish follows it, so from then on the bar only goes from note to note.
RODS["Pinion's Aria"] := PinionsAria
class PinionsAria extends ReelController {
    ; --- Steering ---
    static SAFETY := 0.12                        ; seconds to be at a note before it lands. Higher: leaves the
                                                 ; fish earlier and misses fewer notes
    static MARGIN := 0.3                         ; a note must be this share of half the bar inside its end, from 0.02
                                                 ; to 0.045 of the track. The game even counts some just outside
    static TRUST := 0.4, TRUST_V := 0.12         ; how much one look at the bar counts for its place and for its speed
    static AFTER := 0.01                         ; seconds to stay after a note has landed
    static LEAN := 1.2                           ; how fast the bar should be at a landing: this times its way to the middle
    static LONG := 8                             ; after this many notes they matter more than the fish
    static QUICK := 1.85                         ; speed-up of this bar, measured in the game. Others: about 1
    static ROW := 7                              ; notes in a row that start Resonance
    ; --- Notes, measured in recordings of eight fights: at 1920 x 1080, single ones are 34 x 60 pixels and
    ; double ones 62 x 60. Blue at the bottom, pink at the top. They get faster on the way down, and every
    ; note falls a bit faster than the one before: the root of the way fallen grows evenly ---
    static TOP := 0.02, BOTTOM := 0.772          ; look for them between these heights: above the bird
    static START := -0.0556                      ; heights of the lower end of a note: where its fall begins
    static LANDS := 0.905                        ; and where it counts as caught or missed
    static FIRST := 0.4, FASTER := 1.025         ; speed of the first note (root of screen heights per second), and
                                                 ; how much faster each one is
    ; --- Bar and marker, measured in pictures of the game ---
    static ZONE := [0.2974, 0.8222, 0.7026, 0.8852]     ; the rail, with the ends of the marker above and below it
    static EDGE := 0xB5E2FC                      ; side borders of the bar
    Stretch := true
    Blind := 0.3                                 ; a note or an effect can hide the marker for a moment
    Smallest := 0.045, Longest := 900            ; misses and a Megalodon's rampage shrink the bar; big fish take long

    ; The bar sticks out above and below the rail, with bright borders there in every look it has. The
    ; marker can cut it in two for the eye, so the parts beside it are joined. Its inside changes: a
    ; gradient in which blue is always full, unlike on the pale rail; dull with two bright borders while
    ; the fish is outside; and red to pink for half a second after a missed note.
    static Track(area, &fish, &left, &right, &arrow) {
        fish := this.Fish(area), left := right := arrow := ""
        w := area.w, gap := w * 0.036
        up := Round(area.h * 0.207), down := Round(area.h * 0.838)      ; its borders, two pixels high
        for blue in [0xD2, 0x82] {               ; the glow after a caught note is less blue; so are the borders in a dim picture
            l := r := x := 0, from := -1
            while x < w + gap {
                if x < w && (this.Border(area.Px(x, up), blue) || this.Border(area.Px(x, up + 1), blue))
                    && (this.Border(area.Px(x, down), blue) || this.Border(area.Px(x, down + 1), blue)) {
                    if from < 0
                        from := x
                    to := x
                } else if from >= 0 && x - to > gap {        ; the marker and its shadow are narrower
                    if to - from > r - l
                        l := from, r := to
                    from := -1
                }
                x += 2
            }
            if r - l >= w * 0.05 && r - l <= w * 0.95
                break
        }
        if r - l < w * 0.05 || r - l > w * 0.95
            this.Inside(area, &l, &r)
        if r - l >= w * 0.05 && r - l < w * 0.95
            left := l / w, right := Min(1, (r + 1) / w)
    }
    static Border(p, blue) => (p & 255) > blue && (p >> 8 & 255) > 0x82 && (p >> 16) > 0x82
    ; If the borders do not show: by the inside of the bar, on the rail.
    static Inside(area, &l, &r) {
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
    ; What counts is which channel leads: effects and a dim screen change how bright they are.
    static Cyan(p) => (b := p & 255) > 0xD8 && (r := p >> 16) < 0xA0 && (g := p >> 8 & 255) > 0xC0 && g - r > 0x40
    static Purple(p) => (b := p & 255) > 0xD0 && (r := p >> 16) > 0xA4 && r < 0xDC && (g := p >> 8 & 255) > 0x70 && g < 0xA8 && b - g > 0x46 && r - g > 0x16

    ; --- Notes: x along the track; y in the picture above the bar, 0 = its top and 1 = its bottom ---
    notes := [], sky := "", goal := "", now := 0.0, latest := "", scans := 0, plan := ""
    landed := 0, reached := 0, caught := 0, missed := 0, row := 0, most := 0, open := "", thin := 9.0, thick := 0.0
    __New(width) {
        super.__New(width), this.a := BAR_ACCEL * PinionsAria.QUICK
    }
    ; The game shows a new picture of the bar only 60 times a second, so one look can be off by several pixels.
    ; Its place and speed come from all looks and from the clicks that were sent; a single look counts little.
    odd := 0, tick := 0.02
    Step(fish, bar, dt) {
        this.t += dt, dt := Clamp(dt, 0.008, 0.1), lo := Min(this.half, 0.5), shown := this.t - this.lag
        if this.x = ""
            this.x := bar = "" ? 0.5 : bar, this.pf := fish
        else {
            x := this.x, v := this.v, push := this.Move(&x, &v, shown - dt, shown, lo)
            if bar != ""                         ; its middle: from both ends, or from the one that fits better
                for one in [bar - this.wide + this.half, bar + this.wide - this.half]
                    if Abs(one - x) < Abs(bar - x)
                        bar := one
            this.Learn(bar, dt), off := bar = "" ? 0 : bar - x
            this.odd := Abs(off) > 0.05 ? this.odd + 1 : 0
            if this.odd > 2                      ; really somewhere else
                x := bar, v := 0.0, this.odd := 0
            else if !this.odd {                  ; else something lies over one end of it
                x += PinionsAria.TRUST * off, v += PinionsAria.TRUST_V * off / dt
                if bar != "" && Abs(push) > 0.5 && bar > lo + 0.02 && bar < 0.98 - lo
                    this.a := Clamp(this.a + 0.0006 * off * push / dt / dt, 1.2, 3)
            }
            this.x := Clamp(x, lo, 1 - lo), this.v := v, this.tick += 0.05 * (dt - this.tick)
            this.vf += 0.5 * ((fish - this.pf) / dt - this.vf), this.pf := fish
        }
        x := this.x, v := this.v, this.Move(&x, &v, shown, this.t, lo), this.px := x, this.pv := v
        this.fish := Clamp(fish + this.vf * this.lag, 0, 1), target := Clamp(this.Aim(this.fish, lo), lo, 1 - lo)
        if this.guard && (safe := this.guard.Steer(this, target, lo)) != target
            target := safe, this.plan := ""      ; something is about to hit the bar: that goes before the notes
        right := this.Push(target, x, v), this.sent.Push([this.t, right ? 1 : -1])
        while this.sent.Length > 2 && this.sent[2][1] < this.t - 0.3
            this.sent.RemoveAt(1)
        return right
    }
    ; Moves x and v on through what was sent between these two times. Returns the mean push, -1 to 1.
    Move(&x, &v, from, to, lo) {
        i := this.sent.Length, sum := 0.0, t := from
        while i > 1 && this.sent[i][1] > from
            i--
        while t < to && i <= this.sent.Length {
            d := (i < this.sent.Length ? Min(this.sent[i + 1][1], to) : to) - t, u := this.sent[i++][2]
            if d <= 0
                continue
            x += v * d + 0.5 * u * this.a * d * d, v += u * this.a * d, sum += u * d, t += d
            if x < lo && v < 0 || x > 1 - lo && v > 0        ; the wall
                x := Clamp(x, lo, 1 - lo), v *= -0.4
        }
        return sum / Max(to - from, 0.001)
    }
    ; How long a click takes until the bar shows it depends on the computer. Several delays are tried on the
    ; clicks that were sent. The better one foretells the bar, the closer it is, and the lowest point of the curve
    ; through their errors is the true delay. The speed-up of the bar is only learned right if this one is.
    tries := [], looks := 0, steady := 0
    Learn(bar, dt) {
        if !this.tries.Length
            loop 9
                this.tries.Push({lag: 0.0125 * A_Index - 0.0025, x: "", v: 0.0, off: 0.0})
        t := this.t, best := 1
        if bar = "" || dt >= 0.1 || bar < this.half + 0.03 || bar > 0.97 - this.half {     ; hidden, the computer hung, or at a wall
            for one in this.tries
                one.x := ""
            this.steady := 0
            return
        }
        count := ++this.steady > 12              ; they have settled
        this.looks += count
        for i, one in this.tries {
            if one.x = ""
                one.x := bar, one.v := this.v
            else {
                x := one.x, v := one.v, this.Move(&x, &v, t - one.lag - dt, t - one.lag, 0)
                miss := bar - x, one.x := x + 0.4 * miss, one.v := v + 0.15 * miss / dt
                if count
                    one.off += Max(0.004, 1 / this.looks) * (miss * miss - one.off)
            }
            if one.off < this.tries[best].off
                best := i
        }
        if count && this.looks > 90 {
            lag := this.tries[best].lag
            if best > 1 && best < 9 {
                l := this.tries[best - 1].off, r := this.tries[best + 1].off
                lag += 0.00625 * (l - r) / Max(l + r - 2 * this.tries[best].off, 1e-12)
            }
            this.lag += 0.03 * (lag - this.lag)
        }
    }
    Look(area, now) {
        this.now := now, this.Follow([], now)
        if this.open
            if flash := this.Flash(area)
                this.Judge(flash)
            else if now > this.open.land + 0.3  ; not seen: go by where the bar was
                this.Judge(0)
    }
    ; Copying and searching the area above the bar takes longer than everything else, so it comes after the click.
    Rest(now) {
        z := PinionsAria.ZONE
        if !this.sky
            this.sky := Grab([z[1], PinionsAria.TOP, z[3], PinionsAria.BOTTOM])
        this.sky.Shot(), this.Follow(this.Find(this.sky), this.sky.t)
    }
    ; Counts a note that has landed. flash: 1 caught, -1 missed, 0 unknown.
    Judge(flash) {
        this.caught += flash > 0, this.missed += flash < 0
        this.row := flash > 0 || !flash && this.open.under ? this.row + 1 : 0
        this.most := Max(this.most, this.row), this.open := ""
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
    ; Lilac to light blue. Blue is 236 to 255 in good light, less with effects or a dim screen, so what counts
    ; is that it leads the other two. White and grey things (texts) do not have that.
    static IsNote(p) => ownGame.Length ? OneOf(p, ownGame) : (b := p & 255) > 0xC8 && (r := p >> 16) > 0x8E && r < 0xDE && (g := p >> 8 & 255) > 0x9A && g < 0xDA && b - Min(r, g) > 21 && b > r && b > g
    Expects(y) {
        for n in this.notes
            if y > n.y - 0.1 && y < n.y + 0.16
                return true
        return false
    }
    ; Things with the colours and the width of a note, as [middle, lower end].
    Find(area) {
        found := [], parts := [], w := area.w, h := area.h, y := 4, floor := ownGame.Length ? -1 : 0xC8
        all := Mod(this.scans++, 5) = 0          ; new notes come in at the top, the others are followed
        upTo := h * 0.35
        while y < h {
            x := all || y < upTo || this.Expects(y / h) ? 0 : w
            while x < w {
                if ((p := area.Px(x, y)) & 255) > floor && PinionsAria.IsNote(p) {
                    upTo := Max(upTo, Min(y + 56, h * 0.44))     ; one that crosses this line is read to its end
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
            if g[2] - g[1] < w * 0.022 || g[4] - g[3] > w * 0.09 || g[4] - g[3] < w * 0.02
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
        top := PinionsAria.TOP, high := PinionsAria.BOTTOM - top, end := Sqrt(PinionsAria.LANDS - PinionsAria.START)
        for f in found {
            root := Sqrt(top + f[2] * high - PinionsAria.START)
            for n in this.notes
                if Abs(n.x - f[1]) < 0.04 && f[2] >= n.y - 0.03 && f[2] < n.y + 0.35 {
                    if n.t = now                 ; two finds for one note
                        continue 2
                    n.Add(now, f[1], f[2], root)
                    if n.moved := n.moved || n.Falling(f[2], high)
                        n.falls := true, this.latest := n
                    else if n.seen > 4           ; it was only assumed, and does not come down
                        n.falls := false
                    if n.falls
                        n.land := n.When(end)
                    continue 2
                }
            ; Its speed is known roughly from the note before; the first one may have any speed, because
            ; the macro can be started in the middle of a fight.
            old := this.latest && this.latest.seen > 5 ? this.latest : ""
            n := FallingNote(now, f[1], f[2], root, old ? old.speed * PinionsAria.FASTER : PinionsAria.FIRST, old ? 0.09 : 0.0005), this.notes.Push(n)
            ; At the top and in time for the rhythm: most likely the next note, so it counts before it has moved.
            if old && f[2] < 0.12 && (n.land := n.When(end)) > old.land + 0.6 && n.land < old.land + 2.2
                n.falls := true
        }
        i := this.notes.Length
        while i > 0 {                            ; the last part of the way it is out of the picture
            n := this.notes[i]
            if n.falls && now >= n.land {
                if !n.done
                    n.done := true, this.landed++, n.under := Abs(n.x - this.px) <= this.half, this.reached += n.under, this.open := n
                if now > n.land + 0.05
                    this.notes.RemoveAt(i)
            } else if now - n.t > (n.falls && (n.seen > 7 || n.y > 0.7) ? 2 : 0.3)
                this.notes.RemoveAt(i)
            i--
        }
    }
    ; A note that lands, or an effect, makes the bar look longer for up to 0.3 s. So a longer bar only counts when
    ; it stays that long, a shorter one soon.
    wide := 0.0, half := 0.0, stays := 0
    SetWidth(width) {
        old := this.wide, this.wide := Max(width / 2, 0.03), this.stays := Abs(this.wide - old) < 0.003 ? this.stays + 1 : 0
        if !old || this.stays * this.tick > (this.wide > this.half ? 0.35 : 0.1)
            this.half := this.wide
        else
            this.half += Clamp(this.wide - this.half, -0.001, 0.0003)
        this.thin := Min(this.thin, 2 * this.half), this.thick := Max(this.thick, 2 * this.half)
    }
    ; px and pv: where the bar will be, and how fast, when a click sent now takes effect.
    Aim(fish, lo) {
        first := next := "", time := this.now + this.lag - PinionsAria.AFTER, this.plan := ""
        for n in this.notes
            if n.falls && n.land > time          ; else no click can change anything for this one
                if first = "" || n.land < first.land
                    next := first, first := n
                else if next = "" || n.land < next.land
                    next := n
        ; Resonance, a bar too narrow for both, or a fish so slow to land that the notes decide the fight.
        if this.row >= PinionsAria.ROW || this.half < 0.075 || this.landed >= PinionsAria.LONG {
            if first = "" {                      ; the next one will show in a moment: be on the safest way until then
                this.plan := Clamp(6 * (PinionsAria.LEAN * (0.5 - this.px) - this.pv), -1, 1)
                return fish
            }
            this.goal := first, this.plan := this.Path(first, next, first.land - time, lo)
            return first.x
        }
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
        if this.goal != first && first.land - time > this.Travel(spot - this.px, this.pv) + PinionsAria.SAFETY
            return fish                          ; there is still time
        this.goal := first                       ; from here on until it has landed
        return spot
    }
    ; From note to note. The bar has to be under the first one when that lands, t seconds from now. Its place
    ; and speed at that moment decide if the notes after it can be reached. So this compares the places and
    ; speeds it can still have then, and takes the ones with the least risk. Returns the push that leads there:
    ; 1 = all to the right, -1 = all to the left.
    Path(first, next, t, lo) {
        v := this.pv, t := Max(t, 0.01), a := this.a, reach := this.ReachOf(), least := 1e9, plan := 0
        far := this.px + v * t, all := a * t * t / 2, gap := next = "" ? 0 : Max(next.land - first.land, 0.3)        ; far: where it gets without a push
        low := Max(first.x - reach, lo), high := Min(first.x + reach, 1 - lo), from := Clamp(far - all, low, high), to := Clamp(far + all, low, high)
        loop 6 {
            p := from + (to - from) * (A_Index - 1) / 5
            if !this.Speeds(p - far, v, t, a, &slow, &fast)
                slow := fast := v + 2 * (p - far) / t
            loop 8 {
                e := A_Index = 8 ? Clamp(PinionsAria.LEAN * (0.5 - p), slow, fast) : slow + (fast - slow) * (A_Index - 1) / 6
                ; Pushing first one way and then the other, equally hard: how hard, and for how long the first way?
                turn := e - v, d := p - far - turn * t / 2, hard := Max(2 * (Abs(d) + Sqrt(d * d + turn * turn * t * t / 4)) / t / t / a, 0.001)
                cost := 0.015 * hard * hard + 0.003 * Abs(p - first.x) / reach
                if cost < least && (cost += this.Risk(p, e, next, gap, reach, lo)) < least {
                    way := d < 0 ? -1 : 1, one := (t + way * turn / hard / a) / 2          ; seconds
                    least := cost, plan := way * hard * Clamp(2 * one / this.tick - 1, -1, 1)      ; what the next moment gets of both
                }
            }
        }
        return Clamp(plan, -1, 1)
    }
    ; The risk to miss a later note after being at place p with speed e at a landing. The best possible steering,
    ; worked out with the notes and the push of the game, reaches any next note as long as the bar then moves
    ; towards the middle, faster the farther out it is. If the next note is known, what counts is the landing of
    ; that one: with either end of the bar under it.
    Risk(p, e, next, gap, reach, lo) {
        if next = ""
            return 0.8 * (e - PinionsAria.LEAN * (0.5 - p)) ** 2
        a := 0.9 * this.a, least := 9
        for side in [-reach, reach] {
            q := Clamp(next.x + side, lo, 1 - lo), d := q - p - e * gap, best := PinionsAria.LEAN * (0.5 - q)
            least := Min(least, this.Speeds(d, e, gap, a, &slow, &fast) ? 0.8 * (Clamp(best, slow, fast) - best) ** 2 : 0.6 + 4 * (Abs(d) - a * gap * gap / 2))
        }
        return least
    }
    ; The slowest and fastest speed the bar can have when it gets this far off its free way in t seconds.
    Speeds(off, v, t, a, &slow, &fast) {
        if Abs(off) >= a * t * t / 2
            return false
        slow := v + a * t - Sqrt(2 * a * (a * t * t - 2 * off)), fast := v - a * t + Sqrt(2 * a * (a * t * t + 2 * off))
        return true
    }
    ReachOf() => Max(this.half - Clamp(PinionsAria.MARGIN * this.half, 0.02, 0.045), 0.5 * this.half)
    Under(note, wish, lo) {
        reach := this.ReachOf()
        return Clamp(Clamp(wish, note.x - reach, note.x + reach), lo, 1 - lo)
    }
    ; Seconds until the note is under the bar, on the way to a place this far off, starting at speed
    ; v: full push, then braking. The edge of the bar gets there while it still brakes.
    Travel(far, v) {
        if far < 0
            far := -far, v := -v
        a := this.a, b := a * BRAKE, wait := 0, edge := 0.02
        if v > 0 && v * v / (2 * b) > far        ; too fast to stop there: goes past it and comes back
            wait := v / b, far := v * v / (2 * b) - far, v := 0
        top := Sqrt(2 * (far + v * v / (2 * a)) * a * b / (a + b))
        return wait + (top - v) / a + Max(top - Sqrt(2 * b * edge), 0) / b
    }
    Push(target, x, v) {
        if this.plan != "" {
            this.duty += (this.plan + 1) / 2
            if this.duty < 1
                return false
            this.duty -= 1
            return true
        }
        ; If there is no time left to brake, the bar may still be moving when it takes the note: full push, as
        ; long as that does not carry it past the note before it lands.
        if (n := this.goal) && !n.done {
            left := n.land - this.now - this.lag, way := target > x ? 1 : -1
            if left > 0 && left < this.Travel(target - x, v) + 0.03
                if way * (x + v * left + way * this.a * left * left / 2 - n.x) < this.ReachOf()
                    return way > 0
        }
        return super.Push(target, x, v)
    }
    Report() => ", " this.landed " notes, caught " this.caught ", missed " this.missed ", bar under " this.reached ", in a row " this.most ", delay " Round(1000 * this.lag) " ms, bar width "
        . (this.thick ? Round(this.thin, 2) " to " Round(this.thick, 2) : "unknown")
}

; One note on its way down. speed: how fast the root of the way it has fallen grows; the straight line
; through all looks at it, pulled towards the speed that is expected (more so if sure is large).
class FallingNote {
    falls := false, moved := false, land := 0, done := false, under := false, seen := 0, st := 0.0, sr := 0.0, stt := 0.0, str := 0.0, sx := 0.0
    __New(now, x, y, root, speed, sure) {
        this.t0 := now, this.y0 := y, this.speed := this.guess := speed, this.sure := sure, this.st0 := root
        this.Add(now, x, y, root)
    }
    Add(now, x, y, root) {
        t := now - this.t0, this.t := now, this.y := y, k := ++this.seen
        this.sx += x, this.x := this.sx / k      ; it falls straight down
        this.st += t, this.sr += root, this.stt += t * t, this.str += t * root
        spread := this.stt - this.st * this.st / k
        this.speed := (this.str - this.st * this.sr / k + this.sure * this.guess) / (spread + this.sure)
    }
    ; Surely on its way down: at least half as far as expected since the first look.
    Falling(y, high) {
        way := (this.st0 + this.guess * (this.t - this.t0)) ** 2 - this.st0 ** 2
        return this.seen > 1 && (y - this.y0) * high > Max(0.012, this.sure > 0.01 ? 0.5 * way : 0.022)
    }
    ; When its way is this long (as a root).
    When(root) => this.t0 + this.st / this.seen + (root - this.sr / this.seen) / Max(this.speed, 0.2)
}
