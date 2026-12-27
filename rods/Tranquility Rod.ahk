; Tranquility Rod. No bar and no fish: coloured notes fall in 4 lanes, and the key of the lane
; has to be pressed when a note reaches the line. Needs the default settings of the rod: keys
; D F J K from left to right, notes falling down.
RODS["Tranquility Rod"] := TranquilityRod
class TranquilityRod {
    static Skins := [], Credit := " (lane layout from DeepFish by Yato)"
    static KEYS := ["d", "f", "j", "k"], LANES := [0.123, 0.374, 0.622, 0.875]
    static LEAD := 0.045                         ; seconds from pressing to the game reacting
    static area := "", size := ""
    static Open() {
        if this.size != cw "x" ch
            this.area := Grab([R_BAR[1], 0.29, R_BAR[3], R_BAR[2]]), this.size := cw "x" ch
        this.area.Shot()
        return this.Line(this.Lanes4(this.area), this.area.h) > 0
    }
    ; Coloured pieces in each lane from top to bottom, as [top, bottom].
    static Lanes4(area) {
        lanes := []
        for part in this.LANES {
            x := Round(area.w * part), list := [], from := -1, y := 0
            while y <= area.h {
                p := y < area.h ? area.Px(x, y) : 0, r := p >> 16, g := p >> 8 & 255, b := p & 255
                if Max(r, g, b) > 90 && Max(r, g, b) - Min(r, g, b) > 35 {
                    if from < 0
                        from := y
                } else if from >= 0
                    list.Push([from, y - 1]), from := -1
                y++
            }
            lanes.Push(list)
        }
        return lanes
    }
    ; Height of the line: flat pieces next to each other in at least 3 lanes, or 0.
    static Line(lanes, h) {
        best := 0
        for lane in lanes
            for one in lane {
                mid := (one[1] + one[2]) / 2, n := 0
                if !Flat(one) || Abs(mid - 0.861 * h) > 0.11 * h
                    continue
                for other in lanes
                    for two in other
                        if Flat(two) && Abs((two[1] + two[2]) / 2 - mid) <= 0.018 * h {
                            n++
                            break
                        }
                if n >= 3
                    best := Max(best, mid)
            }
        return best
        Flat(p) => p[2] - p[1] >= 0.012 * h && p[2] - p[1] <= 0.052 * h
    }
    static Play() {
        start := seen := Clock(), line := 0, down := [0, 0, 0, 0], notes := ["", "", "", ""], result := ""
        while result = "" {
            if !Active()
                result := "abort"
            else {
                this.area.Shot(), now := this.area.t, lanes := this.Lanes4(this.area), at := this.Line(lanes, this.area.h)
                if at
                    seen := now, line := at
                loop 4 {
                    if this.Due(notes, A_Index, lanes[A_Index], line, this.area.h, now) && !down[A_Index]
                        down[A_Index] := now, this.Key(A_Index, true), seen := now
                    else if down[A_Index] && now - down[A_Index] > 0.04
                        down[A_Index] := 0, this.Key(A_Index, false)
                }
                if now - seen > END_MS / 1000
                    result := seen - start < 1 ? "nothing" : "ok"
                else if now - start > 300
                    result := "timeout"
                Pause1()
            }
        }
        loop 4
            if down[A_Index]
                this.Key(A_Index, false)
        Note("rhythm game of " Round(seen - start, 1) " s")
        return result
    }
    ; Follows one note per lane. True = press now. It goes by the top edge, because the lower
    ; part of a note runs into the line before the key is due.
    static Due(notes, lane, pieces, line, h, now) {
        n := notes[lane], best := "", speed := n ? n.speed : 0
        for p in pieces {                        ; notes are taller than the line
            if p[2] - p[1] < 0.07 * h
                continue
            if !n || n.done {                    ; the lowest one that was not played yet
                if !n || p[1] < n.top - 0.05 * h || now - n.t > 0.3
                    best := p
            } else if best = "" || Abs(p[1] - n.top - speed * (now - n.t)) < Abs(best[1] - n.top - speed * (now - n.t))
                best := p
        }
        if best = ""
            return false
        if !n || n.done || Abs(best[1] - n.top - speed * (now - n.t)) > 0.15 * h {
            notes[lane] := {top: best[1], t: now, speed: speed, tall: best[2] - best[1], done: false}
            return false
        }
        if now > n.t && best[1] > n.top {
            v := (best[1] - n.top) / (now - n.t), n.speed := speed ? 0.6 * speed + 0.4 * v : v
            n.top := best[1], n.t := now
        }
        if best[2] < line - 0.04 * h
            n.tall := best[2] - best[1]
        if !line || !n.speed || (line - n.top - n.tall / 2) / n.speed > this.LEAD
            return false
        return n.done := true
    }
    static Key(lane, down) {
        SetKeyDelay -1
        if !down || Active()
            Send "{" this.KEYS[lane] (down ? " down}" : " up}")
        SetKeyDelay 20, 20
    }
}
