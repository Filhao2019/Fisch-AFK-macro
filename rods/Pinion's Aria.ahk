; Pinion's Aria. Notes fall onto the bar every 1 to 2 s. A note caught by the bar gives progress,
; Control and a slower fish; a missed one takes them away. Seven in a row start Resonance, in
; which the fish follows the bar. So the bar goes where it covers the next note and the fish,
; and to the note if it cannot cover both.
RODS["Pinion's Aria"] := PinionsAria
class PinionsAria extends ReelController {
    static Credit := " (note colour from DeepFish by Yato)"
    static NOTE := 0xB2CFFF, TOL := 15
    static TOP := 0.40                           ; look for notes from this height down to the track
    Stretch := true
    notes := [], sky := ""                       ; notes: [x, y, first y, last seen], 0..1
    Look(area, now) {
        if !this.sky
            this.sky := Grab([R_BAR[1], PinionsAria.TOP, R_BAR[3], R_BAR[2]])
        this.sky.Shot(), this.Follow(this.Find(this.sky), now)
    }
    ; Groups of note-coloured pixels, as [x, y] of their lowest row.
    Find(area) {
        found := [], w := area.w, y := area.h - 4, c := PinionsAria.NOTE, tol := PinionsAria.TOL
        while y >= 0 {
            x := 0, from := -1
            while x <= w {
                p := x < w ? area.Px(x, y) : 0
                if Abs((p & 255) - (c & 255)) <= tol && Near(p, c, tol) {
                    if from < 0
                        from := x
                    to := x
                } else if from >= 0 && x - to > w * 0.03 {
                    if to - from >= w * 0.01 && to - from < w * 0.16
                        Add((from + to) / 2 / w, y / area.h)
                    from := -1
                }
                x += 6
            }
            y -= 12
        }
        return found
        Add(x, y) {
            for f in found
                if Abs(f[1] - x) < 0.07 && f[2] - y < 0.25
                    return
            found.Push([x, y])
        }
    }
    ; Only what comes down is a note; sky and snow in that colour stay where they are.
    Follow(found, now) {
        for f in found {
            for n in this.notes
                if Abs(n[1] - f[1]) < 0.05 && f[2] >= n[2] - 0.03 && f[2] < n[2] + 0.35 {
                    n[1] := f[1], n[2] := f[2], n[4] := now
                    continue 2
                }
            this.notes.Push([f[1], f[2], f[2], now])
        }
        i := this.notes.Length
        while i > 0 {                            ; it lands a moment after it leaves the picture
            if now - this.notes[i][4] > (this.notes[i][2] > 0.8 ? 0.25 : 0.1)
                this.notes.RemoveAt(i)
            i--
        }
    }
    Aim(fish, lo) {
        low := "", next := ""
        for n in this.notes
            if n[2] - n[3] > 0.04
                if low = "" || n[2] > low[2]
                    next := low, low := n
                else if next = "" || n[2] > next[2]
                    next := n
        if low = ""
            return fish
        want := [[low[1], 3]]
        if next != ""
            want.Push([next[1], 0.6])
        return this.Best(fish, lo, want, [])
    }
}
