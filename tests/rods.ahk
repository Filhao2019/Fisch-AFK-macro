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
    spot := "", left := 0, nextHit := 0.0, off := false, lit := false, beat := 0.75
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
            if rule = "Harpoon" && HasProp(c, "place")
                c.place := spot
            if rule = "Metro" && HasProp(c, "litAt") {
                now := Mod(t, beat) < 0.37
                if now && !c.lit
                    c.litAt := t
                c.lit := now, c.now := t, c.drop := 0, c.looks := 99, c.beat := beat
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
                if rule = "Metro" && u && t > 1.2         ; a press on a light counts, any other costs
                    all++, lit := Mod(t, beat) < 0.37, count += lit, prog += lit ? 0.02 : -0.05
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
        if rule = "Harpoon" {                    ; 20 harpoons fly to one place, 0.8 s after its "!"
            if t >= nextNote
                spot := g.U(0.05, 0.95), left := 20, nextHit := t + 0.8, nextNote := t + 5
            if left && t >= nextHit
                left--, nextHit := t + 0.05, all++, hit := on && Abs(spot - b) <= h, count += hit, prog += hit ? 0.01 : 0
            if !left
                spot := ""
        }
        if rule = "Shrink"                       ; narrower until the fish leaves the bar, then wide again
            off := off || t > 1.2 && !on, w := off ? width : Max(width - 0.23, w - 0.03 * dt)
        if rule = "Bound"                        ; narrower, and it stays so
            off := off || t > 1.2 && !on, w := off ? width - 0.29 : Max(width - 0.29, w - 0.05 * dt)
        if rule = "Grow"
            w := Min(0.95, w + 0.075 * dt)
        turn := rule = "Dream" && prog > 0.4 ? -1 : 1
        A := accel * (rule = "Pinion" ? 2 : 1), v += (u ? A : -A) * turn * dt, b += v * dt, h := w / 2
        if rule = "Verdant" {                    ; the green part grows; leaving it costs 20%
            w := Min(0.6, width + 0.02 * t)
            if t > 1.2 && on && Abs(f - b) > h
                prog -= 0.2, all++
        }
        wall := rule = "Verdant" ? Max(h, 0.2) : h
        if b < wall
            b := wall, v := -0.4 * v
        else if b > 1 - wall
            b := 1 - wall, v := -0.4 * v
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
        waited := true
        steps .= LearnPause(seen) " " catchPause " "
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
global REAL := [
    ["Oppressor", 0x0F1115, "627183 4E5966 637685 6F8293 56626F 353E46 1B1B1F", "ABBAD5 A3B9D2 9DB7C7 9CAFC1 9AADBD 8A9EB1 8193A1 717F8F 6A757F 67727C 68717A 686E78 646F78"]
    , ["Record Breaker", 0x171717, "E04846 E1474D D74B4C DE6F6A A02F2E 9C302E 721516", "49465E 48465A 4C4958 4E4959 4C4559 4A4954 494A59 454853 4A4A53 474A57 434657 554748 932A32"]
    , ["Black Fairy", 0x2E201B, "2A2522 2D2A2B 2B2A29 2A292A 292929 2F2F2F 151516", "787879 656564 404041 202021 1A1A18 010001 1A1919 414242 797979 B0B1B1 B6B7B4 010001 4E4D56"]
    , ["Xorcist", 0x4B4A4B, "010101 000001 000000 000000 000000 000000 010101", "010001 FBF9F9 F8F7F6 FCFAFB D2D2D2 E6E6E6 BDBDBD BEBDBD BBBBBB 8E8B8C 010001 010001 010001"]
    , ["Castbound", 0x3A2A4A, "EBF258 C6FF79 9DFF9F 74FEC5 5ED2D8 4C9DE7 7B9AF7", "401383 401184 C5C8E8 36147C 36147B 9F90DB 411088 5C22A4 B7A5E4 480E8E 4B0D90 520B95 C1C0E4"]
    , ["Lullaby", 0x403C4A, "F8E1C9 FCE1C5 FCE1C5 FCE1C5 FCE1C5 FCE1C6 F6E2CA", "232226 262226 272327 2B2527 2C2628 2E282A 342B2D 342D2E 382F30 3B3233 423B3E 4F4A4E A49DA2"]
    , ["Remembrance", 0x262626, "454747 474747 474747 474747 444847 474546 3D4543", "F6F8FA FAFDFD FEFEFE FEFFFF FFFEFF FFFFFF FFFFFF FFFFFF FFFEFF FFFFFF FEFFFF F9FBFB 3F4946"]
    , ["Chasm-Stalker", 0x2D2020, "79302F B74B4E A94646 9D3F3E AF494B B74C4D 5C2220", "6E3A4A 6E373E 793438 853434 833434 823534 7F3532 813536 7F3334 813334 7A373C 6B3A40 5D434D"]
    , ["Noiseform", 0x133049, "36AA6F 55F097 4FE58E 4CDB89 49D184 43C67E 3D9B6B", "010001 010001 093720 00401A 094021 104223 104525 0C411F 023E1B 022C12 07180E 030A08 051B24"]
    , ["Tryhard Rod", 0x2B181A, "C10C11 BE0406 BF0508 C20508 C2060A BE0709 A31517", "351510 371311 560E08 610203 5E0403 5C0303 590301 590401 590606 5A0405 45100E 2D1414 382525"]
    , ["Nates Blade", 0x290000, "B12626 AF2626 AF2626 AF2626 AF2626 AF2626 AF2626", "FEDE3D FEDF3D FCDB3C F1C039 FFDF3E FFDF3E FFDF3E FFDF3E FFDE3E FFDF3E EFBE39 8B6212 634F0E"]
    , ["Halibut Harpoon", 0x3A2A4A, "735221 3B2F75 5348A0 5A4FA5 52479F 4F449C 2F1013", "161616 262626 151515 0F0F0E 111110 151414 0E0D0B 1B1B1B 1A1A1A 0B0A09 100F0F 191919 0A0B0C"]
    , ["Webweaver Rod", 0x522A31, "650E19 DF253F 8A1027 500F21 5F1327 22020A 0F0304", "700809 8F0405 310902 100C09 1E0B06 590609 56090E 1C0A08 110F0F 2C0808 76060B 6F0708 300F0D"]
    , ["Fabulous Rod", 0x3A2A4A, "FFEAF7 FFE3F5 FCE4F4 F5E8F6 EEECF7 E7F0F8 E1F5FB", "E6BFCE E8C1D1 E8C1D1 E8C1D1 E8C1D1 E8C1D1 E8C1D1 E8C1D1 E8C1D1 E8C1D1 E8C1D1 E8C1D1 E3C2D9"]
]

; The other rods: do the colours in their files find the bar and the marker? REAL has colours that were
; sampled in the game: rod, track, bar from top to bottom (6 pixels apart), marker (5 pixels apart).
cw := 1920, ch := 1080
Paint(real, left, right, fish) {
    pic := Canvas(780, 66), pic.Rect(0, 0, 780, 66, 0x5A6B62), pic.Rect(0, 15, 780, 36, real[2])
    l := Round(left * 780), n := Round((right - left) * 780), f := Round(fish * 780)
    for c in StrSplit(real[3], " ")
        pic.Rect(l, 6 * A_Index + 6, n, 6, Integer("0x" c))
    if real[1] = "Black Fairy"                   ; a frame with light ends
        pic.Rect(l, 15, 3, 36, 0x545554), pic.Rect(l + n - 3, 15, 3, 36, 0x545554)
    for c in StrSplit(real[4], " ")
        pic.Rect(f - (real[1] = "Black Fairy" ? 1 : 4), 5 * A_Index - 4, real[1] = "Black Fairy" ? 3 : 9, 5, Integer("0x" c))
    return pic
}
for real in REAL {
    if ONLY != "" && ONLY != real[1]
        continue
    rodPlay := RODS[real[1]], wrong := "", CONTROL := 0.0
    for p in [[0.35, 0.65, 0.5], [0, 0.3, 0.2], [0.7, 1, 0.75], [0.4, 0.7, 0.85], [0.55, 0.85, 0.3]] {
        ReadTrack(Paint(real, p*), "", &mark, &left, &right, &arrow)
        if mark = "" || left = "" || Abs(mark - p[3]) > 0.01 || Abs(left - p[1]) > 0.012 || Abs(right - p[2]) > 0.012
            wrong .= " [" p[1] " " p[2] " " p[3] " read " left " " right " " mark "]"
    }
    Check(real[1] ", its bar and marker are found" wrong, wrong = "")
    empty := Canvas(780, 66), empty.Rect(0, 0, 780, 66, 0x5A6B62)
    ReadTrack(empty, "", &mark, &left, &right, &arrow), Check(real[1] ", nothing is found on scenery", mark = "" || left = "")
}
if ONLY = "" || ONLY = "Own colours" {           ; what the window saves when the user picks colours
    rodPlay := RODS["Castbound"]
    ownLook := PickedLook(Map("OwnBar", "2040C0", "OwnFish", "20E040", "OwnTolerance", 14, "OwnBarY", 0, "OwnFishY", -22))
    pic := Canvas(780, 66), pic.Rect(0, 15, 780, 36, 0x202020), pic.Rect(200, 15, 240, 36, 0x2444BC), pic.Rect(300, 2, 9, 62, 0x24DC44)
    ReadTrack(pic, "", &mark, &left, &right, &arrow)
    Check("own colours replace those of the rod", mark != "" && left != "" && Abs(mark - 304 / 780) < 0.01 && Abs(left - 200 / 780) < 0.01 && Abs(right - 440 / 780) < 0.01)
    ReadTrack(Paint(REAL[5], 0.3, 0.6, 0.4), "", &mark, &left, &right, &arrow), Check("the rod's own colours are then not used", left = "")
    ownLook := "", Check("without colours the recommended ones stay", PickedLook(Map("OwnBar", "", "OwnFish", "", "OwnTolerance", 14, "OwnBarY", 0, "OwnFishY", 0)) = "")
}
if ONLY = "" || ONLY = "Record Breaker" {        ; the notch turns, the yellow part stands still
    worst := 0, times := 0
    for way in [1, -1]
        for speed in [120, 200, 300] {
            c := RODS["Record Breaker"](0.5), zone := 250, due := "", cy := way = 1 ? 220 : 190     ; two heights
            loop 150 {
                t := A_Index / 60, a := 90 + way * speed * t, pic := Canvas(307, 378), pic.Rect(0, 0, 307, 378, 0x7080A0)
                pic.Rect(73, cy - 80, 160, 160, 0x181818), pic.Rect(125, cy - 28, 57, 57, 0xE05090)
                Dot(pic, a, 107, 10, 0xFAFAFA), Dot(pic, zone - 12, 126, 12, 0xFF3C78), Dot(pic, zone, 126, 14, 0xFFF08C), Dot(pic, zone + 12, 126, 12, 0xFF3C78)
                if (wait := c.Turn(pic, t)) != "" && wait < 0.03 {
                    due := t + wait
                    break
                }
            }
            if due != ""
                times++, worst := Max(worst, Abs(Mod(way * (90 + way * speed * due - zone) + 900, 360) - 180) / speed)
        }
    Dot(pic, deg, radius, size, colour) => pic.Rect(Round(153.5 + radius * Cos(deg * 0.01745329) - size / 2), Round(cy + radius * Sin(deg * 0.01745329) - size / 2), size, size, colour)
    Check("Record Breaker, the moment is found at " times " of 6 speeds, at most " Round(worst * 1000) " ms off", times = 6 && worst < 0.025)
    Check("Record Breaker, no record, no press", RODS["Record Breaker"](0.5).Turn(Canvas(307, 378), 0.1) = "")
}
; The codes of the user's screenshots, exactly as they are there: bar left, bar right, marker.
PHOTOS := Map("D.R.E.D.", [[0x0E0E0E], [0x181818], [0x88A4D6, 0x7C95C8, 0x677BA2], 0x9A9A9A]
    , "Doomsekkar Rod", [[0x9064C0, 0x8F57CC, 0x683A9A], [0xA97ADC, 0x9057CD, 0x7546A8], [0x0C080F, 0x110C16], 0x150B24]
    , "Noiseform", [[0x33A95F], [0x2C894D], [0x0C4125], 0x102117], "Halibut Harpoon", [[0x5D52A8], [0x5D52A8], [0x0D0B0B], 0x2A2675]
    , "Fabulous Rod", [[0xF6E8F7], [0xF7E8F6], [0xE8C1D1], 0x303748], "Masterline Rod", [[0xFFEBC2], [0xBFFBF9], [0xFFFFFF], 0xC3B79D]
    , "Chasm-Stalker", [[0x8C3A3A, 0xB64C4C, 0xB24A4A], [0x8C3A3A, 0xB64C4C, 0xB24A4A], [0x7F3535], 0x2A1F1F]
    , "Nates Blade", [[0xB02727, 0x7C0404, 0xB72525], [0xB02727, 0x7F0404, 0xBB2323], [0xFFDF3E, 0x860502, 0xFFC337], 0x2D0000]
    , "MiguRod", [[0xE9B681, 0xE0A66F, 0xD1935B], [0xE9B681, 0xE0A66F, 0xD1935B], [0xF9D9D4, 0xFAD6CE, 0xF9D4C7, 0xF9D2C4, 0xF8D0B7], 0x4A3020])
for name, code in PHOTOS {
    if ONLY != "" && ONLY != name
        continue
    rodPlay := RODS[name], barDy := 0, barWidth := "", CONTROL := 0.1, wrong := ""
    for i, one in code[1]
        for ink in code[3] {
            if one = 0x7C0404 && ink = 0x860502   ; nearly the same colour: cannot be told apart
                continue
            pic := Canvas(780, 66), pic.Rect(0, 0, 780, 66, 0x5A6B62), pic.Rect(0, 12, 780, 42, code[4])
            pic.Rect(230, 12, 156, 42, one), pic.Rect(386, 12, 156, 42, code[2][Min(i, code[2].Length)]), pic.Rect(300, 4, 9, 58, ink)
            for skin in rodPlay.Skins.Length ? rodPlay.Skins : [""] {      ; as Reel does
                ReadTrack(pic, skin, &mark, &left, &right, &arrow)
                if left != "" && right - left > 0.08
                    break
            }
            if mark = "" || left = "" || Abs(mark - 304 / 780) > 0.012 || Abs(left - 230 / 780) > 0.012 || Abs(right - 542 / 780) > 0.012
                wrong .= Format(" {:06X} {:06X} read {} {} {}", one, ink, left, right, mark)
        }
    Check(name ", the codes of the screenshot are read" wrong, wrong = "")
}
if ONLY = "" || ONLY = "Astraeus Serenade" {     ; a thin frame; ends and outline in the colours of the screenshot
    rodPlay := RODS["Astraeus Serenade"], wrong := ""
    for p in [[0.2, 0.7, 0.5], [0, 0.5, 0.2], [0.5, 1, 0.8], [0.2, 0.7, 0.9]] {
        l := Round(p[1] * 780), r := Round(p[2] * 780), m := Round(p[3] * 780)
        pic := Canvas(780, 66), pic.Rect(0, 0, 780, 66, 0x302A24), pic.Rect(0, 17, 780, 32, 0x1C1628), pic.Rect(l, 11, r - l, 45, 0x2F1E3A)
        pic.Rect(l, 11, r - l, 2, 0xB08090), pic.Rect(l, 54, r - l, 2, 0xB08090), pic.Rect(l, 11, 2, 45, 0xD8C55B), pic.Rect(r - 2, 11, 2, 45, 0x9E59FF)
        pic.Rect(m - 5, 2, 10, 62, 0x98816E), pic.Rect(m - 4, 3, 8, 60, 0x2B2235)
        ReadTrack(pic, "", &mark, &left, &right, &arrow)
        if mark = "" || left = "" || Abs(mark - p[3]) > 0.012 || Abs(left - p[1]) > 0.012 || Abs(right - p[2]) > 0.012
            wrong .= " " p[1] " " p[2] " " p[3] " read " left " " right " " mark
    }
    Check("Astraeus Serenade, the codes of the screenshot are read" wrong, wrong = "")
    ReadTrack(Canvas(780, 66), "", &mark, &left, &right, &arrow), Check("Astraeus Serenade, nothing on an empty track", mark = "" && left = "")
}
if ONLY = "" || ONLY = "D.R.E.D." {
    rod := RODS["D.R.E.D."], c := rod(0.52), rodPlay := rod
    pic := Canvas(780, 66), pic.Rect(0, 0, 780, 66, 0x9A9A9A), pic.Rect(200, 12, 400, 42, 0x141414), pic.Rect(300, 4, 7, 58, 0x7C95C8), pic.Rect(500, 4, 2, 58, 0xF0F0F0), pic.Rect(502, 4, 7, 58, 0x303030)
    ReadTrack(pic, "", &mark, &left, &right, &arrow)
    Check("D.R.E.D., both fish are seen", rod.both[1] != "" && rod.both[2] != "" && Abs(rod.both[1] - 303 / 780) < 0.01 && Abs(rod.both[2] - 503 / 780) < 0.012)
    Check("D.R.E.D., the bar goes between them", Abs(c.Aim(mark, 0.26) - 403 / 780) < 0.02), rod.both := [0.1, 0.9], c.x := 0.8
    Check("D.R.E.D., too far apart: the nearer one", c.Aim(0.1, 0.26) = 0.9)
}
if ONLY = "" || ONLY = "Verdant Oath" {          ; the wood of the user's picture, green as in videos
    rodPlay := RODS["Verdant Oath"], CONTROL := 0.1, barDy := 0
    Draw(l, g1, g2, r, f, under := 0x2E3A20) {
        pic := Canvas(780, 66), pic.Rect(0, 0, 780, 66, 0x8A9A80), pic.Rect(0, 15, 780, 36, under), pic.Rect(l, 13, r - l, 40, 0x6A562D)
        pic.Rect(g1, 13, g2 - g1, 40, 0x2E6A0C), pic.Rect(f, 2, 9, 62, 0x434B5B)
        ReadTrack(pic, "", &mark, &left, &right, &arrow)
        return mark = "" || left = "" ? "" : Round(left * 780) " " Round(right * 780) " " Round(mark * 780)
    }
    Near3(text, a, b, f) => text != "" && Abs((n := StrSplit(text, " "))[1] - a) <= 6 && Abs(n[2] - b) <= 6 && Abs(n[3] - f) <= 6
    Check("Verdant Oath, whole bar: " (o := Draw(308, 0, 0, 470, 380)), Near3(o, 308, 470, 384))
    Check("Verdant Oath, broken bar, only the green counts: " (o := Draw(230, 310, 470, 550, 380)), Near3(o, 310, 470, 384))
    Check("Verdant Oath, the fish is on the wood: " (o := Draw(230, 310, 470, 550, 250)), Near3(o, 310, 470, 254))
    Check("Verdant Oath, green scenery is not the green part: " (o := Draw(308, 0, 0, 470, 380, 0x2E6A0C)), Near3(o, 308, 470, 384))
    CONTROL := 0.0
}
if ONLY = "" || ONLY = "Noiseform" {             ; the big sign comes up over scenery; the three signs on the track
    r := Round(1.3 * 150), c := RODS["Noiseform"](0.3)
    Big(kind) {
        pic := Canvas(2 * r, 2 * r)
        loop 2 * r {
            y := A_Index - 1
            pic.Rect(0, y, 2 * r, 1, 0x405060 + (y // 4) * 0x010101)
            dy := (y - r) / 150, half := kind = "SQ" || kind = "GREY" ? (Abs(dy) <= 1 ? 1 : 0) : kind = "CIR" ? (Abs(dy) < 1 ? Sqrt(1 - dy * dy) : 0) : kind = "TRI" ? (Abs(dy) <= 0.95 ? 0.55 + 0.5 * dy : 0) : kind = "ALL" ? 1.3 : 0
            if half > 0
                pic.Rect(Round(r - half * 150), y, Round(2 * half * 150), 1, Map("SQ", 0xF0F0F0, "ALL", 0xF0F0F0, "GREY", 0x101010, "CIR", 0x30E060, "TRI", 0x080808)[kind])
        }
        return pic
    }
    said := ""
    for kind in ["SQ", "CIR", "TRI", "ALL", "GREY", "NONE"]
        c.old := [], c.Sign(Big("NONE"), 0), c.Sign(Big("NONE"), 0.1), said .= kind "=" c.Sign(Big(kind), 0.25) " "
    Check("Noiseform, big sign: " said, said = "SQ=SQ CIR=CIR TRI=TRI ALL= GREY= NONE= ")
    pic := Canvas(780, 66), pic.Rect(0, 0, 780, 66, 0x204030), pic.Rect(180, 23, 19, 20, 0xF0F0F0), k := 0
    loop 20
        i := A_Index, half := Sqrt(Max(0, 100 - (i - 10.5) ** 2)), pic.Rect(Round(420 - half), 22 + i, Round(2 * half), 1, 0xF0F0F0), pic.Rect(Round(620 - i / 2), 22 + i, Max(1, i), 1, 0xF0F0F0)
    z := c.Zones3(pic), Check("Noiseform, three signs on the track", z.Count = 3 && Abs(z["SQ"] - 0.243) < 0.01 && Abs(z["CIR"] - 0.538) < 0.01 && Abs(z["TRI"] - 0.795) < 0.01)
    c.zones := z, c.kind := "TRI", Check("Noiseform, the bar goes to the zone", Abs(c.Aim(0.2, 0.15) - 0.795) < 0.15)
    c.kind := "", Check("Noiseform, without a sign it stays with the fish", c.Aim(0.2, 0.15) = 0.2)
}
if ONLY = "" || ONLY = "Oppressor" {             ; white corners close in around the ball's place
    rod := RODS["Oppressor"], c := rod(0.4), got := ""
    for size in [145, 100, 60] {
        pic := Canvas(780, 66), pic.Rect(0, 0, 780, 66, 0x702818), pic.Rect(0, 15, 780, 36, 0x202020), x := 300 - size // 2
        for y in [8, 56]
            pic.Rect(x, y, 14, 4, 0xF8F8F8), pic.Rect(300 + size // 2 - 14, y, 14, 4, 0xF8F8F8)
        k := c.Corners(pic), got .= k ? Round(k[1] * 780) ":" Round(k[2]) " " : "none "
    }
    Check("Oppressor, the corners: " got, RegExMatch(got, "^300:14[345] 300:(99|100) 300:(59|60) $"))
    Check("Oppressor, no corners", !c.Corners(Canvas(780, 66)))
}
if ONLY = "" || ONLY = "Lines" {                 ; any colours at all
    rodPlay := ReelController, useLines := true, CONTROL := 0.1, barWidth := "", wrong := ""
    for i, set in [[0x203040, 0xA03070, 0x40E0D0], [0xC0B090, 0x505050, 0x101010], [0x101010, 0x2E7DFF, 0xFFE0A0]]
        for p in [[0.3, 0.7, 0.5], [0.05, 0.45, 0.2], [0.55, 0.95, 0.3]] {
            pic := Canvas(780, 66), pic.Rect(0, 0, 780, 66, set[1]), pic.Rect(Round(p[1] * 780), 12, Round((p[2] - p[1]) * 780), 42, set[2]), pic.Rect(Round(p[3] * 780) - 4, 4, 9, 58, set[3])
            Sleep 310                            ; so that it does not keep to the last picture
            ReadTrack(pic, "", &mark, &left, &right, &arrow)
            if mark = "" || left = "" || Abs(mark - p[3]) > 0.012 || Abs(left - p[1]) > 0.012 || Abs(right - p[2]) > 0.012
                wrong .= " " i ": " left " " right " " mark
        }
    Check("Lines, bar and marker in any colours" wrong, wrong = "")
    ReadTrack(Canvas(780, 66), "", &mark, &left, &right, &arrow), Check("Lines, nothing on an empty track", mark = "" && left = "")
    useLines := false, CONTROL := 0.0
}
if ONLY = "" || ONLY = "Black Fairy" {           ; the knife flies over the star from either side
    worst := 0, times := 0
    for way in [1, -1]
        for speed in [250, 400, 700] {
            c := RODS["Black Fairy"](0.38), m := Meeting(), due := ""
            loop 150 {
                t := A_Index / 60, x := 259 - way * (250 - speed * t), pic := Canvas(518, 53), pic.Rect(0, 0, 518, 53, 0x8A7F90)
                if x > 4 && x < 512
                    pic.Rect(Round(x) - 4, 0, 9, 12, 0x5A8A3C), pic.Rect(Round(x) - 3, 12, 7, 41, 0x262622)
                if (k := c.Knife(pic)) != ""
                    m.Add(t, k)
                if (wait := m.In(0.5, t)) != "" && wait < 0.03 {
                    due := t + wait
                    break
                }
            }
            if due != ""
                times++, worst := Max(worst, Abs(due - 250 / speed))
        }
    Check("Black Fairy, the moment is found at " times " of 6 speeds, at most " Round(worst * 1000) " ms off", times = 6 && worst < 0.02)
}
if ONLY = "" || ONLY = "Halibut Harpoon" {
    c := RODS["Halibut Harpoon"](0.4), pic := Canvas(780, 61), pic.Rect(0, 0, 780, 61, 0x4A6A80), none := c.Mark(pic)
    pic.Rect(500, 10, 34, 34, 0x3C34A8), due := c.Mark(pic)
    Check("Halibut Harpoon, the ! is found", none = "" && due != "" && Abs(due - 517 / 780) < 0.01)
}
if ONLY = "" || ONLY = "Stellarwave Melody" {    ; signs come up in a mixed order; each click lights a star
    rod := RODS["Stellarwave Melody"], c := rod(0.4), order := [7, 2, 11, 4, 9, 1, 12, 5, 3, 10, 6, 8], lit := 0, clicks := [], u := 1
    loop 420 {
        t := A_Index / 60, sky := Canvas(1030, 176), sky.Rect(0, 0, 1030, 176, 0x30343C), sky.Rect(125, 138, 780, 32, 0x9080D0)
        loop 12
            sky.Rect(Round(124.8 + 780 * (rod.STARS[1] + (A_Index - 1) * rod.STARS[2])) - 5, 8, 11, 11, A_Index <= lit ? 0xF0F0F0 : 0x7040B0)
        for n in order
            if t > 0.5 + 0.2 * A_Index && A_Index > lit {
                x := Round(124.8 + 780 * (rod.SIGNS[1] + (n - 1) * rod.SIGNS[2]))
                loop 3
                    sky.Rect(x - 20, 138 + 9 * A_Index - 6, 40, 4, 0x140C24)
            }
        if next := c.Wheel(sky, t)
            c.tried := t, clicks.Push(next), lit += next = order[lit + 1]
    }
    text := ""
    for n in clicks
        text .= n " "
    Check("Stellarwave Melody, 12 signs in the right order: " text, text = "7 2 11 4 9 1 12 5 3 10 6 8 ")
    Check("Stellarwave Melody, no stars, no click", rod(0.4).Wheel(Canvas(1030, 176), 1) = 0)
}
if ONLY = "" || ONLY = "Bellona's Waraxe" {      ; two tracks with the normal white bar
    rodPlay := RODS["Bellona's Waraxe"], pic := Canvas(764, 28), pic.Rect(0, 0, 764, 28, 0x202228), pic.Rect(200, 2, 380, 24, 0xFFFFFF), pic.Rect(420, 0, 9, 28, C_FISH)
    Check("Bellona's Waraxe, a track is read", rodPlay.Read(pic, &mark, &left, &right, &arrow) && Abs(mark - 424 / 764) < 0.01 && Abs(left - 200 / 764) < 0.01 && Abs(right - 580 / 764) < 0.01)
}
rodPlay := ReelController
Versus("Verdant Oath", "Verdant", 0.2, 0.75, [0.16], (a, b) => a[2] >= b[2] - 0.03 && a[2] > 0.8)
Versus("Halibut Harpoon", "Harpoon", 0.4, 0.56, [0.10, 0.03], (a, b) => a[2] >= b[2] && a[4] / Max(a[5], 0.01) > b[4] / Max(b[5], 0.01))
Versus("Lullaby", "Metro", 0.55, 0.5, [0.12], (a, b) => a[2] > b[2] && a[4] / Max(a[5], 0.01) > 0.95)
Versus("Ruinous Oath", "Shrink", 0.38, 0.3, [0.12, 0.04], (a, b) => a[2] >= b[2] - 0.05 && a[3] > b[3] - 0.03)
Versus("Castbound", "Bound", 0.44, 0.4, [0.12, 0.04], (a, b) => a[2] >= b[2] && a[3] > b[3] - 0.02)
Versus("Nates Blade", "Grow", 0.3, 0.44, [0.12, 0.04], (a, b) => a[2] >= b[2] && a[3] > b[3] - 0.02)
Versus("Lemonade Serenade", "Lemon", 0.5, 0.3, [0.19, 0.03], (a, b) => a[2] >= b[2] && a[1] < b[1] + 0.3 && a[5] > 0.4 * a[1])
Versus("Pinion's Aria", "Pinion", 0.3, 0.3, [0.12, 0.04], (a, b) => a[2] >= b[2] && a[4] / a[5] > b[4] / b[5])
Versus("Dreambreaker", "Dream", 0.53, 0.66, [0.12], (a, b) => a[2] > b[2] && a[2] > 0.9)
Versus("Dreambreaker", "none", 0.53, 0.66, [0.12], (a, b) => a[2] >= b[2] && a[3] > b[3] - 0.02)
Versus("Requiem", "Requiem", 0.4, 0.63, [0.12, 0.03], (a, b) => a[2] > 0.95)
Versus("MiguRod", "Migu", 0.4, 0.2, [0.12, 0.04], (a, b) => a[2] >= b[2] && a[4] / Max(a[5], 0.01) > b[4] / Max(b[5], 0.01))
Say(bad ? bad " WRONG" : "all ok")
ExitApp(bad ? 1 : 0)
