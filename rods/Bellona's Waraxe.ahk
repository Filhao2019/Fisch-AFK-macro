; Bellona's Waraxe. Every cast hooks two fish with a track each, side by side: the left button moves
; the left bar, the right button the right one. Normal white bars and markers. The fight lasts until
; both fish are gone.
; Both tracks were measured in a video frame. Which button belongs to which bar: FischFlow by Dimasbdev.
RODS["Bellona's Waraxe"] := BellonasWaraxe
class BellonasWaraxe {
    static Skins := [], Flash := "", Credit := ""
    static TRACKS := [[0.0742, 0.8424, 0.4789, 0.8686], [0.5211, 0.8424, 0.9258, 0.8686]]
    static sides := "", size := ""
    static Areas() {
        if this.size != cw "x" ch
            this.sides := [Grab(this.TRACKS[1]), Grab(this.TRACKS[2])], this.size := cw "x" ch
        return this.sides
    }
    static Read(area, &fish, &left, &right, &arrow) {
        for look in BAR_SKINS {
            ReadTrack(area, look, &fish, &left, &right, &arrow)
            if fish != "" && left != "" && right - left > 0.08
                return true
        }
        return false
    }
    static Open() {
        for area in this.Areas() {
            area.Shot()
            if this.Read(area, &fish, &left, &right, &arrow) && fish > left - 0.02 && fish < right + 0.02
                return true
        }
        return false
    }
    static Play() {
        start := seen := Clock(), list := [], areas := this.Areas()
        loop 2
            list.Push({ctl: ReelController(Clamp(0.30 + CONTROL, 0.05, 1)), last: start, seen: 0, width: 0, fish: ""})
        loop {
            if !Active()
                return "abort"
            for i, s in list {
                area := areas[i], area.Shot(), now := area.t
                this.Read(area, &fish, &left, &right, &arrow)
                white := left = "" ? 0 : right - left
                if fish = "" || !s.seen && white < 0.08 {
                    if now - s.seen > 0.08       ; this one is caught or lost
                        i = 1 ? MouseHold2(false) : RightHold(false)
                    continue
                }
                if white > 0.1 && white < 0.95 && (!s.width || Abs(white - s.width) < 0.04)
                    s.width := white, s.ctl.SetWidth(white)
                bar := white > 0.6 * s.width && white ? (left + right) / 2 : arrow != "" ? s.ctl.FromArrow(arrow) : ""
                if now - start < 1.0             ; the input is still locked
                    s.ctl.Reset()
                hold := s.ctl.Step(fish, bar, now - s.last), s.last := s.seen := seen := now
                i = 1 ? MouseHold2(hold) : RightHold(hold)
            }
            if Clock() - seen > END_MS / 1000 {
                MouseHold(false), Note("two fish, " Round(seen - start, 1) " s")
                return seen - start < 1 ? "nothing" : "ok"
            }
            if Clock() - start > 300
                return "timeout"
            while Clock() - now < 0.014
                Pause1()
        }
    }
}
; MouseHold(false) also lets go of the right button; here only the left one is meant.
MouseHold2(down) {
    global heldRight
    was := heldRight, heldRight := false, MouseHold(down), heldRight := was
}
