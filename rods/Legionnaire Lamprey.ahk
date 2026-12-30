; Legionnaire Lamprey (a fish, not a rod). While it is reeled, and in the fight of about 60 seconds that
; follows, it attacks the bar:
;   sword   thin and red, stands upright on the track for about 1 s, then turns and slashes to one side
;   spear   falls on an orange field on the track; in the second fight it can be seen high up before
;   arrows  come from the sides. They are not dodged: how they fly is not known yet
; The bar leaves the place of an attack just in time and goes back to the fish. In the second fight there
; is no fish, only a small bar, the health below it and the time.
; Looks: frames of public videos. Times: the wiki (about 1 s). Not used in the game yet.
class Lamprey {
    static WARN := 1.0                           ; seconds from the warning to the hit
    static EARLY := 0.3                          ; seconds to spare when leaving
    static SWORD := 0.11, SPEAR := 0.035         ; how far to each side an attack reaches, as a share of the track
    static HOME := 0.25                          ; where the bar waits in the second fight
    static BOX := [0.2969, 0.76, 0.7031, 0.96]
    static SKY := [0.2969, 0.01, 0.7031, 0.20]
    list := [], dodged := 0, going := false
    __New(boss := false) => this.boss := boss
    ; mid: row of the middle of the track in the picture.
    Look(area, mid, now) {
        this.now := now
        for x in Lamprey.Swords(area, mid, this.boss)
            this.Add("sword", x, now, now + Lamprey.WARN)
        for x in Lamprey.Fields(area, mid)
            this.Add("spear", x, now, now + Lamprey.WARN)
        i := this.list.Length
        while i > 0 {                            ; the hit comes just after the warning is gone
            if now - this.list[i].seen > 0.5
                this.list.RemoveAt(i)
            i--
        }
    }
    Add(kind, x, now, due) {
        for h in this.list
            if h.kind = kind && Abs(h.x - x) < 0.03 {
                h.seen := now, h.x := x, h.due := Min(h.due, due), h.n++
                return
            }
        this.list.Push({kind: kind, x: x, n: 1, first: now, seen: now, due: due, reach: kind = "sword" ? Lamprey.SWORD : Lamprey.SPEAR})
    }
    ; The best place for the bar: where it wants to be, unless something is about to hit there.
    Steer(ctl, want, lo) {
        half := ctl.half, near := []
        for h in this.list {
            if h.n < 2 || this.now - h.first > 2.5       ; one odd frame, or scenery that stays there
                continue
            out := h.reach + half - Abs(want - h.x)      ; way out of its reach
            if h.due - this.now <= Lamprey.EARLY + 1.6 * Sqrt(Max(out, 0) / ctl.a)
                near.Push(h)
        }
        if !near.Length {
            this.going := false
            return want
        }
        best := want, least := 1e9
        loop 61 {
            c := lo + (1 - 2 * lo) * (A_Index - 1) / 60, off := Abs(c - want)
            cost := this.boss ? 0.4 * off + 0.8 * Abs(c - ctl.px) : 0.3 * off / half + (off > 0.85 * half ? 1.5 : 0)
            for h in near {
                cost += Abs(c - h.x) < half + h.reach ? 3 : 0
                if h.due - this.now < 0.35 && (ctl.px - h.x) * (c - h.x) < 0
                    cost += 1.5                  ; not through a place that is hit right now
            }
            if cost < least
                least := cost, best := c
        }
        if Abs(best - want) > 0.02 && !this.going
            this.going := true, this.dodged++
        return best
    }
    Text(at) {
        out := "bar at " Round(at, 2)
        for h in this.list
            out .= ", " h.kind " at " Round(h.x, 2) " for " Round(this.now - h.first, 1) " s"
        return out
    }
    ; --- what is on the screen
    static Tint(p) => (p >> 16) - Max(p >> 8 & 255, p & 255)
    static Swords(area, mid, boss) {
        u := ch / 1080, out := [], step := ch < 1000 ? 1 : 2, side := Round(12 * u), rows := [], x := side, last := -99, top := 0
        for y in boss ? [-27, -22, -16, -8, 0, 8, 15, 44, 48] : [-27, -22, -10, 0, 10, 26, 32, 38, 44]     ; not where the health bar is
            if (y := Round(mid + y * u)) >= 0 && y < area.h
                rows.Push(y)
        while x < area.w - side {
            hits := 0
            for y in rows {
                p := area.Px(x, y)
                if (p >> 16) >= 0x48 && (t := this.Tint(p)) >= 0 {
                    more := t - Max(this.Tint(area.Px(x - side, y)), this.Tint(area.Px(x + side, y)))
                    hits += more >= 22 && t >= 36 || more >= 55 && (p >> 16) >= 2 * (p >> 8 & 255)     ; on a blue track it looks purple
                }
                if A_Index - hits > 2
                    break
            }
            if hits >= rows.Length - 2 {
                if x - last > 16 * u
                    out.Push(x / area.w), top := hits
                else if hits > top
                    out[out.Length] := x / area.w, top := hits
                last := x
            }
            x += step
        }
        return out
    }
    static Orange(p) => (r := p >> 16) >= 0x78 && this.Tint(p) >= 48 && (g := p >> 8 & 255) >= (p & 255) - 14 && g * 100 >= r * 32
    static Fields(area, mid) {
        u := ch / 1080, x := 0, from := last := -1, out := []
        while x <= area.w + 12 * u {
            on := x < area.w
            if on
                for y in [-9, 0, 9]
                    if !this.Orange(area.Px(x, Round(mid + y * u))) {
                        on := false
                        break
                    }
            if on
                from := from < 0 ? x : from, last := x
            else if from >= 0 && x - last > 11 * u {     ; the marker can lie on it
                if last - from >= 26 * u && last - from <= 66 * u
                    out.Push((from + last) / 2 / area.w)
                from := -1
            }
            x += 2
        }
        return out
    }
    ; The spear on its way down, before it is near the track: small and orange in the dark sky.
    static High(area) {
        u := ch / 1080, size := 12 * u, n := Ceil(area.w / size) + 1, count := [], y := 2, out := []
        loop n
            count.Push(0)
        while y < area.h {
            x := 0, done := 0
            while x < area.w {
                p := area.Px(x, y), r := p >> 16, g := p >> 8 & 255
                if r >= 0x78 && g * 100 >= r * 32 && g * 100 <= r * 78 && (p & 255) * 100 <= r * 48 && (i := Floor(x / size) + 1) != done
                    count[i]++, done := i
                x += 3
            }
            y += Max(3, Round(7 * u))
        }
        for i, c in count {
            if c < 3 || (i > 1 && count[i - 1] > c)
                continue
            around := 0
            for d in [-4, -3, 3, 4]
                around += i + d > 0 && i + d <= n ? count[i + d] : 0
            if !around && !(out.Length && i * size / area.w - out[out.Length] < 0.03)
                out.Push((i - 0.5 + (i < n && count[i + 1] ? count[i + 1] / (c + count[i + 1]) : 0)) * size / area.w)
        }
        return out
    }
    ; --- the second fight
    ; Middle row of its track in a picture of BOX, or "": red health that starts at the left end, right below
    ; a black track. Its height depends on the window.
    static Find(area) {
        u := ch / 1080, y := Round(20 * u), n := 0
        while y < area.h {
            on := true
            for part in [0.008, 0.014, 0.02]
                on := on && this.Health(area.Px(Round(part * area.w), y))
            if on
                n++
            else if n {
                if n >= 6 * u && n <= 30 * u && this.Black(area, mid := Round(y - n - 23 * u), u)
                    return mid
                n := 0
            }
            y++
        }
        return ""
    }
    static Health(p) => (p >> 16) >= 0x5C && (p >> 16) <= 0xC0 && (p >> 8 & 255) <= 0x38 && (p & 255) <= 0x44 && this.Tint(p) >= 0x40
    static Black(area, mid, u) {
        dark := bar := 0
        loop 40 {
            p := area.Px(Round((A_Index - 0.5) / 40 * area.w), mid)
            dark += Max(p >> 16, p >> 8 & 255, p & 255) <= 0x24, bar += this.IsBar(p)
        }
        return dark >= 26 && bar >= 2 && bar <= 8
    }
    static IsBar(p) => Min(p >> 16, p >> 8 & 255, p & 255) >= 0xC8 || (p >> 16) >= 0x3C && (p >> 16) <= 0x72 && this.Tint(p) >= 0x18 && (p >> 8 & 255) <= 0x3C
    ; White, or dark red for a while after a hit. Returns [left, right] or "".
    static Bar(area, mid) {
        u := ch / 1080
        On(x) => this.IsBar(area.Px(x, Round(mid - 7 * u))) && this.IsBar(area.Px(x, Round(mid + 7 * u)))
        span := Widest(area.w, On, 22 * u, 10 * u)
        return span && span[2] - span[1] > 0.05 * area.w && span[2] - span[1] < 0.3 * area.w ? [span[1] / area.w, Min(1, (span[2] + 2) / area.w)] : ""
    }
    static Life(area, mid) {
        u := ch / 1080, x := 0, last := 0
        while x < area.w {
            if this.Health(area.Px(x, Round(mid + 30 * u)))
                last := x
            x += 2
        }
        return last / area.w
    }
    static Visible() {
        static area := "", size := ""
        if size != cw "x" ch
            area := Grab(this.BOX), size := cw "x" ch
        area.Shot()
        return this.Find(area) != ""
    }
    ; Plays it. Returns "ok" when it is over, "abort" on pause or lost focus.
    static Play() {
        Status("Boss fight")
        area := Grab(this.BOX), sky := Grab(this.SKY), guard := Lamprey(true), ctl := "", start := last := seen := Clock(), life := 1.0, checked := 0, turn := 0
        loop {
            if !Active()
                return "abort"
            area.Shot(), now := area.t, mid := this.Find(area)
            if mid = "" {
                if now - seen > 0.15
                    MouseHold(false)
                if now - seen > 2 || now - start > 150 {
                    Note("boss fight of " Round(seen - start) " s, health at the end " Round(100 * life) "%, dodged " guard.dodged)
                    return "ok"
                }
                Pause1()
                continue
            }
            seen := now, bar := this.Bar(area, mid), at := bar = "" ? "" : (bar[1] + bar[2]) / 2
            if !ctl {
                if bar = "" {
                    Pause1()
                    continue
                }
                ctl := ReelController(bar[2] - bar[1]), ctl.guard := guard
            }
            guard.Look(area, mid, now)
            if turn := !turn {
                sky.Shot()
                for x in this.High(sky)
                    guard.Add("spear", x, now, now + 0.3)
            }
            if now - checked > 0.1 {
                checked := now, left := this.Life(area, mid)
                if left < life - 0.012
                    Note("health " Round(100 * life) "% to " Round(100 * left) "%: " guard.Text(ctl.x = "" ? 0 : ctl.x))
                life := left
            }
            MouseHold(ctl.Step(this.HOME, at, now - last)), last := now
            while Clock() - now < 0.014
                Pause1()
        }
    }
}
