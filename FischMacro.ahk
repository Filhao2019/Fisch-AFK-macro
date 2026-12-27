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

; --- Rod ---
global ROD         := "Lemonade Serenade"   ; plays this rod's own minigame. Needs the file with that
                                    ; name in the rods folder; "" = normal reeling
; From the rod's info card, bait and enchants included:
global CONTROL     := 0.00          ; e.g. 0.15. Bar width = 30% + Control (then measured)

; --- Casting ---
global CAST_MODE    := "Instant"    ; "Instant" (let go as soon as the power bar shows up),
                                    ; "Perfect" (wait for the green zone) or "Timed"
global CAST_HOLD    := 1000         ; ms to hold in Timed mode, or if no power bar is found
global RELEASE_LEAD := 85           ; ms from letting go to the game reacting; only the first guess
global AUTO_LEAD    := true         ; measure that delay after every cast and remember it (any ping)
global WATCH_SWINGS := 1            ; full swings to watch before releasing
global CAST_MAX     := 10000        ; ms; release whatever happens after this long
global CAST_SETTLE  := 1200         ; ms for the bobber to land

; --- Shaking ---
global SHAKE_MODE  := "Click"       ; "Click" (PixelSearch) or "Nav" (UI navigation)
global SHAKE_CLICKS := 15           ; clicks per cast at most; after that it only waits for the fish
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
global SHAKE_MAX   := 40000         ; ms from the bobber landing to the reel bar, at most
global MAX_RESETS  := 5             ; resets in a row without a fight = stop with a message
global END_MS      := 700           ; fish marker gone this long = minigame over
global CATCH_PAUSE := 2000          ; wait for the catch animation, at most. The script tries shorter
                                    ; waits and goes back one step when a cast does not start
global ROD_SLOT    := "1"           ; hotbar key, used to re-equip after a stall

; --- Log file (FischMacro.log next to the script: states, resets, learned delay) ---
global LOG_ON      := true
global LOG_MAX_KB  := 512           ; then it becomes FischMacro.old.log and a new one starts

; --- Scan regions as fractions of the client area: left, top, right, bottom ---
global R_SHAKE     := [0.215, 0.071, 0.785, 0.746]
global R_BAR       := [0.3016, 0.8424, 0.6985, 0.8686]
global R_POWER     := [0.25, 0.13, 0.75, 0.90]       ; where the power bar can appear

; --- Colours (RGB) and tolerance 0-255. Some rods use other bar colours ---
global C_SHAKE := 0xFFFFFF, T_SHAKE := 1
global C_FISH  := 0x434B5B, T_FISH  := 4     ; fish marker
; Control bar looks: bar colour, tolerance, colour of the arrow on it, tolerance. The one on
; screen is picked at the start of each fight. Add a line for a rod with another colour;
; keep white last, because snow or sky can look like a white bar. A fifth and sixth value
; are the colour and tolerance of the fish marker, if the rod changes that too.
global BAR_SKINS := [
    [0xFFDE60, 8, 0xB49A42, 14],                 ; yellow, wooden track (measured in game)
    [0xFFFFFF, 20, 0x848587, 5]                  ; standard white (0xEFEEEF while locked)
]
global C_CAP   := 0x5CA053, T_CAP   := 30    ; power bar: green of the perfect zone
global C_FILL  := 0xDFE9D5, T_FILL  := 32    ; power bar: white fill. It is shaded from grey to
                                    ; 0xFFFEF3; 32 covers the bright part, more adds scenery
; ===== END CONFIG ======================================================

; ===== RODS ============================================================
; Each file adds one class to RODS. Files that are not there are skipped (*i), so only the
; one for your rod has to be downloaded. A new rod needs its file and a line here.
global RODS := Map()
#Include "*i %A_LineFile%\..\rods\Lemonade Serenade.ahk"
#Include "*i %A_LineFile%\..\rods\Pinion's Aria.ahk"
#Include "*i %A_LineFile%\..\rods\Tranquility Rod.ahk"
#Include "*i %A_LineFile%\..\rods\Dreambreaker.ahk"
#Include "*i %A_LineFile%\..\rods\Requiem.ahk"
#Include "*i %A_LineFile%\..\rods\MiguRod.ahk"
global rodPlay := RODS.Has(ROD) ? RODS[ROD] : ReelController
BAR_SKINS.InsertAt(1, rodPlay.Skins*)

