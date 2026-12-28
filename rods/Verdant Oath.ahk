; Verdant Oath. The wooden bar breaks at the start and shows a green part in the middle, which grows
; slowly. Only the green counts, and each time the fish touches the wood it costs 20% progress. So the
; script takes the green part for the bar and keeps the fish in its middle.
; Colours: the user's screenshot and four frames of public videos. The green is far greener than the glow
; around the bar. How it is played is the same in DeepFish by Yato.
RODS["Verdant Oath"] := VerdantOath
class VerdantOath extends ReelController {
    static LOOK := {dy: 0}
    Stretch := true, Smallest := 0.05
    __New(width) {
        super.__New(width), this.Reach := Clamp(0.15 + CONTROL / 2, 0.05, 0.4)    ; the wood reaches the wall first
    }
    static IsGreen(p) => (g := p >> 8 & 255) >= 34 && g * 10 >= (p >> 16) * 19 && (p & 255) <= (p >> 16) + 8 && (p & 255) < g / 2
    static IsWood(p) => (r := p >> 16) >= 0x40 && r - (p >> 8 & 255) >= 8 && (p >> 8 & 255) - (p & 255) >= 8 && r <= 0xA0
    static Track(area, &fish, &left, &right, &arrow) {
        left := right := arrow := "", w := area.w, u := ch / 1080, mid := area.h / 2, rows := []
        for y in [-10, -4, 4, 10]
            rows.Push(Round(mid + y * u))
        Has(x, test) {
            hits := 0
            for y in rows
                hits += test(this, area.Px(x, y))
            return hits >= 3
        }
        fish := FindMark(area, [[0x434B5B, 13]], [-27, -23, 23, 27])
        if fish = ""
            fish := FindMark(area, [[0x434B5B, 13]], [-12, -5, 5, 12])
        if fish = ""
            fish := FindMark(area, IsFaint, [-27, -23, 23, 27], , 9 * u)
        span := Widest(w, x => Has(x, this.IsGreen), 22 * u, 10 * u), whole := Widest(w, x => Has(x, this.IsWood), 22 * u, 10 * u)
        Wood(x) => x >= 0 && x < w && Has(x, this.IsWood)
        beside := 0                              ; green scenery shows through the track, but has no wood beside it
        if span
            for d in [8, 14, 20]
                beside += Wood(Round(span[1] - d * u)) || Wood(Round(span[2] + d * u))
        if !beside || whole && whole[2] - whole[1] > 0.15 * w || span[2] - span[1] < 0.08 * w || span[2] - span[1] > 0.7 * w     ; not broken yet
            span := whole
        if span && span[2] - span[1] > 0.08 * w && span[2] - span[1] < 0.8 * w
            left := span[1] / w, right := Min(1, (span[2] + 2) / w)
    }
}
