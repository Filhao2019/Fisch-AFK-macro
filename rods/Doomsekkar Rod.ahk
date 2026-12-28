; Doomsekkar Rod. The rod plants bombs on the track and the fish sets them off by itself, so there
; is nothing to do but to keep the bar on the fish. The bar is violet, and dark grey while the fish is
; outside it. The marker is a thin dark twig with a green tip above the track. Checked against frames of public videos.
RODS["Doomsekkar Rod"] := DoomsekkarRod
class DoomsekkarRod extends ReelController {
    static LOOK := {dy: 0, also: []}
    static Track(area, &fish, &left, &right, &arrow) {
        fish := left := right := arrow := "", w := area.w, u := ch / 1080, mid := area.h / 2, Row(y) => Round(mid + y * u)
        a := Row(-5), b := Row(0), c := Row(5), d := Row(10), y1 := Row(-20), y2 := Row(-6)
        IsBar(p) => (n := p & 255) >= 0x42 && n - (p >> 8 & 255) >= 0x18 && (p >> 16) <= 0xB4 && (p >> 16) >= 0x30
        On(x) => IsBar(area.Px(x, a)) + IsBar(area.Px(x, b)) + IsBar(area.Px(x, c)) + IsBar(area.Px(x, d)) >= 3
        Off(x) {                                 ; the violet upper edge of the track is hidden by the bar
            if Lum(area.Px(x, b)) > 150
                return false
            y := y1
            while y <= y2 {
                p := area.Px(x, y)
                if (p & 255) >= 0x50 && (p & 255) - (p >> 8 & 255) >= 0x2A
                    return false
                y += 1
            }
            return true
        }
        span := Widest(w, On, 50 * u, 10 * u)
        if !span || span[2] - span[1] < 0.15 * w
            span := Widest(w, Off, 60 * u, 10 * u)
        if span && span[2] - span[1] > 0.12 * w
            left := span[1] / w, right := Min(1, (span[2] + 2) / w)
        fish := this.Twig(area, Row, u)
        if fish = ""                            ; only the dark line, in the colours of the user's screenshot
            fish := FindMark(area, [[0x0C080F, 6], [0x110C16, 6]], [-9, -4, 4, 9], , 9 * u)
    }
    static Twig(area, Row, u) {
        x := 12, best := 36, at := "", d := Round(10 * u), ys := [Row(-25), Row(-22), Row(-19), Row(-16)], under := [Row(-11), Row(-10), Row(-5)]
        while x < area.w - 12 {
            green := 0
            for y in ys
                p := area.Px(x, y), g := p >> 8 & 255, green += g >= 0x6E && g - (p & 255) >= 10 && g - (p >> 16) >= 14
            for dx in [-13, 13]                  ; bombs are green too, but wide
                for y in ys
                    p := area.Px(Clamp(Round(x + dx * u), 0, area.w - 1), y), g := p >> 8 & 255, green -= 4 * (g >= 0x50 && g - (p & 255) >= 22 && g - (p >> 16) >= 10)
            if green > 0 {
                deep := 0
                for y in under
                    deep := Max(deep, Min(Lum(area.Px(x - d, y)), Lum(area.Px(x + d, y))) - Lum(area.Px(x, y)))
                if deep > best
                    best := deep, at := x / area.w
            }
            x += 1
        }
        return at
    }
}
