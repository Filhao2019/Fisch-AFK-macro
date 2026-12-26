; ======================================================================
;  Fisch fishing loop - AutoHotkey v2 - screen reading + simulated input
;  F1 start | F2 pause/resume | F3 reload (stop) | Shift+F3 exit
;  F4 calibration overlay (scan boxes + colour under the cursor)
; ======================================================================
#Requires AutoHotkey v2.0
#SingleInstance Force
SendMode "Event"
SetMouseDelay -1
SetKeyDelay 20, 20
CoordMode "Pixel", "Client"
CoordMode "Mouse", "Client"
CoordMode "ToolTip", "Screen"
DllCall("winmm\timeBeginPeriod", "UInt", 1)      ; makes Sleep 1 really ~1 ms

; ===== CONFIG ==========================================================
; --- Screen ---
global WIN         := "ahk_exe RobloxPlayerBeta.exe"
global AUTO_SIZE   := true          ; true = read the real client size (recommended)
global SCREEN_W    := 1920          ; used only when AUTO_SIZE is false
global SCREEN_H    := 1080
global DPI_SCALE   := 1.00          ; Windows display scaling; 1.00 = 100%

; --- Rod stats (from the rod's info card, bait and enchants included) ---
global CONTROL     := 0.00          ; e.g. 0.15. Bar width = 30% + Control (then measured)

; --- Casting ---
global CAST_MODE    := "Perfect"    ; "Perfect" (watch the power bar) or "Timed"
global CAST_HOLD    := 1000         ; ms to hold in Timed mode, or if no power bar is found
global PERFECT_AT   := 0.98         ; fill to release at; the green cap is the top 3%
global RELEASE_LEAD := 16           ; ms to release early (screen + input delay).
                                    ; Casts end too high / past the top: raise. Too low: lower
global WATCH_SWINGS := 1            ; full swings to watch before releasing
global CAST_MAX     := 8000         ; ms; release whatever happens after this long
global CAST_SETTLE  := 1200         ; ms for the bobber to land

; --- Shaking ---
global SHAKE_MODE  := "Click"       ; "Click" (PixelSearch) or "Nav" (UI navigation)
global SHAKE_GAP   := 120           ; ms between clicks / key presses
global NAV_TOGGLE  := "\"           ; Roblox UI navigation key
global NAV_MOVE    := "{Down}"      ; pressed before Enter to select the button

; --- Reeling controller ---
global REEL_LAG    := 40            ; ms between a click and seeing the bar react
global BAR_ACCEL   := 1.0           ; first guess, track widths / s^2; measured while reeling
global BRAKE       := 0.65          ; share of that acceleration trusted for braking;
                                    ; lower it if the bar overshoots the fish

; --- Timing ---
global STALL_MS    := 15000         ; no progress in a phase for this long = reset
global END_MS      := 700           ; fish marker gone this long = minigame over
global CATCH_PAUSE := 2000          ; wait for the catch animation
global ROD_SLOT    := "1"           ; hotbar key, used to re-equip after a stall

; --- Scan regions as fractions of the client area: left, top, right, bottom ---
global R_SHAKE     := [0.215, 0.071, 0.785, 0.746]
global R_BAR       := [0.3016, 0.8424, 0.6985, 0.8686]
global R_POWER     := [0.25, 0.13, 0.75, 0.90]       ; where the power bar can appear

; --- Colours (RGB) and tolerance 0-255. Some rods use other bar colours ---
global C_SHAKE := 0xFFFFFF, T_SHAKE := 1
global C_FISH  := 0x434B5B, T_FISH  := 4     ; fish marker
; Control bar looks: bar colour, tolerance, colour of the arrow on it, tolerance. The one on
; screen is picked at the start of each fight. Add a line for a rod with another colour;
; keep white last, because snow or sky can look like a white bar.
global BAR_SKINS := [
    [0xFFDE60, 8, 0xB49A42, 14],                 ; yellow, wooden track (measured in game)
    [0xFFFFFF, 20, 0x848587, 5]                  ; standard white (0xEFEEEF while locked)
]
global C_CAP   := 0x60AA4A, T_CAP   := 20    ; power bar: green cap (clear greens also pass)
global C_FILL  := 0xFFFEF3, T_FILL  := 25    ; power bar: white fill
; ===== END CONFIG ======================================================

global running := false, paused := false, held := false
global overlay := [], cw := 0, ch := 0, cx0 := 0, cy0 := 0
OnExit((*) => (MouseHold(false), 0))
Status("Ready - F1 to start")

; ===== HOTKEYS =========================================================
F1:: {
    global running, paused
    if !WinExist(WIN) {
        MsgBox "Roblox is not running."
        return
    }
    if Abs(A_ScreenDPI / 96 - DPI_SCALE) > 0.01
        MsgBox "Windows scaling is " Round(A_ScreenDPI / 0.96) "%, config says "
            . Round(DPI_SCALE * 100) "%. Set both to the same value."
    WinActivate WIN
    paused := false
    if !running {
        running := true
        SetTimer MainLoop, -50
    }
}
F2:: {
    global paused
    if !running
        return
    paused := !paused
    MouseHold(false)
    Status(paused ? "Paused" : "Resuming")
}
F3::Reload
+F3::ExitApp
F4::ToggleOverlay()

; ===== STATE MACHINE ===================================================
; Phases return "ok", "timeout" (stalled) or "abort" (paused / lost focus).
MainLoop() {
    while running {
        if !Active() {
            MouseHold(false)
            Status(paused ? "Paused" : "Waiting for Roblox focus")
            Sleep 100
            continue
        }
        UpdateSize()
        ; If a minigame is already open (after a resume), go straight to it.
        result := "ok"
        if !FishVisible() {
            result := Cast()
            if result = "ok"
                result := Shake()
        }
        if result = "ok"
            result := Reel()
        MouseHold(false)
        if result = "ok" {
            Status("Resetting")
            Nap(CATCH_PAUSE)
        } else if result = "timeout" {
            ; Re-equipping the rod clears a line that is stuck in the water.
            Status("Stalled - resetting")
            PressKeys(ROD_SLOT)
            if Nap(500)
                PressKeys(ROD_SLOT)
            Nap(800)
        }
    }
}

Cast() {
    Status("Casting")
    MoveTo(cw * 0.5, ch * 0.5)
    MouseHold(true)
    done := CAST_MODE = "Perfect" ? WaitPerfect() : Nap(CAST_HOLD)
    MouseHold(false)
    return done && Nap(CAST_SETTLE) ? "ok" : "abort"
}

; Waits for the moment to release a perfect cast. Without a visible power bar it
; ends after CAST_HOLD, like a timed cast. Returns false on pause or lost focus.
WaitPerfect() {
    start := Clock(), giveUp := start + CAST_HOLD / 1000
    meter := PowerBar(), swing := SwingTimer(), lost := 0
    while Clock() - start < CAST_MAX / 1000 {
        if !Active()
            return false
        if !meter.found {
            if !meter.Search() {
                if Clock() > giveUp
                    return true
                Pause1()
                continue
            }
            swing := SwingTimer(), lost := 0
        }
        fill := meter.Read()
        if fill = "" {
            if ++lost >= 6                       ; gone for good: look for it again
                meter.found := false, giveUp := Max(giveUp, Clock() + 0.5)
            continue
        }
        lost := 0, wait := swing.Add(fill, meter.t)
        if wait != "" && wait < 0.02 {           ; due before the next look: time it
            due := meter.t + wait
            while Clock() < due
                if due - Clock() > 0.003
                    DllCall("Sleep", "UInt", 1)
            return true
        }
        Pause1()
    }
    return true
}

Shake() {
    Status("Shaking")
    progress := A_TickCount, lastX := -999, lastY := -999, hits := 0, result := ""
    nav := (SHAKE_MODE = "Nav")
    if nav
        PressKeys(NAV_TOGGLE)
    while result = "" {
        if !Active()
            result := "abort"
        else if FishVisible() {
            if ++hits >= 2                       ; two hits in a row: not a stray pixel
                result := "ok"
            else
                Sleep 15
        } else if A_TickCount - progress > STALL_MS
            result := "timeout"
        else {
            hits := 0
            if nav
                PressKeys(NAV_MOVE "{Enter}")
            else if Find(R_SHAKE, C_SHAKE, T_SHAKE, &x, &y) {
                ClickAt(x, y)
                ; Only a prompt in a new place counts as progress, so a white
                ; object in the scenery cannot hold off the failsafe forever.
                if Abs(x - lastX) + Abs(y - lastY) > 10
                    progress := A_TickCount, lastX := x, lastY := y
            }
            Nap(SHAKE_GAP)
        }
    }
    if nav && WinActive(WIN)
        Send NAV_TOGGLE                          ; leave UI navigation, even if paused
    return result
}

Reel() {
    Status("Reeling")
    width := Clamp(0.30 + CONTROL, 0.05, 1.0)    ; bar width as a share of the track
    ctl := ReelController(width), area := Grab(R_BAR)
    start := Clock(), last := start, lastSeen := start, progress := start
    markFish := -1, markBar := -1, lastWhite := 0, same := 0, lastFish := "", lastBar := start
    locked := true, lockedAt := "", skin := BAR_SKINS[BAR_SKINS.Length], picked := false

    loop {
        if !Active()
            return "abort"
        area.Shot(), now := area.t
        if picked
            ReadTrack(area, skin, &fish, &left, &right, &arrow)
        else
            for look in BAR_SKINS {              ; which bar is this rod using?
                ReadTrack(area, look, &fish, &left, &right, &arrow)
                if left != "" && right - left > 0.08 {
                    if look != skin
                        skin := look, same := 0
                    break
                }
            }

        ; Bar position. A white strip much narrower than the bar is something else (an
        ; outline or an effect). Off the fish the bar is not white: use its arrow.
        bar := "", white := left = "" ? 0 : right - left
        if !picked && fish != "" && white > 0.08 { ; nothing moves yet: measure the width
            same := Abs(white - lastWhite) < 0.008 ? same + 1 : 0, lastWhite := white
            if same = 4
                width := white, ctl.SetWidth(white), picked := true
        }
        if white > width * 0.6
            bar := (left + right) / 2
        else if arrow != ""
            bar := ctl.FromArrow(arrow)

        ; Scenery can have the marker's colour: without a bar, a marker that jumped or
        ; stays alone is not the fish.
        if bar != ""
            lastBar := now
        else if fish != "" && lastFish != "" && (Abs(fish - lastFish) > 0.1 || now - lastBar > 0.6)
            fish := ""

        if fish = "" {
            ; Marker missing but the bar is where it should be: a flicker, keep the
            ; button as it is. Otherwise the minigame is over: release at once, or the
            ; held button starts a stray cast.
            if bar = "" || Abs(bar - ctl.x) > 0.1 || now - lastSeen > 0.08
                MouseHold(false)
            if now - lastSeen > END_MS / 1000
                return "ok"                      ; caught or lost
            Pause1()
            continue
        }
        lastSeen := now, lastFish := fish

        ; Input does nothing for up to 1.2 s. Forget speeds until the bar really moves.
        if locked {
            if lockedAt = "" && picked           ; before that it is still sliding in
                lockedAt := bar
            if now - start > 1.25 || (lockedAt != "" && bar != "" && Abs(bar - lockedAt) > 0.008)
                locked := false
            else
                ctl.Reset()
        }
        MouseHold(ctl.Step(fish, bar, now - last))
        last := now

        ; Long fights are normal, so time out only when nothing on the bar moves.
        if Abs(fish - markFish) > 0.004 || (bar != "" && Abs(bar - markBar) > 0.004) {
            progress := now, markFish := fish
            if bar != ""
                markBar := bar
        } else if now - progress > STALL_MS / 1000
            return "timeout"
        while Clock() - now < 0.014              ; about one decision per game frame
            Pause1()
    }
}

; Reads one row through the middle of the reel track. Results are 0..1 along the
; track, "" when not seen: fish centre, edges of the white bar, arrow centre.
ReadTrack(area, skin, &fish, &left, &right, &arrow) {
    fish := left := right := arrow := ""
    w := area.w, f1 := -1, f2 := -1, l := -1, r := -1, a1 := -1, a2 := -1
    for part in [0.5, 0.3, 0.7] {                ; other rows only if the marker is hidden
        y := Floor(area.h * part), x := 0
        while x < w {
            p := area.Px(x, y)
            if Near(p, C_FISH, T_FISH) {
                if f1 < 0
                    f1 := x
                if x - f1 < w * 0.03
                    f2 := x
            } else if part = 0.5 {
                if Near(p, skin[1], skin[2])
                    l := l < 0 ? x : l, r := x
                else if Near(p, skin[3], skin[4])
                    a1 := a1 < 0 ? x : a1, a2 := x
            }
            x += 2
        }
        if f1 >= 0
            break
    }
    if f1 >= 0
        fish := (f1 + f2) / 2 / w
    if r > l
        left := l / w, right := (r + 1) / w
    if a1 >= 0 && a2 - a1 < w * 0.08             ; wider: several grey things, not one arrow
        arrow := (a1 + a2) / 2 / w
}

; ===== CONTROLLERS (pure maths, no screen or input) =====================
; Reeling. Positions are 0..1 along the track. Holding accelerates the bar right,
; releasing accelerates it left. The controller keeps an estimate of the bar's
; position, speed and acceleration, works out where the bar will be once the clicks
; already sent take effect, and brakes when the stopping distance reaches the fish.
class ReelController {
    __New(width) {
        this.SetWidth(width)
        this.a := BAR_ACCEL, this.lag := REEL_LAG / 1000
        this.t := 0.0, this.duty := 0.5, this.sent := [[0.0, -1]]    ; [time, +1 hold / -1]
        this.Reset()
    }
    SetWidth(width) => this.half := Max(width / 2, 0.03)
    Reset() {
        this.x := "", this.v := 0.0, this.pf := "", this.vf := 0.0
    }
    ; bar is "" when it cannot be seen: the estimate then runs on by itself.
    Step(fish, bar, dt) {
        this.t += dt, dt := Clamp(dt, 0.008, 0.1), lo := Min(this.half, 0.5)
        if this.x = ""
            this.x := bar = "" ? 0.5 : bar, this.pf := fish
        else {
            u := this.InputAt(this.t - this.lag)
            guess := this.x + this.v * dt + 0.5 * u * this.a * dt * dt
            this.v += u * this.a * dt
            miss := bar = "" ? 0 : bar - guess
            if Abs(miss) > 0.05                  ; jumped: start again from what is seen
                this.x := bar, this.v := 0.0
            else {
                this.x := guess + 0.6 * miss, this.v += 0.35 * miss / dt
                if bar != "" && bar > lo + 0.01 && bar < 1 - lo - 0.01
                    this.a := Clamp(this.a + 0.01 * miss * u / dt / dt, 0.4, 5)
            }
            if (this.x <= lo + 0.003 && this.v < 0) || (this.x >= 1 - lo - 0.003 && this.v > 0)
                this.v := 0.0                    ; stopped by the wall
            this.x := Clamp(this.x, lo, 1 - lo)
            this.vf += 0.5 * ((fish - this.pf) / dt - this.vf), this.pf := fish
        }
        ; Run through the inputs that were sent but are not visible yet.
        x := this.x, v := this.v
        for i, s in this.sent {
            from := Max(s[1], this.t - this.lag)
            to := i < this.sent.Length ? this.sent[i + 1][1] : this.t
            if to > from
                d := to - from, x += v * d + 0.5 * s[2] * this.a * d * d, v += s[2] * this.a * d
        }
        ; The bar centre can never get closer to a wall than half its width.
        target := Clamp(fish + this.vf * this.lag, lo, 1 - lo)
        stop := v * Abs(v) / (2 * this.a * BRAKE)
        ; Duty 0..1 (0.5 = hover): solid hold when far off, quick taps when close.
        this.duty += Clamp(0.5 + (target - x - stop) / (0.1 * this.half), 0, 1)
        hold := this.duty >= 1
        if hold
            this.duty -= 1
        this.sent.Push([this.t, hold ? 1 : -1])
        while this.sent.Length > 2 && this.sent[2][1] < this.t - 0.3
            this.sent.RemoveAt(1)
        return hold
    }
    InputAt(t) {
        i := this.sent.Length
        while i > 1 && this.sent[i][1] > t
            i--
        return this.sent[i][2]
    }
    ; The arrow sits just inside the edge the bar is being pushed to (3.3% of the track
    ; from it). Of the two possible centres, take the one closest to the estimate.
    FromArrow(arrow) {
        gap := Max(this.half - 0.033, 0)
        if this.x = ""
            return ""
        return Abs(arrow - gap - this.x) < Abs(arrow + gap - this.x) ? arrow - gap : arrow + gap
    }
}

; Casting. Fed with the power bar's fill (0..1) over time, tells how many seconds
; after the last reading the button must go up, or "" while it is not time yet.
class SwingTimer {
    __New() {
        this.pts := [], this.last := "", this.top := false, this.swings := 0
    }
    Add(fill, t) {
        move := this.last = "" ? 0 : fill - this.last
        if this.last = ""
            this.last := fill
        if fill >= 0.85
            this.top := true
        if this.top && fill <= 0.15              ; been up and back down
            this.top := false, this.swings++
        if move < -0.012                         ; falling
            this.pts := [], this.last := fill
        else if move > 0.004 {                   ; rising; smaller steps are the same frame
            this.pts.Push([t, fill]), this.last := fill
            if this.pts.Length > 8
                this.pts.RemoveAt(1)
        }
        n := this.pts.Length
        if n < 4 || this.swings < WATCH_SWINGS
            return ""
        mt := 0, mf := 0, tt := 0, tf := 0       ; straight line through the last points
        for p in this.pts
            mt += p[1] / n, mf += p[2] / n
        for p in this.pts
            tt += (p[1] - mt) ** 2, tf += (p[1] - mt) * (p[2] - mf)
        speed := tf / tt
        if speed < 0.1
            return ""
        return mt + (PERFECT_AT - mf) / speed - RELEASE_LEAD / 1000 - t
    }
}

; ===== POWER BAR READER ================================================
; A thin upright bar: white fill at the bottom, dark track above it, green cap on
; top. Search() finds it once, Read() then looks only at a narrow strip around it.
class PowerBar {
    found := false, area := "", t := 0
    Search() {
        if !this.area
            this.area := Grab(R_POWER)
        g := this.area, g.Shot(), y := g.h - 1
        while y > 0 {
            x := 0
            while x < g.w {
                if IsFill(g.Px(x, y)) {
                    x1 := x, x2 := x
                    while x1 > 0 && x - x1 < 40 && IsFill(g.Px(x1 - 1, y))
                        x1--
                    while x2 < g.w - 1 && x2 - x < 40 && IsFill(g.Px(x2 + 1, y))
                        x2++
                    if x2 - x1 >= 2 && x2 - x1 < 36 && this.Check(g, (x1 + x2) // 2, y, x2 - x1 + 1)
                        return true
                    x := x2
                }
                x += 3
            }
            y -= 5
        }
        return false
    }
    ; Follows the column up and down from a white spot: white, then dark, then green,
    ; with the proportions of the bar. Scenery and green text do not have that.
    Check(g, x, y, w) {
        top := y, bottom := y
        while bottom < g.h - 1 && IsFill(g.Px(x, bottom + 1))
            bottom++
        while top > 0 && IsFill(g.Px(x, top - 1))
            top--
        cap := top - 1, limit := bottom - 0.6 * ch
        while cap > 0 && cap > limit && IsDark(g.Px(x, cap))
            cap--
        if cap <= 0 || !IsCap(g.Px(x, cap)) || bottom - cap < Max(6 * w, 0.06 * ch)
            return false
        if top - cap < 0.1 * (bottom - cap)      ; no dark track: maybe a white post under a leaf
            return false                         ; (a full bar is found a moment later)
        this.w := w
        this.strip := Grab([(g.x + x - 24) / cw, (g.y + cap - 30) / ch
            , (g.x + x + 24) / cw, (g.y + bottom + 30) / ch])
        dy := g.y - this.strip.y
        this.x := g.x + x - this.strip.x, this.cap := cap + dy, this.bottom := bottom + dy
        return this.found := true
    }
    ; Fill 0..1 (the cap covers the top 3%), or "" when the bar is not there.
    Read() {
        g := this.strip, g.Shot(), this.t := g.t
        x := this.x, y := this.bottom - 3
        if !IsFill(g.Px(x, y))
            for d in [-1, 1, -2, 2, -3, 3]       ; the bar sways a little with the camera
                if IsFill(g.Px(x + d, y)) {
                    x += d
                    break
                }
        if !IsFill(g.Px(x, y))
            return this.FindCap(g, x) ? 0.0 : "" ; empty, or gone
        x1 := x, x2 := x
        while x1 > 1 && x - x1 < this.w && IsFill(g.Px(x1 - 1, y))
            x1--
        while x2 < g.w - 2 && x2 - x < this.w && IsFill(g.Px(x2 + 1, y))
            x2++
        if x2 - x1 < this.w * 1.4                ; else white scenery touches the bar
            x := (x1 + x2) // 2
        this.x := x, top := Max(0, this.cap), b := y ; from the cap down: sparkles or an arm
        while top < y && !(IsFill(g.Px(x, top)) && IsFill(g.Px(x, top + 1)))
            top++                                ; in front of the bar do not cut it short
        while b < g.h - 1 && b < y + 8 && IsFill(g.Px(x, b + 1))
            b++
        if b < y + 8                             ; else white scenery below the bar
            this.bottom := b
        if top > this.cap + 8 && !this.FindCap(g, x)
            return ""
        return Clamp(0.97 * (this.bottom - top + 1) / (this.bottom - this.cap), 0, 1)
    }
    ; Lowest green row near the last known one.
    FindCap(g, x) {
        loop 13 {
            y := this.cap + 7 - A_Index
            if y >= 0 && IsCap(g.Px(x, y)) {
                this.cap := y
                return true
            }
        }
        return false
    }
}
IsFill(p) => Near(p, C_FILL, T_FILL)
IsCap(p) {
    r := p >> 16 & 255, g := p >> 8 & 255, b := p & 255
    return (g > 80 && g > r + 22 && g > b + 22) || Near(p, C_CAP, T_CAP)
}
IsDark(p) => (p >> 16 & 255) < 150 && (p >> 8 & 255) < 150 && (p & 255) < 150 && !IsCap(p)

; ===== INPUT LAYER =====================================================
MouseHold(down) {
    global held
    Critical                                     ; F2/F3 cannot cut in halfway
    if down != held && (!down || Active()) {     ; never press while paused
        held := down
        Click down ? "Down" : "Up"
    }
    Critical "Off"
}
MoveTo(x, y) {
    MouseMove Round(x), Round(y), 0
    MouseMove 1, 1, 0, "R"                       ; Roblox needs a real movement to hover
}
ClickAt(x, y) {
    MoveTo(x, y)
    Sleep 15
    MouseHold(true)
    Sleep 20
    MouseHold(false)
}
PressKeys(keys) {
    if Active()
        Send keys
}
Active() => running && !paused && WinActive(WIN)
; ===== END INPUT LAYER =================================================

; ===== HELPERS =========================================================
Clamp(v, lo, hi) => Max(lo, Min(hi, v))
; True when all three colour channels are within tol.
Near(p, c, tol) => Abs((p >> 16 & 255) - (c >> 16 & 255)) <= tol
    && Abs((p >> 8 & 255) - (c >> 8 & 255)) <= tol && Abs((p & 255) - (c & 255)) <= tol
; Real 1 ms pause; AutoHotkey's own Sleep 1 takes 10-15 ms.
Pause1() {
    DllCall("Sleep", "UInt", 1)
    Sleep -1                                     ; let hotkeys and timers run
}

; Copies a screen area in one go, so everything read from it is from the same frame.
class Grab {
    __New(r) {
        this.x := Round(r[1] * cw), this.y := Round(r[2] * ch)
        this.w := Max(1, Round(r[3] * cw) - this.x), this.h := Max(1, Round(r[4] * ch) - this.y)
        this.t := 0, bi := Buffer(40, 0)
        NumPut("UInt", 40, "Int", this.w, "Int", -this.h, "UShort", 1, "UShort", 32, bi)
        this.dc := DllCall("CreateCompatibleDC", "Ptr", 0, "Ptr")
        this.bmp := DllCall("CreateDIBSection", "Ptr", this.dc, "Ptr", bi, "UInt", 0
            , "Ptr*", &bits := 0, "Ptr", 0, "UInt", 0, "Ptr")
        this.bits := bits, this.old := DllCall("SelectObject", "Ptr", this.dc, "Ptr", this.bmp, "Ptr")
    }
    Shot() {
        scr := DllCall("GetDC", "Ptr", 0, "Ptr")
        DllCall("BitBlt", "Ptr", this.dc, "Int", 0, "Int", 0, "Int", this.w, "Int", this.h
            , "Ptr", scr, "Int", cx0 + this.x, "Int", cy0 + this.y, "UInt", 0x00CC0020)
        DllCall("ReleaseDC", "Ptr", 0, "Ptr", scr)
        this.t := Clock()
    }
    Px(x, y) => NumGet(this.bits + (y * this.w + x) * 4, "UInt") & 0xFFFFFF
    __Delete() {
        DllCall("SelectObject", "Ptr", this.dc, "Ptr", this.old)
        DllCall("DeleteObject", "Ptr", this.bmp), DllCall("DeleteDC", "Ptr", this.dc)
    }
}

; High-resolution clock in seconds.
Clock() {
    static freq := 0
    if !freq
        DllCall("QueryPerformanceFrequency", "Int64*", &freq)
    DllCall("QueryPerformanceCounter", "Int64*", &t := 0)
    return t / freq
}

; Sleep that stops early (returns false) on pause or lost focus.
Nap(ms) {
    end := A_TickCount + ms
    while A_TickCount < end {
        if !Active()
            return false
        Sleep Min(15, Max(1, end - A_TickCount))
    }
    return true
}

UpdateSize() {
    global cw, ch, cx0, cy0
    try WinGetClientPos &cx0, &cy0, &cw, &ch, WIN
    if !AUTO_SIZE
        cw := SCREEN_W, ch := SCREEN_H
}

Find(r, colour, tol, &x := 0, &y := 0, fromRight := false) {
    x1 := Round(r[1] * cw), x2 := Round(r[3] * cw)
    if fromRight
        t := x1, x1 := x2, x2 := t               ; X1 > X2 searches right to left
    try return PixelSearch(&x, &y, x1, Round(r[2] * ch), x2, Round(r[4] * ch), colour, tol)
    return false
}
; A fight is open when the marker and a control bar are both on the track.
FishVisible() {
    area := Grab(R_BAR), area.Shot()
    for look in BAR_SKINS {
        ReadTrack(area, look, &fish, &left, &right, &arrow)
        if fish = ""
            return false
        if left != "" && right - left > 0.08 && fish > left - 0.02 && fish < right + 0.02
            return true
    }
    return false
}

; Tooltip at the left edge, outside both scan regions.
Status(text) {
    static shown := ""
    if text = shown
        return
    shown := text, x := 10, y := 300
    try {
        WinGetClientPos &wx, &wy, , &wh, WIN
        x := wx + 10, y := wy + wh * 0.4
    }
    ToolTip "Fisch: " text "`nF1 start  F2 pause  F3 stop", x, y
}

; Red boxes around the scan regions plus a colour readout (tooltip 2).
ToggleOverlay() {
    global overlay
    if overlay.Length {
        SetTimer Readout, 0
        ToolTip , , , 2
        for g in overlay
            g.Destroy()
        overlay := []
        return
    }
    if !WinExist(WIN)
        return
    WinActivate WIN
    UpdateSize()
    WinGetClientPos &wx, &wy, , , WIN
    for r in [R_SHAKE, R_BAR, R_POWER] {
        x := Round(wx + r[1] * cw) - 3, y := Round(wy + r[2] * ch) - 3
        w := Round((r[3] - r[1]) * cw) + 6, h := Round((r[4] - r[2]) * ch) + 6
        for b in [[x, y, w, 2], [x, y + h - 2, w, 2], [x, y, 2, h], [x + w - 2, y, 2, h]] {
            g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x20 -DPIScale")
            g.BackColor := "Red"
            g.Show("NA x" b[1] " y" b[2] " w" b[3] " h" b[4])
            overlay.Push(g)
        }
    }
    SetTimer Readout, 100
}
Readout() {
    if !WinActive(WIN)
        return
    MouseGetPos &x, &y
    try ToolTip "x " Round(x / cw, 4) "  y " Round(y / ch, 4) "`n" PixelGetColor(x, y), , , 2
}
