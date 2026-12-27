; Plays simulated fights with the real controllers and checks that each rod file beats normal
; reeling at that rod's rules. No game and no input needed. Prints one line per check:
;   AutoHotkey64.exe /ErrorStdOut tests\rods.ahk [fights per check] [rod name] | more
; Without a rod name it checks all of them, which takes minutes.
#Include ..\FischMacro.ahk
#SingleInstance Off                              ; so that several rods can be checked at once
OnError((e, *) => (FileAppend("ERROR " e.Message " " e.Extra " line " e.Line " " e.File "`n" e.Stack "`n", "*"), ExitApp(2)))
SetTimer(() => ExitApp(3), -600000)
N := A_Args.Length ? Integer(A_Args[1]) : 40, ONLY := A_Args.Length > 1 ? A_Args[2] : "", bad := 0
class Rng {                                      ; seeded, so every controller gets the same fish
    __New(seed) {
        this.s := Mod(seed * 48271 + 11, 2147483647)
        loop 5
            this.F()
    }
    F() => (this.s := Mod(this.s * 48271, 2147483647)) / 2147483647
    U(a, b) => a + (b - a) * this.F()
}
class Fish {                                     ; fischipedia.org/wiki/Resilience
    __New(res, seed) {
        this.r := Rng(seed), this.res := Max(res, 0.2), this.rd := Clamp(res, 0.8, 1.2)
        this.re := Clamp(res, 0.8, 1.4), this.rt := Clamp(res, 0.1, 1.5)
        this.f := this.src := this.dst := 0.5, this.t0 := this.lastT := this.t := 0, this.dur := 1, this.moved := false
    }
    Step(dt) {                                   ; call at 60 Hz: the move roll is per frame
        this.t += dt, r := this.r, this.moved := false
        if r.U(2 * this.res, 5.1 * this.res) < this.t - this.lastT {
            d := this.f < 0.05 ? this.f + r.U(0.09, 0.32) * this.re : this.f + r.U(-0.4, 0.4) * this.rd
            this.src := this.f, this.dst := Clamp(d, 0.03, 0.90), this.t0 := this.lastT := this.t
            this.dur := r.U(1.3, 3.5) * this.rt, this.moved := true
        }
        p := Clamp((this.t - this.t0) / this.dur, 0, 1)
        return this.f := this.src + (this.dst - this.src) * (1 - (1 - p) ** 2)
    }
}
Px762(z) => Round(z * 762) / 762

