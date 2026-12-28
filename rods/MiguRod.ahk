; MiguRod. Up to 3 "!" marks show up on the track. About 1.6 s later a slash comes down on each:
; it cuts the bar if the bar is there, and gives +4% progress if not. The bar stays on the fish
; and leaves the marks that are due, if there is room. Shift counterattacks are not played.
RODS["MiguRod"] := MiguRod
class MiguRod extends ReelController {
    static WARN := 0.8                           ; seconds after a mark shows up until it matters
    ; Bread bar without arrows and a pale marker, from the picture on fischipedia.org.
    ; The other three are from the user's screenshot.
    static Skins := [[0xEAA96C, 8, 0, -1, 0xFDD7C5, 5], [0xE0A66F, 14, 0, -1, 0xF9D4C7, 16], [0xE9B681, 14, 0, -1, 0xF9D4C7, 16], [0xD1935B, 14, 0, -1, 0xF9D4C7, 16]]
    Stretch := true
    marks := []                                  ; [position, first seen, last seen]
    Look(area, now) {
        y := area.h // 2, x := 0, from := -1
        while x <= area.w {                      ; both outlines of a mark are dark red
            p := x < area.w ? area.Px(x, y) : 0
            if ownGame.Length ? OneOf(p, ownGame) : (p >> 16) >= 0x28 && (p >> 16) <= 0x78 && (p >> 8 & 255) < 0x28 && (p & 255) < 0x28 {
                if from < 0
                    from := x
                to := x
            } else if from >= 0 && x - from > area.w * 0.045
                this.Mark((from + to) / 2 / area.w, now), from := -1
            x += 2
        }
        if from >= 0
            this.Mark((from + to) / 2 / area.w, now)
        i := this.marks.Length
        while i > 0 {
            if now - this.marks[i][3] > 0.4      ; hard to see for a moment while they flash
                this.marks.RemoveAt(i)
            i--
        }
        this.now := now
    }
    Mark(at, now) {
        for m in this.marks
            if Abs(m[1] - at) < 0.02 {
                m[3] := now
                return
            }
        this.marks.Push([at, now, now])
    }
    Aim(fish, lo) {
        due := []
        for m in this.marks
            if this.now - m[2] > MiguRod.WARN
                due.Push([m[1], 1])
        return due.Length ? this.Best(fish, lo, [], due) : fish
    }
}
