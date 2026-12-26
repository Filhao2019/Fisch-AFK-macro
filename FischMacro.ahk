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
global CONTROL     := 0.00          ; e.g. 0.15. Bar width = 30% + Control
global RESILIENCE  := 0.10          ; as a fraction: 10% = 0.10

; --- Casting ---
global CAST_HOLD   := 1000          ; ms to hold left click; tune for a full bar
global CAST_SETTLE := 1200          ; ms for the bobber to land

; --- Shaking ---
global SHAKE_MODE  := "Click"       ; "Click" (PixelSearch) or "Nav" (UI navigation)
global SHAKE_GAP   := 120           ; ms between clicks / key presses
global NAV_TOGGLE  := "\"           ; Roblox UI navigation key
global NAV_MOVE    := "{Down}"      ; pressed before Enter to select the button

; --- Reeling controller ---
global KP          := 1.2           ; correction strength; lower if it jitters
global BRAKE       := 0.25          ; seconds of momentum to cancel; raise if it overshoots
global FISH_LEAD   := 0.15          ; seconds to predict the fish ahead

; --- Timing ---
global STALL_MS    := 15000         ; no progress in a phase for this long = reset
global END_MS      := 700           ; fish marker gone this long = minigame over
global CATCH_PAUSE := 2000          ; wait for the catch animation
global ROD_SLOT    := "1"           ; hotbar key, used to re-equip after a stall

; --- Scan regions as fractions of the client area: left, top, right, bottom ---
global R_SHAKE     := [0.215, 0.071, 0.785, 0.746]
global R_BAR       := [0.3016, 0.8424, 0.6985, 0.8686]

; --- Colours (RGB) and tolerance 0-255. Some rods use other bar colours ---
global C_SHAKE := 0xFFFFFF, T_SHAKE := 1
global C_FISH  := 0x434B5B, T_FISH  := 3     ; fish marker
global C_BAR   := 0xFFFFFF, T_BAR   := 15    ; control bar while on the fish
global C_ARROW := 0x848587, T_ARROW := 2     ; arrow shown while off the fish
; ===== END CONFIG ======================================================

global running := false, paused := false, held := false
global overlay := [], cw := 0, ch := 0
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
    done := Nap(CAST_HOLD)
    MouseHold(false)
    return done && Nap(CAST_SETTLE) ? "ok" : "abort"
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
    x1 := R_BAR[1] * cw, trackW := (R_BAR[3] - R_BAR[1]) * cw
    expected := Clamp(0.30 + CONTROL, 0.05, 1.0) ; bar width as a share of the track
    barFrac := expected, samples := 0
    ctl := ReelController(barFrac, RESILIENCE)
    now := Clock(), last := now, lastSeen := now, progress := now
    markFish := -1, markBar := -1, side := 0

    loop {
        if !Active()
            return "abort"
        now := Clock()
        if !Find(R_BAR, C_FISH, T_FISH, &fx) {
            if now - lastSeen > 0.06
                MouseHold(false)                 ; do not start a stray cast
            if now - lastSeen > END_MS / 1000
                return "ok"                      ; marker gone: caught or lost
            Sleep 5
            continue
        }
        lastSeen := now
        fish := (fx - x1) / trackW, bar := ""

        ; Both edges are read every tick. A white strip much narrower than the bar
        ; is something else (an outline or an effect) and is ignored.
        white := 0
        if Find(R_BAR, C_BAR, T_BAR, &left) && Find(R_BAR, C_BAR, T_BAR, &right, , true)
            white := (right - left) / trackW
        if white > expected * 0.6 {
            if samples < 5 && white < expected * 1.5
                samples++, barFrac := white, ctl.SetWidth(white)
            bar := ((left + right) / 2 - x1) / trackW
            side := fish >= bar ? 1 : -1
            hold := ctl.Step(fish, bar, now - last, bar, "bar")
        } else {
            ; Bar is off the fish, so it is no longer white. The arrow moves with
            ; the bar: use it for direction and speed, so the bar brakes before it
            ; reaches the fish. Being off the fish means at least half a bar away.
            if Find(R_BAR, C_ARROW, T_ARROW, &ax) {
                arrow := (ax - x1) / trackW, side := fish >= arrow ? 1 : -1
                gap := Max(barFrac / 2, Abs(fish - arrow))
                hold := ctl.Step(fish, fish - side * gap, now - last, arrow, "arrow")
            } else {
                ctl.Reset()
                hold := side >= 0                ; nothing visible: last known side
            }
        }
        MouseHold(hold)
        last := now

        ; Long fights are normal, so time out only when nothing on the bar moves.
        if Abs(fish - markFish) > 0.004 || (bar != "" && Abs(bar - markBar) > 0.004) {
            progress := now, markFish := fish
            if bar != ""
                markBar := bar
        } else if now - progress > STALL_MS / 1000
            return "timeout"
        Sleep 1
    }
}

; ===== CONTROLLER (pure maths, positions are 0..1 along the track) ======
; Holding pushes the bar right, releasing lets it fall left. The wanted push is
; a duty from 0 to 1 (0.5 = hover); an accumulator turns it into hold/release,
; which gives a solid hold for big errors and quick taps for small ones.
class ReelController {
    __New(width, resilience) {
        this.SetWidth(width)
        ; A fish move lasts at least about 1.3 x Resilience seconds, so jumpy
        ; fish must not be predicted far ahead.
        this.lead := Min(FISH_LEAD, 0.33 * Clamp(resilience, 0.1, 1.5))
        this.acc := 0.0
        this.Reset()
    }
    SetWidth(width) => this.half := Max(width / 2, 0.03)
    Reset() {
        this.pf := "", this.pb := "", this.vf := 0.0, this.vb := 0.0, this.src := ""
    }
    ; speedPos is the point the bar speed is measured from; source names it, so
    ; that switching between bar and arrow does not look like a sudden jump.
    Step(fish, bar, dt, speedPos, source) {
        if this.pf != "" && dt > 0.001 {         ; smoothed speeds, track widths / s
            this.vf += 0.5 * ((fish - this.pf) / dt - this.vf)
            if source = this.src
                this.vb += 0.5 * ((speedPos - this.pb) / dt - this.vb)
        }
        this.pf := fish, this.pb := speedPos, this.src := source
        ; The bar centre can never get closer to a wall than half its width.
        lo := Min(this.half, 0.5)
        target := Clamp(fish + this.vf * this.lead, lo, 1 - lo)
        err := (target - bar - this.vb * BRAKE) / this.half
        this.acc += Clamp(0.5 + KP * err, 0, 1)
        if this.acc >= 1 {
            this.acc -= 1
            return true
        }
        return false
    }
}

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
    global cw, ch
    if AUTO_SIZE {
        try WinGetClientPos , , &cw, &ch, WIN
    } else
        cw := SCREEN_W, ch := SCREEN_H
}

Find(r, colour, tol, &x := 0, &y := 0, fromRight := false) {
    x1 := Round(r[1] * cw), x2 := Round(r[3] * cw)
    if fromRight
        t := x1, x1 := x2, x2 := t               ; X1 > X2 searches right to left
    try return PixelSearch(&x, &y, x1, Round(r[2] * ch), x2, Round(r[4] * ch), colour, tol)
    return false
}
FishVisible() => Find(R_BAR, C_FISH, T_FISH)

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
    for r in [R_SHAKE, R_BAR] {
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