global running := false, paused := false, held := false
global before := "", mouseLocked := false        ; screen before the cast; shift lock or first person
global skinSeen := BAR_SKINS[1]                  ; look of the reel bar that was seen last
global fails := 0, barSeen := false              ; resets in a row, power bar moved on the last cast
global catchPause := CATCH_PAUSE, pauseOk := CATCH_PAUSE     ; wait to use next, shortest that worked
global SAVE_FILE := A_ScriptDir "\FischMacro.ini"     ; keeps the learned delay for the next start
global fillNow := C_FILL, capNow := C_CAP        ; the power bar's colours in the light of the moment
global delay := DelayLearner(RELEASE_LEAD / 1000), releaseLead := delay.value
if AUTO_LEAD
    try releaseLead := delay.value := Clamp(Number(IniRead(SAVE_FILE, "Learned", "DelayMs")), 5, 1000) / 1000
global waited := false                           ; the cast now running follows a catch
global overlay := [], cw := 0, ch := 0, cx0 := 0, cy0 := 0
OnExit((*) => (MouseHold(false), 0))
Status("Ready - F1 to start. Rod: " (RODS.Has(ROD) ? ROD rodPlay.Credit : "normal reeling"))

; ===== HOTKEYS =========================================================
F1:: {
    global running, paused, fails, mouseLocked
    if !WinExist(WIN) {
        MsgBox "Roblox is not running."
        return
    }
    if ROD != "" && !RODS.Has(ROD)
        MsgBox "There is no rods\" ROD ".ahk next to the script, so the rod's own minigame is not "
            . "played. Download that file, or set ROD to `"`" for normal reeling."
    if Abs(A_ScreenDPI / 96 - DPI_SCALE) > 0.01
        MsgBox "Windows scaling is " Round(A_ScreenDPI / 0.96) "%, config says "
            . Round(DPI_SCALE * 100) "%. Set both to the same value."
    WinActivate WIN
    paused := false
    if !running {
        running := true, fails := 0, mouseLocked := false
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
    global fails, waited
    while running {
        if !Active() {
            MouseHold(false)
            Status(paused ? "Paused" : "Waiting for Roblox focus")
            Sleep 100
            continue
        }
        UpdateSize()
        ; If a minigame is already open (after a resume), go straight to it.
        result := FishVisible() ? "ok" : Cast()
        if result = "ok" && !LearnPause()
            result := Cast()
        deadline := A_TickCount + SHAKE_MAX
        while result = "ok" {
            result := Shake(deadline)
            if result = "ok"
                result := Reel()
            if result = "ok"
                break
            if result = "nothing"                ; scenery that looked like a fight: go on
                result := "ok"
        }
        MouseHold(false)
        if result = "ok" {
            fails := 0
            Status("Resetting")
            waited := true, Nap(catchPause)
        } else if result = "timeout"
            ResetRod()
    }
}

; After a catch the game ignores the button for a moment. Shortens the wait step by step
; while the power bar still shows up. Returns false if the cast came too early.
LearnPause() {
    global catchPause, pauseOk, waited
    static settled := false
    if !waited || settled || CAST_MODE = "Timed"
        return true
    waited := false
    if barSeen {
        pauseOk := catchPause
        catchPause := Max(600, catchPause - 200)
        return true
    }
    if catchPause = pauseOk                      ; this wait has worked before: another reason
        return true
    settled := true, catchPause := pauseOk
    Note("wait after a catch: " catchPause " ms")
    return false
}

; Back to a known state: button up, rod in hand, no line in the water. The rod key takes
; the rod out or puts it away, so the last cast decides: a moving power bar means the rod
; was in hand (away and out again clears the line), no bar means it was not (once).
ResetRod() {
    global fails, held, running
    held := true, MouseHold(false)               ; send "up" even if the script thinks it is up
    if ++fails > MAX_RESETS {
        running := false
        why := barSeen ? "The power bar was seen, but no fight. Check that the line lands in open water. Otherwise the reel bar may have other colours (see BAR_SKINS)."
            : "No power bar was seen. Check for an open menu or a disconnect, and that the rod is in slot " ROD_SLOT "."
        Status("STOPPED after " MAX_RESETS " resets in a row")
        Note(why)
        Alert("Stopped after " MAX_RESETS " resets in a row without a fight.`n`n" why "`n`nF1 starts again.")
        return
    }
    Status("Stalled - reset " fails " of " MAX_RESETS)
    twice := CAST_MODE != "Timed" ? barSeen : fails & 1     ; Timed mode does not look: try both
    PressKeys(ROD_SLOT)
    if twice && Nap(500)
        PressKeys(ROD_SLOT)
    Nap(800)
}

Cast() {
    global before
    Status("Casting")
    MouseGetPos &mx, &my
    if Abs(mx - cw * 0.5) + Abs(my - ch * 0.5) > 6   ; with a locked mouse every move turns the camera
        MoveTo(cw * 0.5, ch * 0.5)
    before := Grab(R_SHAKE), before.Shot()       ; what is white now is scenery, not a prompt
    meter := PowerBar()
    if CAST_MODE != "Timed"
        meter.NoteScenery()
    MouseHold(true)
    done := CAST_MODE = "Timed" ? Nap(CAST_HOLD) : WaitPowerBar(meter)
    MouseHold(false)
    end := A_TickCount + CAST_SETTLE
    while done && A_TickCount < end && !FishVisible()    ; the fish can bite before that
        done := Nap(15)
    return done ? "ok" : "abort"
}

; Waits for the power bar (Instant) or for the moment of a perfect cast. Without a visible power bar it
; ends after CAST_HOLD, like a timed cast. Returns false on pause or lost focus.
WaitPowerBar(meter) {
    global barSeen := false
    start := Clock(), giveUp := start + Max(CAST_HOLD / 1000, 1.6) + releaseLead
    swing := SwingTimer(), lost := 0, first := ""
    while Clock() - start < CAST_MAX / 1000 {
        if !Active()
            return false
        if !meter.found {
            if !meter.Search() {
                if Clock() > giveUp {
                    meter.NextShade(true)
                    return true
                }
                if Clock() - start > 0.8 + releaseLead
                    meter.NextShade()            ; still nothing: maybe the light changed
                Pause1()
                continue
            }
            swing := SwingTimer(), lost := 0, first := "", foundAt := Clock()
        }
        fill := meter.Read()
        if CAST_MODE = "Instant" {               ; the real bar moves, scenery does not
            if fill != "" {
                if first = "" || Abs(fill - prev) > 0.15
                    first := fill, steps := 0
                else if fill != prev
                    steps++
                prev := fill
                if steps >= 2 && Abs(fill - first) > 0.04 {
                    barSeen := true
                    return true                  ; Cast() lets go of the button
                }
            }
            if Clock() - foundAt > 0.3 {
                meter.Ignore()
                continue
            }
        }
        if fill = "" {
            if ++lost >= 6                       ; gone for good: look for it again
                meter.found := false, giveUp := Max(giveUp, Clock() + 0.5)
            continue
        }
        lost := 0, wait := swing.Add(fill, meter.t)
        barSeen := barSeen || swing.tops.Length > 0
        if wait != "" && wait < 0.02 {           ; due before the next look: time it
            due := meter.t + wait
            while Clock() < due
                if due - Clock() > 0.003
                    DllCall("Sleep", "UInt", 1)
            MouseHold(false)
            if AUTO_LEAD
                MeasureLead(meter, swing)
            return true
        }
        Pause1()
    }
    return true
}

; Watches the power bar after the release until the game reacts: the bar flashes green,
; stops moving or disappears. The time that took is the delay (ping, input and screen
; together) and corrects the lead for the next casts. Unclear: nothing is learned.
MeasureLead(meter, swing) {
    global releaseLead
    static saved := 0
    start := Clock(), last := swing.last, moved := start, oddAt := 0, seen := ""
    while seen = "" && Clock() - start < 1.2 && Active() {
        fill := meter.Read()
        green := fill != "" && fill < 0.02 && last > 0.2   ; down to the bottom in one step
        if green || fill = "" {
            oddAt := oddAt ? oddAt : meter.t
            if meter.t - oddAt > 0.05 {          ; not just one bad frame
                if !green && oddAt - moved > 0.06
                    return                       ; it stood still before that: unclear
                seen := oddAt - 0.008            ; half a frame: it changed between two looks
            }
        } else {
            oddAt := 0
            if fill != last
                last := fill, moved := meter.t
            else if fill > 0.1 && meter.t - moved > swing.StillAt(fill) + 0.08
                seen := moved + 0.008            ; it never stood still that long here before
        }
        Pause1()
    }
    if seen = ""
        return
    releaseLead := delay.Add(Max(seen - start, 0.005))
    Note("delay " Round((seen - start) * 1000) " ms, now using " Round(releaseLead * 1000))
    if delay.seen.Length >= 3 && Abs(releaseLead - saved) > 0.01 {
        saved := releaseLead
        try IniWrite(Round(releaseLead * 1000), SAVE_FILE, "Learned", "DelayMs")
    }
}

; Clicks the prompts until the reel bar shows up. That is checked first and between all
; clicks. White things in the scenery get clicked too, so the time is limited twice: no
; prompt in a new place for STALL_MS, or no fight before the deadline.
Shake(deadline) {
    Status("Shaking")
    progress := A_TickCount, hits := 0, result := "", spots := [], fromBottom := false
    clicks := 0, began := A_TickCount, told := false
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
        } else if A_TickCount > deadline || A_TickCount - progress > STALL_MS {
            Note("no fight after " spots.Length " places clicked. Reel track: " TrackLook())
            result := "timeout"
        } else {
            hits := 0
            if !told && A_TickCount - began > 5000
                told := true, Note("still no fight, " clicks " clicks. Reel track: " TrackLook())
            if nav
                PressKeys(NAV_MOVE "{Enter}")
            else if !mouseLocked && clicks < SHAKE_CLICKS && FindPrompt(spots, fromBottom, &x, &y)
                && IsPrompt(spots, x, y) {
                clicks++, ClickAt(x, y)
                if NewSpot(spots, x, y)
                    progress := A_TickCount
                fromBottom := !fromBottom        ; so nothing at one end can hide the prompt
            }
            next := A_TickCount + SHAKE_GAP
            while A_TickCount < next && Active() && !FishVisible()
                Sleep 10
        }
    }
    if nav && WinActive(WIN)
        Send NAV_TOGGLE                          ; leave UI navigation, even if paused
    return result
}
; A prompt was not there before the cast and stands still. Anything else that is white is
; scenery and is left alone for the rest of this cast.
IsPrompt(spots, x, y) {
    old := White(before, x - before.x, y - before.y, 8)
    if !old {
        Sleep 60
        now := Grab([(x - 4) / cw, (y - 4) / ch, (x + 5) / cw, (y + 5) / ch]), now.Shot()
        if White(now, x - now.x, y - now.y, 1)
            return true
    }
    spots.Push([x, y, old ? 1000 : 1, A_TickCount])
    return false
}
White(area, x, y, reach) {
    loop 2 * reach + 1 {
        py := y - reach - 1 + A_Index
        loop 2 * reach + 1 {
            px := x - reach - 1 + A_Index
            if px >= 0 && py >= 0 && px < area.w && py < area.h && Near(area.Px(px, py), C_SHAKE, T_SHAKE)
                return true
        }
    }
    return false
}
; Remembers a clicked place: [x, y, clicks, time]. Returns true if it is a new one.
NewSpot(spots, x, y) {
    for s in spots
        if Abs(x - s[1]) <= 24 && Abs(y - s[2]) <= 24 {
            s[3]++, s[4] := A_TickCount
            return false
        }
    spots.Push([x, y, 1, A_TickCount])
    if spots.Length > 40
        spots.RemoveAt(1)
    return true
}
; Finds something white, but not where a click has just been: a prompt needs a moment to
; react, and a place that did not react to 3 clicks is scenery, left alone for a while.
FindPrompt(spots, fromBottom, &x, &y) {
    skip := [], calls := 0
    for s in spots
        if A_TickCount - s[4] < (s[3] < 3 ? 300 : 1500 * s[3])
            skip.Push(s)
    return Look(Round(R_SHAKE[1] * cw), Round(R_SHAKE[2] * ch), Round(R_SHAKE[3] * cw), Round(R_SHAKE[4] * ch), &x, &y)

    Look(x1, y1, x2, y2, &x, &y) {
        if x1 > x2 || y1 > y2 || ++calls > 40
            return false
        try found := PixelSearch(&x, &y, x1, fromBottom ? y2 : y1, x2, fromBottom ? y1 : y2, C_SHAKE, T_SHAKE)
        catch
            return false
        if !found
            return false
        for s in skip
            if Abs(x - s[1]) <= 24 && Abs(y - s[2]) <= 24 {
                ; Go on beside that place, then past it.
                a := fromBottom ? Max(y1, s[2] - 24) : y, b := fromBottom ? y : Min(y2, s[2] + 24)
                return Look(x1, a, s[1] - 25, b, &x, &y) || Look(s[1] + 25, a, x2, b, &x, &y)
                    || (fromBottom ? Look(x1, y1, x2, a - 1, &x, &y) : Look(x1, b + 1, x2, y2, &x, &y))
            }
        return true
    }
}

; Returns "nothing" if marker and bar were gone at once: that was not a fight.
Reel() {
    Status("Reeling")
    if HasMethod(rodPlay, "Play")                ; not a bar at all
        return rodPlay.Play()
    static lastWidth := Clamp(0.30 + CONTROL, 0.05, 1.0)     ; as a share of the track
    width := lastWidth
    ctl := rodPlay(width), area := Grab(R_BAR), odd := 0
    start := Clock(), last := start, lastSeen := start, progress := start
    markFish := -1, markBar := -1, lastWhite := 0, same := 0, lastFish := "", lastBar := start
    locked := true, lockedAt := "", skin := skinSeen, picked := false

    loop {
        if !Active()
            return "abort"
        area.Shot(), now := area.t
        if picked
            ReadTrack(area, skin, &fish, &left, &right, &arrow)
        else {
            wide := false
            for look in BAR_SKINS {              ; which bar is this rod using?
                ReadTrack(area, look, &fish, &left, &right, &arrow)
                if left != "" && right - left > 0.08 {
                    if look != skin
                        skin := look, same := 0
                    wide := true
                    break
                }
            }
            if !wide                             ; fish outside the bar: only its arrow shows
                ReadTrack(area, skin, &fish, &left, &right, &arrow)
        }

        ; Bar position. A white strip much narrower than the bar is something else (an
        ; outline or an effect). Off the fish the bar is not white: use its arrow.
        bar := "", white := left = "" ? 0 : right - left
        if !picked && fish != "" && white > 0.08 { ; nothing moves yet: measure the width
            same := Abs(white - lastWhite) < 0.008 ? same + 1 : 0, lastWhite := white
            if same = 4
                width := lastWidth := white, ctl.SetWidth(white), picked := true
        }
        if picked && ctl.Stretch {               ; this rod's bar changes its width: follow it,
            if white > 0.08 && (Abs(white - width) < 0.2 * width || ++odd > 5)   ; but not one odd frame
                bar := (left + right) / 2, width := white, ctl.SetWidth(white), odd := 0
        } else if white > width * 0.6
            bar := (left + right) / 2
        if bar = "" && arrow != ""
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
            if now - lastSeen > END_MS / 1000 {  ; caught or lost
                Note("fight of " Round(lastSeen - start, 1) " s")
                return lastSeen - start < 1 ? "nothing" : "ok"
            }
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
        ctl.Look(area, now)
        MouseHold(ctl.Step(fish, bar, now - last))
        last := now

        ; Long fights are normal, so time out only when nothing on the bar moves.
        if Abs(fish - markFish) > 0.004 || (bar != "" && Abs(bar - markBar) > 0.004) {
            progress := now, markFish := fish
            if bar != ""
                markBar := bar
        } else if now - progress > STALL_MS / 1000
            return "timeout"
        if now - start > 300                     ; no fight takes 5 minutes
            return "timeout"
        while Clock() - now < 0.014              ; about one decision per game frame
            Pause1()
    }
}

; Reads one row through the middle of the reel track. Results are 0..1 along the
; track, "" when not seen: fish centre, edges of the white bar, arrow centre.
ReadTrack(area, skin, &fish, &left, &right, &arrow) {
    fish := left := right := arrow := ""
    w := area.w, f1 := -1, f2 := -1, l := -1, r := -1, a1 := -1, a2 := -1, mark := Marker(skin)
    for part in [0.5, 0.3, 0.7] {                ; other rows only if the marker is hidden
        y := Floor(area.h * part), x := 0
        while x < w {
            p := area.Px(x, y)
            if Near(p, mark[1], mark[2]) {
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

; Colour and tolerance of the fish marker that goes with a bar look.
Marker(skin) => skin.Length > 4 ? [skin[5], skin[6]] : [C_FISH, T_FISH]

; ===== CONTROLLERS (pure maths, no screen or input) =====================
; Reeling. Positions are 0..1 along the track. Holding accelerates the bar right,
; releasing accelerates it left. The controller keeps an estimate of the bar's
; position, speed and acceleration, works out where the bar will be once the clicks
; already sent take effect, and brakes when the stopping distance reaches the fish.
; The files in the rods folder extend this class. They can replace Look (read more from the
; screen), Aim (where the bar should go) and Push (when to press).
class ReelController {
    static Skins := [], Credit := ""             ; bar looks of the rod, tried before BAR_SKINS
    Stretch := false                             ; true = the bar changes its width in a fight
    dir := 1                                     ; -1 while holding pushes the bar left
    __New(width) {
        this.SetWidth(width)
        this.a := BAR_ACCEL, this.lag := REEL_LAG / 1000
        this.t := 0.0, this.duty := 0.5, this.sent := [[0.0, -1]]    ; [time, +1 hold / -1]
        this.Reset()
    }
    SetWidth(width) => this.half := Max(width / 2, 0.03)
    Reset() {
        this.x := "", this.v := 0.0, this.pf := "", this.vf := 0.0, this.miss := 0.0
    }
    Look(area, now) => 0                         ; area: the reel track, just read
    Aim(fish, lo) => fish
    ; bar is "" when it cannot be seen: the estimate then runs on by itself.
    Step(fish, bar, dt) {
        this.t += dt, dt := Clamp(dt, 0.008, 0.1), lo := Min(this.half, 0.5)
        if this.x = ""
            this.x := bar = "" ? 0.5 : bar, this.pf := fish
        else {
            u := this.InputAt(this.t - this.lag)
            guess := this.x + this.v * dt + 0.5 * u * this.a * dt * dt
            this.v += u * this.a * dt
            miss := bar = "" ? 0 : bar - guess, this.miss := miss * u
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
        this.fish := Clamp(fish + this.vf * this.lag, 0, 1)
        right := this.Push(Clamp(this.Aim(this.fish, lo), lo, 1 - lo), x, v)
        this.sent.Push([this.t, right ? 1 : -1])
        while this.sent.Length > 2 && this.sent[2][1] < this.t - 0.3
            this.sent.RemoveAt(1)
        return right = (this.dir > 0)
    }
    ; True = push the bar right. x and v: where it will be and how fast.
    Push(target, x, v) {
        stop := v * Abs(v) / (2 * this.a * BRAKE)
        ; Duty 0..1 (0.5 = hover): solid hold when far off, quick taps when close.
        this.duty += Clamp(0.5 + (target - x - stop) / (0.1 * this.half), 0, 1)
        if this.duty < 1
            return false
        this.duty -= 1
        return true
    }
    ; For rods that reward long or separate presses: every press lasts at least "on" seconds
    ; and every pause "off". Presses start early enough to swing around the target.
    pressed := false, since := 0.0
    Pulse(target, x, v, on, off) {
        kept := this.t - this.since, a := this.a
        if this.pressed
            flip := kept >= on && x + Max(v, 0) ** 2 / (2 * a) >= target
        else
            flip := kept >= off && x - target <= Max(-v * on - a * on * on / 2, v < 0 ? v * v / (2 * a * BRAKE) : 0)
        if flip
            this.pressed := !this.pressed, this.since := this.t
        return this.pressed
    }
    ; Best bar centre: over the fish and the things in want, clear of those in avoid.
    ; Both are lists of [position, weight]; losing the fish costs 1.5.
    Best(fish, lo, want, avoid) {
        best := fish, least := 1e9
        loop 41 {
            c := lo + (1 - 2 * lo) * (A_Index - 1) / 40, off := Abs(c - fish)
            cost := 0.3 * off / this.half + (off > 0.85 * this.half ? 1.5 : 0)
            for p in want
                cost += Abs(c - p[1]) > 0.8 * this.half ? p[2] : 0
            for p in avoid
                cost += Abs(c - p[1]) < this.half + 0.02 ? p[2] : 0
            if cost < least
                least := cost, best := c
        }
        return best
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
; after the last reading the button must go up, or "" while it is not known yet.
; It notes when the fill passes each height, up and down. Halfway between the two is
; the top, even when a chat message hides it or the bar slows down near its ends.
class SwingTimer {
    __New() {
        this.last := "", this.lastT := 0, this.up := Map(), this.half := Map()
        this.pts := [], this.mids := [], this.tops := [], this.still := Map()
    }
    Add(fill, t) {
        if this.last != "" && fill != this.last {
            h := Round(this.last, 2), this.still[h] := Max(this.still.Get(h, 0), t - this.lastT)
            if Abs(fill - this.last) < 0.15      ; bigger: something in front of the bar
                loop 17 {
                    h := 0.05 + 0.05 * A_Index   ; heights 10% to 90%
                    if (this.last < h) = (fill < h)
                        continue
                    at := this.lastT + (t - this.lastT) * (h - this.last) / (fill - this.last)
                    if fill < h {                ; going down: half the time spent above it
                        if this.up.Has(h)
                            this.half[h] := (at - this.up[h]) / 2, this.mids.Push((at + this.up[h]) / 2)
                    } else if !this.up.Has(h) {
                        this.up[h] := at
                        if this.half.Has(h)
                            this.pts.Push([this.half[h], at])
                    }
                }
            if this.last >= 0.1 && fill < 0.1 {  ; back at the bottom
                if this.mids.Length >= 5
                    this.tops.Push(Mean(this.mids))
                this.up := Map(), this.pts := [], this.mids := []
            }
        }
        if fill != this.last
            this.last := fill, this.lastT := t
        n := this.tops.Length
        if n < WATCH_SWINGS
            return ""
        ; Time between two tops. The first one is often longer, and a missed swing doubles
        ; it, so it only counts when it is close to the one before.
        period := 0
        if n >= 3 {
            period := this.tops[n] - this.tops[n - 1]
            if Abs(period / (this.tops[n - 1] - this.tops[n - 2]) - 1) > 0.25
                period := 0
        }
        if this.pts.Length >= 5
            top := this.Rising()
        else if period
            top := (this.mids.Length >= 5 ? Mean(this.mids) : this.tops[n]) + period
        else
            return ""
        wait := top - releaseLead - t
        if wait >= -0.02
            return wait
        ; Too late for this top. With a long delay that is normal: aim at a later one.
        return period ? wait + period * Ceil((-0.02 - wait) / period) : ""
    }
    ; Top of the current rise: a straight line of "time passed" against "half the time
    ; above", continued to 0. Slope 1 = same speed as the last swing. Only 30% of a measured
    ; difference is used, because it is noisy.
    Rising() {
        n := this.pts.Length, mh := 0, mt := 0, hh := 0, ht := 0
        for p in this.pts
            mh += p[1] / n, mt += p[2] / n
        for p in this.pts
            hh += (p[1] - mh) ** 2, ht += (p[1] - mh) * (p[2] - mt)
        slope := hh = 0 ? 1 : 1 + 0.3 * (Clamp(-ht / hh, 0.5, 2) - 1)
        return mt + slope * mh
    }
    ; Longest time the fill stood still near this height so far (behind a chat message, or
    ; at the top), in seconds.
    StillAt(fill) {
        longest := 0.02
        for h, time in this.still
            if Abs(h - fill) < 0.05
                longest := Max(longest, time)
        return longest
    }
}
Mean(list) {
    sum := 0
    for x in list
        sum += x
    return sum / list.Length
}

; The delay between letting go and the game reacting, in seconds. The middle of the last
; five measurements, so one odd value changes nothing. Two in a row that agree with each
; other but not with the rest mean that the ping has changed: start again from those.
class DelayLearner {
    __New(first) {
        this.value := first, this.seen := []
    }
    Add(x) {
        s := this.seen, s.Push(x), n := s.Length
        if n >= 3 && Abs(s[n] - s[n - 1]) < 0.03 && Min(Abs(s[n] - this.value), Abs(s[n - 1] - this.value)) > 0.04
            this.seen := s := [s[n - 1], x], n := 2
        if n > 5
            s.RemoveAt(1), n := 5
        if n <= 2
            return this.value := n = 1 || Abs(s[1] - s[2]) > 0.04 ? x : (s[1] + s[2]) / 2
        sorted := []
        for v in s {
            i := 1
            while i <= sorted.Length && sorted[i] < v
                i++
            sorted.InsertAt(i, v)
        }
        return this.value := n & 1 ? sorted[n // 2 + 1] : (sorted[n // 2] + sorted[n // 2 + 1]) / 2
    }
}

; ===== POWER BAR READER ================================================
; A thin upright bar: white fill at the bottom, dark track above it, green cap on
; top. Search() finds it once, Read() then looks only at a narrow strip around it.
class PowerBar {
    found := false, area := "", t := 0, skip := []
    ; Before the cast: whatever looks like the bar now is scenery.
    NoteScenery() {
        loop 5
            if this.Search()
                this.Ignore()
            else
                break
        if this.skip.Length
            Note("ignoring " this.skip.Length " things that look like the power bar")
    }
    Ignore() {
        this.skip.Push([this.strip.x + this.x, this.strip.y + this.cap]), this.found := false
    }
    NextShade(normal := false) {                 ; normal, a bit darker, dark, normal, ...
        global fillNow, capNow
        static f := 1.0
        f := normal || f < 0.8 ? 1.0 : f - 0.12
        fillNow := Dim(C_FILL, f), capNow := Dim(C_CAP, f)
    }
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
        for s in this.skip
            if Abs(g.x + x - s[1]) <= 12 && Abs(g.y + cap - s[2]) <= 12
                return false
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
IsFill(p) => Near(p, fillNow, T_FILL)
IsCap(p) => Near(p, capNow, T_CAP)
Dim(c, f) => Round((c >> 16) * f) << 16 | Round((c >> 8 & 255) * f) << 8 | Round((c & 255) * f)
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
    global mouseLocked
    MouseGetPos &x0, &y0
    MoveTo(x, y)
    Sleep 35
    MouseGetPos &x1, &y1
    if Abs(x1 - x) + Abs(y1 - y) > 30 {          ; the game pulled the mouse back: it is locked
        mouseLocked := true
        MouseMove Round(x0 - x), Round(y0 - y), 0, "R"       ; turn the camera back
        Note("Mouse is locked (shift lock or first person): prompts cannot be clicked, no more moves")
        return
    }
    MouseHold(true)
    Sleep 20
    MouseHold(false)
}
PressKeys(keys) {
    if Active()
        Send keys
}
; Shown from a timer, so that the main loop can end and F1 works again.
Alert(text) => SetTimer(() => MsgBox(text, "Fisch macro", "Icon! 0x40000"), -10)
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

; Stricter check for when only the arrow shows: the marker is as high as the track and the
; arrow several pixels wide. Scenery in these colours is not both.
ArrowAndMarker(area, look, fish, arrow) {
    mark := Marker(look)
    for part in [0.1, 0.3, 0.7, 0.9]
        if !Near(area.Px(Round(fish * area.w), Floor(area.h * part)), mark[1], mark[2])
            return false
    n := 0, x := Round(arrow * area.w) - 7
    loop 15
        if x + A_Index > 0 && x + A_Index <= area.w
            n += Near(area.Px(x + A_Index - 1, area.h // 2), look[3], look[4])
    return n >= 6
}
; A fight is open when the marker and a control bar are both on the track. With the fish
; outside, the bar loses its colour: then its arrow counts.
FishVisible() {
    global skinSeen
    static area := "", size := ""
    if HasMethod(rodPlay, "Open")
        return rodPlay.Open()
    if size != cw "x" ch
        area := Grab(R_BAR), size := cw "x" ch
    area.Shot(), none := ""
    for look in BAR_SKINS {
        if Marker(look)[1] = none                ; no marker in this colour, as just seen
            continue
        ReadTrack(area, look, &fish, &left, &right, &arrow)
        if fish = "" {
            none := Marker(look)[1]
            continue
        }
        if left != "" && right - left > 0.08 && fish > left - 0.02 && fish < right + 0.02
            || arrow != "" && ArrowAndMarker(area, look, fish, arrow) {
            skinSeen := look
            return true
        }
    }
    return false
}

; Colours along the middle of the reel track, for the log: shows an unknown reel bar.
TrackLook() {
    area := Grab(R_BAR), area.Shot(), text := ""
    loop 9
        text .= Format("{:06X} ", area.Px(area.w * A_Index // 10, area.h // 2))
    return text
}

; One line in the log file.
Note(text) {
    if !LOG_ON
        return
    file := A_ScriptDir "\FischMacro.log"
    try {
        if FileExist(file) && FileGetSize(file) > LOG_MAX_KB * 1024
            FileMove file, A_ScriptDir "\FischMacro.old.log", true
        FileAppend FormatTime(, "yyyy-MM-dd HH:mm:ss") "  " text "`n", file
    }
}

; Tooltip at the left edge, outside both scan regions.
Status(text) {
    static shown := ""
    if text = shown
        return
    shown := text, x := 10, y := 300
    Note(text)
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
