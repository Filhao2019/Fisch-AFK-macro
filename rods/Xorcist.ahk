; Xorcist. Static builds up in a second bar. A right click spends 25% of it: +8% progress and a
; faster catch. Without enough static a click does nothing, so the script does not have to read
; that bar: it clicks every few seconds. This UI stands 106 pixels higher than others.
; The bar is a black box with a thin white line around it, on a track that goes from black to white. So
; the script looks for its two upright lines with black between them. The marker is a thin flash. Checked against frames of public videos.
RODS["Xorcist"] := Xorcist
class Xorcist extends ReelController {
    static EVERY := 4.0                          ; seconds between two right clicks
    static LOOK := {dy: -106}, ROWS := [-13, -9, -4, 0, 4, 9, 13]
    next := ""
    static Track(area, &fish, &left, &right, &arrow) {
        fish := left := right := arrow := "", w := area.w, u := ch / 1080, mid := area.h / 2, list := Edges(area, this.ROWS, 150, 6)
        wide := barWidth != "" ? barWidth : 0.30 + CONTROL, best := 0
        loop 2 {
            for i, a in list                     ; the widest one: the marker can look like an end
                for j, b in list
                    if b - a > best && Abs((b - a) / w - wide) < 0.09 && this.Black(area, a, b, mid)
                        best := b - a, left := a / w, right := b / w
            if best
                break
            list.InsertAt(1, 0), list.Push(w)    ; at the wall one end is out of the picture
        }
        fish := Flash(area, [-29, -26, -13, -9, -4, 0, 4, 9], 5, 90, , left = "" ? [] : [left, right])
    }
    static Black(area, a, b, mid) {
        dark := 0
        loop 20
            for y in [-8, 8]
                p := area.Px(Round(a + (b - a) * (A_Index - 0.5) / 20), Round(mid + y * ch / 1080)), dark += Lum(p) < 200
        return dark >= 30
    }
    Look(area, now) {
        if this.next = ""
            this.next := now + 1.5               ; not while the input is still locked
        else if now >= this.next
            this.next := now + Xorcist.EVERY, Tap("Right click")
    }
}
; A thin light thing that crosses the bar: lighter than both sides in enough rows. It can be a little
; slanted. Its place as a share of the track, or "".
; not_ is a list of places to leave out, such as the ends of the bar.
Flash(area, rows, need, gain, side := 12, not_ := []) {
    u := ch / 1080, d := Round(side * u), ys := [], x := d + 2, best := 0, sum := 0, n := 0, from := -9, top := 0, at := ""
    for y in rows
        ys.Push(Clamp(Round(area.h / 2 + y * u), 0, area.h - 1))
    while x < area.w - d - 2 {
        hits := 0
        for y in ys {
            p := Max(Lum(area.Px(x - 2, y)), Lum(area.Px(x, y)), Lum(area.Px(x + 2, y)))
            hits += p - Max(Lum(area.Px(x - d, y)), Lum(area.Px(x + d, y))) >= gain
            if A_Index - hits > ys.Length - need
                break
        }
        for bad in not_
            if Abs(x / area.w - bad) < 0.008
                hits := 0
        if hits >= need && hits > top
            top := hits, from := x, sum := x, n := 1
        else if hits = top && hits >= need && x - from <= 16 * u
            sum += x, n++
        x += 2
    }
    return n ? sum / n / area.w : ""
}