; One fight. rule: which rod's rules the game follows. Returns seconds, caught, share of the
; time with the fish in the bar, and a count (drops, notes, slashes or clicks).
Fight(kind, rule, res, width, accel, speed, seed) {
    fi := Fish(res, seed), tk := Rng(seed + 7), g := Rng(seed + 13), dt := 1 / 240, k := 0
    b := 0.5, v := 0.0, w := width, prog := 0.2, u := false, f := 0.5, ins := 0, n := 0, count := 0, all := 0
    q := [], next := 0.0, last := 0.0, t := 0.0, c := kind(width), charge := 0.0, up := 0.0, falling := []
    notes := [], nextNote := 1.0, marks := [], flips := -1.0, snapped := false
    while t < 90 && prog > 0 && prog < 1 && !snapped {
        t += dt, h := w / 2
        if Mod(k++, 4) = 0 {
            f := fi.Step(1 / 60)
            if rule = "Migu" && fi.moved && !marks.Length && g.F() < 0.41
                loop 3
                    marks.Push([g.U(0.03, 0.97), t + (A_Index - 1) * 0.2])
        }
        if t >= next {                           ; controller tick, sees the bar as it is now
            d := t - last, last := t
            if rule = "Pinion" && HasProp(c, "notes") {
                seen := []
                for p in notes
                    if p[2] > 0.02 && p[2] < 0.98
                        seen.Push([Px762(p[1]), p[2]])
                c.Follow(seen, t)
            }
            if rule = "Migu" && HasProp(c, "marks") {
                c.now := t
                for m in marks
                    if t >= m[2]
                        c.Mark(Px762(m[1]), t)
                while c.marks.Length && t - c.marks[1][3] > 0.15
                    c.marks.RemoveAt(1)
            }
            if c.Stretch
                c.SetWidth(w)
            q.Push([t + 0.033, c.Step(Px762(f), Px762(b), d)]), next := t + tk.U(0.014, 0.020)
        }
        on := Abs(f - b) <= h
        while q.Length && q[1][1] <= t {
            if q[1][2] != u {
                u := q[1][2]
                if rule = "Requiem" {            ; each click counts, too fast snaps the line
                    count++, prog += on ? 0.05 : 0
                    snapped := snapped || t - flips < 0.15, flips := t
                }
                if !u && charge >= 0.5 {         ; let go: the drops fall
                    loop Min(5, Floor(charge / 0.5))
                        falling.Push([t + 1 + 0.1 * A_Index, b + g.U(-0.3, 0.3)])
                    charge := 0.0
                }
                up := t
            }
            q.RemoveAt(1)
        }
        if rule = "Lemon" {
            if u && charge < 2.5
                charge += dt, w -= 0.11 * dt
            else if !u && t - up > 0.35
                charge := 0.0
            if !u && charge < 0.5
                w := Min(width, w + (charge = 0 ? 1.2 : 0.03) * dt)
            while falling.Length && falling[1][1] <= t {
                all++, hit := Abs(falling[1][2] - b) <= h
                count += hit, prog += hit ? 0.05 : 0.01, falling.RemoveAt(1)
            }
        }
        if rule = "Pinion" {
            if t >= nextNote
                notes.Push([g.U(0.08, 0.92), 0.0]), nextNote := t + g.U(1, 2)
            for p in notes
                p[2] += dt / 1.2
            if notes.Length && notes[1][2] >= 1 {
                all++, hit := Abs(notes[1][1] - b) <= h, count += hit, notes.RemoveAt(1)
                prog += hit ? 0.03 : -0.10, w := Clamp(w + (hit ? 0.025 : -0.15), 0.12, width + 0.2)
            }
        }
        if rule = "Migu" && marks.Length && t >= marks[1][2] + 1.65 {
            all++, hit := Abs(marks[1][1] - b) <= h
            count += !hit, prog += hit ? 0 : 0.04, marks.RemoveAt(1)
            if hit
                w := Max(0.1, w - 0.05)
        }
        turn := rule = "Dream" && prog > 0.4 ? -1 : 1
        A := accel * (rule = "Pinion" ? 2 : 1), v += (u ? A : -A) * turn * dt, b += v * dt, h := w / 2
        if b < h
            b := h, v := -0.4 * v
        else if b > 1 - h
            b := 1 - h, v := -0.4 * v
        n++, ins += on, prog += (on ? speed : -speed) * dt
    }
    return [t, prog >= 1, ins / n, count, all]
}
Many(kind, rule, res, width, accel, speed) {
    s := [0, 0, 0, 0, 0]
    loop N {
        o := Fight(kind, rule, res, width, accel, speed, A_Index * 1000 + Round(res * 100))
        loop 5
            s[A_Index] += o[A_Index] / N
    }
    return s
}
Say(text) => FileAppend(text "`n", "*")
Check(name, ok) {
    global bad += !ok
    Say((ok ? "ok    " : "WRONG ") name)
}
Show(s) => Format("{:5.1f} s  caught {:3.0f}%  fish in bar {:3.0f}%  hits {:.1f} of {:.1f}", s[1], 100 * s[2], 100 * s[3], s[4], s[5])
; Compares a rod file with normal reeling. better(rod, normal) decides.
Versus(name, rule, width, res, speeds, better) {
    if ONLY != "" && ONLY != name
        return
    for accel in [0.7, 1.2]
        for speed in speeds {
            old := Many(ReelController, rule, res, width, accel, speed), new := Many(RODS[name], rule, res, width, accel, speed)
            Check(name ", bar speed " Round(accel, 1) ", progress " Round(speed * 100) "%/s", better(new, old))
            Say("        normal  " Show(old) "`n        rod     " Show(new))
        }
}
if ONLY = "" || ONLY = "Lemonade Serenade" {     ; wait after a catch: too short on the third cast
    steps := ""
    for seen in [true, true, false, true] {
        waited := true, barSeen := seen
        steps .= LearnPause() " " catchPause " "
    }
    Check("wait after a catch: " steps, steps = "1 1800 1 1600 0 1800 1 1800 ")
}
; A picture to read from, instead of the screen.
class Canvas {
    __New(w, h) => (this.w := w, this.h := h, this.buf := Buffer(w * h * 4, 0))
    Rect(x, y, w, h, c) {
        loop Max(0, Min(this.h, y + h) - (y0 := Max(0, y))) {
            row := y0 + A_Index - 1
            loop w
                NumPut("UInt", c, this.buf, (row * this.w + x + A_Index - 1) * 4)
        }
    }
    Px(x, y) => NumGet(this.buf, (y * this.w + x) * 4, "UInt")
}
if ONLY = "" || ONLY = "Tranquility Rod" {       ; notes at 500 px/s, two close ones in lane 1
    rod := RODS["Tranquility Rod"], follow := ["", "", "", ""], hits := [], line := 0
    start := [[1, 0.0], [3, 0.1], [1, 0.25], [4, 0.5], [2, 0.5]]     ; lane, second it enters
    loop 130 {
        now := A_Index / 60, pic := Canvas(762, 596)
        for part in rod.LANES
            pic.Rect(Round(762 * part) - 60, 503, 120, 20, 0x3050A0)
        for s in start
            if now > s[2] && (y := Round((now - s[2]) * 500) - 50) < 513
                pic.Rect(Round(762 * rod.LANES[s[1]]) - 60, y, 120, 50, 0xE05090)
        lanes := rod.Lanes4(pic), line := rod.Line(lanes, 596) || line
        loop 4
            if rod.Due(follow, A_Index, lanes[A_Index], line, 596, now)
                hits.Push([A_Index, now])
    }
    late := 0
    for s in start {                             ; the middle of the note meets the line then
        due := s[2] + (513 + 25) / 500, off := 9
        for h in hits
            if h[1] = s[1] && Abs(h[2] + rod.LEAD - due) < Abs(off)
                off := h[2] + rod.LEAD - due
        late := Max(late, Abs(off))
    }
    Check("Tranquility Rod, " hits.Length " presses for 5 notes, at most " Round(late * 1000) " ms off", hits.Length = 5 && late < 0.025)
    Check("Tranquility Rod, nothing seen on an empty track", !rod.Line(rod.Lanes4(Canvas(762, 596)), 596))
}
if ONLY = "" || ONLY = "Pinion's Aria" {         ; a falling note, and a cloud in its colour
    c := RODS["Pinion's Aria"](0.3), c.half := 0.15
    loop 40 {
        pic := Canvas(762, 477), pic.Rect(600, 5 + A_Index * 10, 40, 40, 0xB2CFFF), pic.Rect(100, 300, 60, 50, 0xB4D0FF)
        c.Follow(c.Find(pic), A_Index / 60)
    }
    at := c.Aim(0.5, 0.15)
    Check("Pinion's Aria, bar covers the falling note at 0.81 and not the cloud: goes to " Round(at, 2), Abs(at - 0.814) < 0.13)
}
Versus("Lemonade Serenade", "Lemon", 0.5, 0.3, [0.19, 0.03], (a, b) => a[2] >= b[2] && a[1] < b[1] + 0.3 && a[5] > 0.4 * a[1])
Versus("Pinion's Aria", "Pinion", 0.3, 0.3, [0.12, 0.04], (a, b) => a[2] >= b[2] && a[4] / a[5] > b[4] / b[5])
Versus("Dreambreaker", "Dream", 0.53, 0.66, [0.12], (a, b) => a[2] > b[2] && a[2] > 0.9)
Versus("Dreambreaker", "none", 0.53, 0.66, [0.12], (a, b) => a[2] >= b[2] && a[3] > b[3] - 0.02)
Versus("Requiem", "Requiem", 0.4, 0.63, [0.12, 0.03], (a, b) => a[2] > 0.95)
Versus("MiguRod", "Migu", 0.4, 0.2, [0.12, 0.04], (a, b) => a[2] >= b[2] && a[4] / Max(a[5], 0.01) > b[4] / Max(b[5], 0.01))
Say(bad ? bad " WRONG" : "all ok")
ExitApp(bad ? 1 : 0)
