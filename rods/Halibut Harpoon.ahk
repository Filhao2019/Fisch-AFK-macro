; Halibut Harpoon. A "!" above the track shows where the next harpoons land. They count if the fish
; and that place are both in the bar, so the bar covers both when they fit; the fish goes first.
; Colours: samples in FischMacro by NoOnesZ (MIT licence) and the wiki picture. Place and colour of the "!": the same source.
RODS["Halibut Harpoon"] := HalibutHarpoon
class HalibutHarpoon extends ReelController {
    static LOOK := {dy: 0, bar: [[0x51469D, 17], [0x483D93, 12]], rows: [-10, -7, 7, 9]
        , fish: p => Max(p >> 16, p >> 8 & 255, p & 255) <= 0x38, marks: [-9, -4, 3, 9], side: 10}
    sky := "", place := "", seen := 0.0
    Look(area, now) {
        if !this.sky
            this.sky := Grab([0.2969, 0.8555 + (barDy - 87) / 1080, 0.7031, 0.8555 + (barDy - 30) / 1080])
        this.sky.Shot()
        if (at := this.Mark(this.sky)) != ""
            this.place := at, this.seen := now
        else if now - this.seen > 0.25           ; the "!" goes just before the harpoons land
            this.place := ""
    }
    ; A round indigo badge, 16 to 60 pixels wide.
    Mark(area) {
        u := ch / 1080, x := 0, from := -1, to := -1, sum := 0, most := 0, at := ""
        while x < area.w + 9 {
            hits := 0, y := 0
            while x < area.w && y < area.h {
                p := area.Px(x, y), r := p >> 16, g := p >> 8 & 255, b := p & 255
                hits += ownGame.Length ? OneOf(p, ownGame) : b >= 105 && g <= 95 && r <= 85 && b - g >= 48 && b - r >= 62
                y += 4
            }
            if hits >= 2 {
                if from < 0
                    from := x, sum := 0
                to := x, sum += hits
            } else if from >= 0 && x - to > 6 {
                if to - from >= 12 * u && to - from <= 62 * u && sum > most
                    most := sum, at := (from + to) / 2 / area.w
                from := -1
            }
            x += 3
        }
        return at
    }
    Aim(fish, lo) => this.place = "" ? fish : this.Best(fish, lo, [[this.place, 0.9]], [])
}
