; Plays simulated fights with the real controllers and checks that each rod file beats normal
; reeling at that rod's rules. No game and no input needed. Prints one line per check:
;   AutoHotkey64.exe /ErrorStdOut tests\rods.ahk [fights per check] [rod name] | more
; Without a rod name it checks all of them, which takes minutes.
#Include ..\FischMacro.ahk
#SingleInstance Off                              ; so that several rods can be checked at once
OnError((e, *) => (FileAppend("ERROR " e.Message " " e.Extra " line " e.Line " " e.File "`n" e.Stack "`n", "*"), ExitApp(2)))
SetTimer(() => ExitApp(3), -600000)
N := A_Args.Length ? Integer(A_Args[1]) : 40, ONLY := A_Args.Length > 1 ? A_Args[2] : "", bad := 0
FALL := 1.2                                      ; seconds a note of Pinion's Aria can be seen falling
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
                seen := [], land := HasProp(kind, "LAND") ? kind.LAND : 1
                for p in notes                   ; the last part of the way is not in the picture
                    if p[2] * land > 0.02 && p[2] * land < 0.98
                        seen.Push([Px762(p[1]), p[2] * land])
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
                p[2] += dt / FALL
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
if ONLY = "" || ONLY = "Tranquility Rod" {       ; two close notes in lane 1, at two speeds
  for fall in [500, 734] {
    rod := RODS["Tranquility Rod"], follow := ["", "", "", ""], hits := [], line := 0
    start := [[1, 0.0], [3, 0.1], [1, 0.25], [4, 0.5], [2, 0.5]]     ; lane, second it enters
    loop 130 {
        now := A_Index / 60, pic := Canvas(762, 596)
        for part in rod.LANES
            pic.Rect(Round(762 * part) - 60, 503, 120, 20, 0x3050A0)
        for s in start
            if now > s[2] && (y := Round((now - s[2]) * fall) - 50) < 513
                pic.Rect(Round(762 * rod.LANES[s[1]]) - 60, y, 120, 50, 0xE05090)
        lanes := rod.Lanes4(pic), line := rod.Line(lanes, 596) || line
        loop 4
            if rod.Due(follow, A_Index, lanes[A_Index], line, 596, now)
                hits.Push([A_Index, now])
    }
    late := 0
    for s in start {                             ; the middle of the note meets the line then
        due := s[2] + (513 + 25) / fall, off := 9
        for h in hits
            if h[1] = s[1] && Abs(h[2] + rod.LEAD - due) < Abs(off)
                off := h[2] + rod.LEAD - due
        late := Max(late, Abs(off))
    }
    Check("Tranquility Rod, " fall " px/s, " hits.Length " presses for 5 notes, at most " Round(late * 1000) " ms off", hits.Length = 5 && late < 0.025)
  }
    Check("Tranquility Rod, nothing seen on an empty track", !rod.Line(rod.Lanes4(Canvas(762, 596)), 596))
}
if ONLY = "" || ONLY = "Pinion's Aria" {         ; its bar and marker, in the colours of a real picture
    rail := [0xA1BAC8, 0xB2ADD4, 0xACBDD6, 0xB5A3CC]
    Scene(left, right, fish, look := "") {
        pic := Canvas(778, 68)
        loop 4
            pic.Rect((A_Index - 1) * 195, 20, A_Index = 4 ? 193 : 195, 33, rail[A_Index])
        if right > left {
            l := Round(left * 778), n := Round((right - left) * 778)
            pic.Rect(l, 13, n, 46, look = "red" || look = "pink" ? 0xB7ACCD : 0xB5E2FC)
            loop n - 6 {
                t := Mod(A_Index, 110) / 110
                pic.Rect(l + 2 + A_Index, 16, 1, 40, look = "red" ? 0xCB5B70 : look = "pink" ? 0xC58FB8 : look = "hollow" ? 0x9E8AA2
                    : Round(0xA1 + 0x31 * t) << 16 | Round(0xD8 - 0x2E * t) << 8 | 0xFD)
            }
        }
        if fish != "" {
            f := Round(fish * 778)
            pic.Rect(f - 6, 13, 12, 36, 0xA2A4DD), pic.Rect(f - 4, 4, 8, 22, 0x70E4FF)
            pic.Rect(f - 4, 26, 8, 20, 0xBBBEFD), pic.Rect(f - 4, 46, 8, 20, 0xC98FFC)
        }
        return pic
    }
    See(name, l, r, f, look := "") {
        ReadTrack(Scene(l, r, f, look), BAR_SKINS[1], &mark, &left, &right, &arrow)
        Check("Pinion's Aria, " name, (f = "" ? mark = "" : mark != "" && Abs(mark - f) < 0.01)
            && (r > l ? left != "" && Abs(left - l) < 0.01 && Abs(right - r) < 0.01 : left = ""))
    }
    rodPlay := RODS["Pinion's Aria"]
    See("bar and marker", 0.35, 0.65, 0.5), See("bar at the left end", 0, 0.3, 0.1), See("bar at the right end", 0.7, 1, 0.9)
    See("narrow bar", 0.4, 0.5, 0.45), See("very narrow bar", 0.4, 0.46, 0.7), See("very narrow dull bar", 0.4, 0.46, 0.7, "hollow"), See("wide bar", 0.2, 0.75, 0.3), See("marker outside the bar", 0.5, 0.8, 0.2)
    See("only the borders of the bar are bright", 0.5, 0.8, 0.2, "hollow"), See("red bar", 0.26, 0.56, 0.4, "red"), See("pink bar", 0.26, 0.56, 0.4, "pink")
    See("marker without a bar", 0, 0, 0.5), See("rail alone", 0, 0, "")
    c := RODS["Pinion's Aria"](0.3)
    for name, parts in Map("double note", [[0, 40], [40, 40], [17, 0], [17, 10]], "single note", [[0, 40], [17, 0]]) {
        pic := Canvas(778, 672)
        for q in parts
            pic.Rect(300 + q[1], 200 + q[2], name = "single note" ? (q[2] ? 24 : 16) : (q[2] = 40 ? 22 : 45), q[2] = 40 ? 20 : 14, q[2] = 40 ? 0xB6CFFF : 0xD6C0FF)
        pic.Rect(500, 300, 200, 90, 0xB6CFFF), got := c.Find(pic), wide := name = "single note" ? 33 : 62
        Check("Pinion's Aria, " name " is found, a big patch in its colour is not", got.Length = 1
            && Abs(got[1][1] - (300 + wide / 2) / 778) < 0.01 && Abs(got[1][2] - 259 / 672) < 0.005)
    }
    rodPlay := ReelController, pic := Canvas(762, 28), pic.Rect(200, 0, 230, 28, 0xCF4B4B), pic.Rect(300, 0, 8, 28, C_FISH)
    ReadTrack(pic, BAR_SKINS[1], &mark, &left, &right, &arrow)
    Check("other rods: red is not a bar", mark != "" && left = "")
}
if ONLY = "" || ONLY = "Pinion's Aria" {         ; when the bar leaves the fish at 0.5 for a note, and comes back
    ; Drops notes [x, second it lands] past a bar that does what Step() says. Returns for each tick
    ; [time, where it wants to go, bar centre].
    Drop(notes, seconds, fish := 0.5) {
        rod := RODS["Pinion's Aria"], c := rod(0.3), x := 0.5, v := 0.0, out := [], sent := [true, false, true], aim := 0, c.a := 2.0
        c.DefineProp("Aim", {Call: (me, f, lo) => aim := rod.Prototype.Aim.Call(me, f, lo)})
        loop Round(seconds * 60) {
            now := A_Index / 60, seen := [[0.1, 0.6]]        ; and a cloud in the colour of a note
            for n in notes
                if (y := rod.LAND * (1 - (n[2] - now) / FALL)) > 0.02 && y < 0.98
                    seen.Push([n[1], y])
            c.Follow(seen, now), sent.Push(c.Step(fish, x, 1 / 60)), u := sent.RemoveAt(1) ? 1 : -1
            v += 2 * u / 60, x := Clamp(x + v / 60, 0.15, 0.85), v := x = 0.15 || x = 0.85 ? 0.0 : v
            out.Push([now, aim, x])
        }
        return out
    }
    Leaves(out, fish := 0.5) {                   ; when it first wants to go somewhere else
        for o in out
            if Abs(o[2] - fish) > 0.03
                return o[1]
        return 99
    }
    At(out, t) => out[Round(t * 60)][3]
    close := Drop([[0.68, 2]], 4), away := Drop([[0.9, 2]], 4)
    Check("Pinion's Aria, a cloud in the colour of a note is ignored", Leaves(Drop([], 2)) = 99)
    Check("Pinion's Aria, a high note leaves the bar on the fish, until " Round(2 - Leaves(away), 2) " s before it lands", 2 - Leaves(away) < 0.75 * FALL)
    Check("Pinion's Aria, leaves " Round(2 - Leaves(close), 2) " s before a near note and earlier for a far one", Leaves(away) < Leaves(close) - 0.1)
    Check("Pinion's Aria, is at both in time: " Round(At(close, 2), 2) " " Round(At(away, 2), 2), Abs(At(close, 2) - 0.68) < 0.15 && Abs(At(away, 2) - 0.9) < 0.15)
    Check("Pinion's Aria, wants the fish again right after it: " Round(away[126][2], 2) ", is there 1.5 s later: " Round(At(away, 3.5), 2), Abs(away[126][2] - 0.5) < 0.01 && Abs(At(away, 3.5) - 0.5) < 0.05)
    Check("Pinion's Aria, a note beside the fish: keeps both", Abs(At(close, 2) - 0.5) < 0.15)
    two := Drop([[0.75, 2], [0.3, 3]], 4)
    Check("Pinion's Aria, two notes: first " Round(At(two, 2), 2) ", then " Round(At(two, 3), 2), Abs(At(two, 2) - 0.75) < 0.15 && Abs(At(two, 3) - 0.3) < 0.15)
}
Versus("Lemonade Serenade", "Lemon", 0.5, 0.3, [0.19, 0.03], (a, b) => a[2] >= b[2] && a[1] < b[1] + 0.3 && a[5] > 0.4 * a[1])
Versus("Pinion's Aria", "Pinion", 0.3, 0.3, [0.12, 0.04], (a, b) => a[2] >= b[2] && a[4] / a[5] > b[4] / b[5])
Versus("Dreambreaker", "Dream", 0.53, 0.66, [0.12], (a, b) => a[2] > b[2] && a[2] > 0.9)
Versus("Dreambreaker", "none", 0.53, 0.66, [0.12], (a, b) => a[2] >= b[2] && a[3] > b[3] - 0.02)
Versus("Requiem", "Requiem", 0.4, 0.63, [0.12, 0.03], (a, b) => a[2] > 0.95)
Versus("MiguRod", "Migu", 0.4, 0.2, [0.12, 0.04], (a, b) => a[2] >= b[2] && a[4] / Max(a[5], 0.01) > b[4] / Max(b[5], 0.01))
Say(bad ? bad " WRONG" : "all ok")
ExitApp(bad ? 1 : 0)
