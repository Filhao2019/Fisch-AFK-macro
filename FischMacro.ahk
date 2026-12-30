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
; --- Set in the window, for each rod. These are only the first values ---
global ROD          := ""           ; name in the rods folder; "" = normal reeling
global CONTROL      := 0.00         ; from the rod's card. Bar width = 30% + Control (then measured)
global SHAKING      := "Smart"      ; "Disabled": 100% Lure Speed or more, there is no shake prompt.
                                    ; "Shake": below that, press Enter with UI navigation on.
                                    ; "Smart": the same, but only if the reel bar does not come by itself
global SMART_WAIT   := 2000         ; ms "Smart" waits for the bar. Without a shake, 99.6% of 1221 logged
                                    ; fights had it within 1 s of the bobber landing, all within 2 s
global NAV_KEY      := "\"          ; Roblox key that turns UI navigation on and off
global CAST_MODE    := "Instant"    ; "Instant" (hold for INSTANT_HOLD), "Timed" (hold for CAST_HOLD),
                                    ; both without looking, or "Perfect" (let go in the green zone)
global INSTANT_HOLD := 300          ; ms to hold in Instant mode
global CAST_HOLD    := 1000         ; ms to hold in Timed mode, or in Perfect if no power bar is found
global RELEASE_LEAD := 85           ; ms from letting go to the game reacting; only the first guess
global AUTO_LEAD    := true         ; measure that delay after every cast and remember it (any ping)
global REEL_LAG     := 40           ; ms between a click and seeing the bar react
global BAR_ACCEL    := 1.0          ; first guess, track widths / s^2; measured while reeling
global BRAKE        := 0.65         ; share of that acceleration trusted for braking;
                                    ; lower it if the bar overshoots the fish
global CATCH_PAUSE  := 2000         ; wait for the catch animation, at most. The script tries shorter
                                    ; waits and goes back one step when a cast does not start
global STALL_MS     := 15000        ; no progress in a phase for this long = reset
global SHAKE_MAX    := 40000        ; ms from the bobber landing to the reel bar, with "Shake" or "Smart"
global MAX_RESETS   := 5            ; resets in a row without a fight = stop with a message
global ROD_SLOT     := "1"          ; hotbar key, used to re-equip after a stall
global LOG_ON       := true         ; FischMacro.log: states, resets, learned delay
global ACTION_KEY   := "Shift"      ; Roblox key for "Special Action", for rods that need it

; --- Screen ---
global WIN         := "ahk_exe RobloxPlayerBeta.exe"
global AUTO_SIZE   := true          ; true = read the real client size (recommended)
global SCREEN_W    := 1920          ; used only when AUTO_SIZE is false
global SCREEN_H    := 1080
global DPI_SCALE   := 1.00          ; Windows display scaling; 1.00 = 100%

; --- Timing ---
global WATCH_SWINGS := 1            ; full swings of the power bar to watch before releasing
global CAST_MAX     := 10000        ; ms; release whatever happens after this long
global CAST_SETTLE  := 1200         ; ms for the bobber to land
global SHAKE_GAP    := 125          ; ms between presses of Enter
global END_MS       := 700          ; fish marker gone this long = minigame over
global LOG_MAX_KB   := 512          ; then it becomes FischMacro.old.log and a new one starts

; --- Scan regions as fractions of the client area: left, top, right, bottom ---
global R_BAR       := [0.3016, 0.8424, 0.6985, 0.8686]
global R_POWER     := [0.25, 0.13, 0.75, 0.90]       ; where the power bar can appear

; --- Colours (RGB) and tolerance 0-255. Some rods use other bar colours ---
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
#Include "*i %A_LineFile%\..\rods\Bellona's Waraxe.ahk"
#Include "*i %A_LineFile%\..\rods\Stellarwave Melody.ahk"
#Include "*i %A_LineFile%\..\rods\Oppressor.ahk"
#Include "*i %A_LineFile%\..\rods\Record Breaker.ahk"
#Include "*i %A_LineFile%\..\rods\Black Fairy.ahk"
#Include "*i %A_LineFile%\..\rods\Xorcist.ahk"
#Include "*i %A_LineFile%\..\rods\Castbound.ahk"
#Include "*i %A_LineFile%\..\rods\Lullaby.ahk"
#Include "*i %A_LineFile%\..\rods\Remembrance.ahk"
#Include "*i %A_LineFile%\..\rods\Chasm-Stalker.ahk"
#Include "*i %A_LineFile%\..\rods\Noiseform.ahk"
#Include "*i %A_LineFile%\..\rods\Doomsekkar Rod.ahk"
#Include "*i %A_LineFile%\..\rods\Tryhard Rod.ahk"
#Include "*i %A_LineFile%\..\rods\Nates Blade.ahk"
#Include "*i %A_LineFile%\..\rods\Ruinous Oath.ahk"
#Include "*i %A_LineFile%\..\rods\Halibut Harpoon.ahk"
#Include "*i %A_LineFile%\..\rods\Webweaver Rod.ahk"
#Include "*i %A_LineFile%\..\rods\Fabulous Rod.ahk"
#Include "*i %A_LineFile%\..\rods\D.R.E.D..ahk"
#Include "*i %A_LineFile%\..\rods\Verdant Oath.ahk"
#Include "*i %A_LineFile%\..\rods\Astraeus Serenade.ahk"
#Include "*i %A_LineFile%\..\rods\Masterline Rod.ahk"
#Include "*i %A_LineFile%\..\rods\Legionnaire Lamprey.ahk"
#Include ui\SettingsUI.ahk
global rodPlay := ReelController, allSkins := BAR_SKINS
global ownLook := ""                             ; the user's own bar colours, or "" for the recommended ones
global ownGame := []                             ; the same for a thing in the minigame, or none
global useLines := false                         ; look for the edges of the bar, not for its colours
global dodge := false                            ; dodge the attacks of the Legionnaire Lamprey
global barDy := 0                                ; how much lower than in its LOOK the bar was found
global heldRight := false, tapped := ""          ; right button down, key that is down for a moment

global running := false, paused := false, held := false
global looping := false, navOn := false           ; main loop active, UI navigation switched on
global navWin := 0, shook := false               ; window it is on in, last "Smart" cast needed a shake
global barWidth := "", fights := 0               ; bar width in the last fight, fights since the start
global pauseSettled := false                     ; the wait after a catch is known
global skinSeen := BAR_SKINS[1]                  ; look of the reel bar that was seen last
global fails := 0, barSeen := false              ; resets in a row, power bar seen on the last "Perfect" cast
global catchPause := CATCH_PAUSE, pauseOk := CATCH_PAUSE     ; wait to use next, shortest that worked
global SAVE_FILE := A_ScriptDir "\FischMacro.ini"     ; keeps the learned delay for the next start
global fillNow := C_FILL, capNow := C_CAP        ; the power bar's colours in the light of the moment
global delay := DelayLearner(RELEASE_LEAD / 1000), releaseLead := delay.value
global waited := false                           ; the cast now running follows a catch
global overlay := [], cw := 0, ch := 0, cx0 := 0, cy0 := 0
global panel := ""                               ; the window
OnExit((*) => (MouseHold(false), TapUp(), NavOff(), panel ? panel.Flush() : 0, 0))

; Not when another script (tests\rods.ahk) includes this file.
if A_LineFile = A_ScriptFullPath {
    Profiles.Init(A_ScriptDir "\FischProfiles.ini")
    ApplySettings(Profiles.Get())
    NavRestore()
    panel := SettingsUI({Start: (*) => StartMacro(), Pause: (*) => PauseMacro(), Stop: (*) => Quit(() => Reload())
        , Overlay: (*) => ToggleOverlay(), OpenLog: (*) => OpenLog(), Exit: (*) => Quit(() => ExitApp())
        , Changed: (a*) => ApplySettings(a[a.Length])
        , TestLook: (a*) => TestLook(a[a.Length]), BarHeight: (*) => HasProp(rodPlay, "LOOK") ? rodPlay.LOOK.dy : 0})
    panel.Show(WinActive(WIN) ? "NoActivate" : "")      ; after F3 the game keeps the focus
    Status("Ready")
}

; Takes over the settings of a rod, from the window.
ApplySettings(m) {
    global
    ROD := m["Rod"], CONTROL := m["Control"], SHAKING := m["Shaking"], NAV_KEY := m["NavKey"]
    CAST_MODE := m["CastMode"], CAST_HOLD := m["CastHold"], RELEASE_LEAD := m["ReleaseLead"]
    SMART_WAIT := m["SmartWait"], INSTANT_HOLD := m["InstantHold"], shook := false
    AUTO_LEAD := m["AutoLead"], REEL_LAG := m["ReelLag"], BAR_ACCEL := m["BarAccel"], BRAKE := m["Brake"]
    CATCH_PAUSE := m["CatchPause"], STALL_MS := m["StallMs"], SHAKE_MAX := m["ShakeMax"]
    MAX_RESETS := m["MaxResets"], ROD_SLOT := m["RodSlot"], LOG_ON := m["LogOn"], ACTION_KEY := m["ActionKey"]
    rodPlay := RODS.Has(ROD) ? RODS[ROD] : ReelController
    ownLook := m["Colours"] = "Own" ? PickedLook(m) : "", ownGame := [], barDy := 0
    dodge := m["Lamprey"] && IsSet(Lamprey)
    useLines := m["Colours"] = "Lines" && !HasMethod(rodPlay, "Play")
    if ownLook
        for c in StrSplit(m["OwnGame"], ",")
            ownGame.Push([Integer("0x" c), m["OwnTolerance"]])
    BAR_SKINS := allSkins.Clone(), BAR_SKINS.InsertAt(1, rodPlay.Skins*), skinSeen := BAR_SKINS[1]
    barWidth := "", catchPause := pauseOk := CATCH_PAUSE, pauseSettled := false, waited := false
    delay := DelayLearner(RELEASE_LEAD / 1000), releaseLead := delay.value
    if AUTO_LEAD
        try releaseLead := delay.value := Clamp(Number(IniRead(SAVE_FILE, "Learned", "DelayMs")), 5, 1000) / 1000
}

; What the user picked in the window, in the form of a rod's LOOK. "" if a colour is missing.
PickedLook(m) {
    bar := [], fish := []
    for c in StrSplit(m["OwnBar"], ",", " ")
        bar.Push([Integer("0x" c), m["OwnTolerance"]])
    for c in StrSplit(m["OwnFish"], ",", " ")
        fish.Push([Integer("0x" c), m["OwnTolerance"]])
    if !bar.Length || !fish.Length
        return ""
    y := m["OwnFishY"]                           ; the marker was picked there; a little up and down too
    return {dy: m["OwnBarY"], bar: bar, fish: fish, rows: [-7, 0, 7], marks: [y - 3, y, y + 3]}
}

; ===== HOTKEYS =========================================================
F1::StartMacro()
F2::PauseMacro()
F3::Quit(() => Reload())
+F3::Quit(() => ExitApp())
F4::ToggleOverlay()
F6::SavePicture()

StartMacro() {
    global running, paused, fails
    if !WinExist(WIN) {
        MsgBox "Roblox is not running."
        return
    }
    if panel && !panel.Ready() {
        Status("Not started: check the window")
        return
    }
    if ROD != "" && !RODS.Has(ROD)
        MsgBox "There is no rods\" ROD ".ahk next to the script, so the rod's own minigame is not "
            . "played. Download that file, or choose `"Other rod`" for normal reeling."
    if Abs(A_ScreenDPI / 96 - DPI_SCALE) > 0.01
        MsgBox "Windows scaling is " Round(A_ScreenDPI / 0.96) "%, config says "
            . Round(DPI_SCALE * 100) "%. Set both to the same value."
    ToGame()
    paused := false
    if !running {
        running := true, fails := 0
        Note("start: " (ROD = "" ? "normal reeling" : ROD) ", shaking " SHAKING ", cast " CAST_MODE)
        if !looping                              ; else the old loop is still on its way out
            SetTimer MainLoop, -50
    }
    ShowState()
}
PauseMacro() {
    global paused
    if !running
        return
    paused := !paused
    MouseHold(false)
    if !paused
        ToGame()
    Status(paused ? "Paused" : "Resuming")
    ShowState()
}
; F3, Shift+F3, Stop and closing the window. Stops at once; only then the window may ask what to
; do with changes that are not saved, and next() comes after the answer.
Quit(next) {
    global running := false, paused := false
    MouseHold(false)
    if !panel
        return next()
    ShowState()
    panel.Leave(next)
    if panel.ask = "Leave" {
        Status("Stopped. Save your changes?")
        panel.Show()                             ; it may be behind the game
    }
}
; The game in front of the window, which would cover what the macro has to see. WinActivate alone
; does not do that if the game has the focus already.
ToGame() {
    try WinActivate(WIN), WinMoveTop(WIN)
}
ShowState() => panel ? panel.SetRunning(running, paused) : 0
OpenLog() {
    file := A_ScriptDir "\FischMacro.log"
    if FileExist(file)
        Run 'notepad.exe "' file '"'
    else
        MsgBox "There is no log yet."
}

; ===== STATE MACHINE ===================================================
; Phases return "ok", "timeout" (stalled) or "abort" (paused / lost focus).
MainLoop() {
    global fails, waited, fights, looping := true
    while running {
        if !Active() {
            MouseHold(false)
            waited := false                      ; after a pause, a cast says nothing about the wait
            Status(paused ? "Paused" : "Waiting for Roblox focus")
            Sleep 100
            continue
        }
        UpdateSize()
        NavMode(false)                           ; still on if the focus was lost while shaking
        ; If a minigame is already open (after a resume), go straight to it.
        open := FishVisible(), result := open ? "ok" : Cast()
        if open
            waited := false
        else if result = "ok" && CAST_MODE = "Perfect" && !LearnPause(barSeen)
            result := Cast()
        deadline := A_TickCount + (SHAKING = "Disabled" ? STALL_MS : SHAKE_MAX)
        while result = "ok" {
            result := Shake(deadline)
            if CAST_MODE != "Perfect" && result != "abort"  ; a fight: the cast was not too early
                LearnPause(result = "ok")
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
            if panel
                panel.SetFights(++fights)
            Status("Waiting for the catch")
            waited := true, Nap(catchPause)
        } else if result = "timeout"
            ResetRod()
    }
    looping := false
}

; After a catch the game ignores the button for a moment. Shortens the wait step by step
; while the next cast still works: "Perfect" sees the power bar, the others get a fight.
; Returns false if the cast came too early.
LearnPause(worked) {
    global catchPause, pauseOk, waited, pauseSettled
    if !waited || pauseSettled
        return true
    waited := false
    if worked {
        pauseOk := catchPause
        catchPause := Max(600, catchPause - 200)
        return true
    }
    if catchPause = pauseOk                      ; this wait has worked before: another reason
        return true
    pauseSettled := true, catchPause := pauseOk
    Note("wait after a catch: " catchPause " ms")
    return false
}

; Back to a known state: button up, rod in hand, no line in the water. The rod key takes
; the rod out or puts it away. "Perfect": a power bar means the rod was in hand (away and out
; again clears the line), no bar that it was not (once). The others do not look: both in turn.
ResetRod() {
    global fails, held, running
    held := true, MouseHold(false)               ; send "up" even if the script thinks it is up
    NavMode(false)
    if navOn                                     ; no focus: the rod key would only move the selection
        return
    if ++fails > MAX_RESETS {
        running := false
        ShowState()
        tip := (SHAKING = "Disabled" ? "If a SHAKE button shows up, set Shaking to Smart. "
            : "Check that the UI navigation key in the window is the one in Roblox. ")
            . "Otherwise the reel bar may have other colours (see BAR_SKINS)."
        if CAST_MODE != "Perfect"
            why := "No fight. Check that the rod is in slot " ROD_SLOT ", that no menu is open, that you are still "
                . "connected, that the line lands in open water and that the hold time casts it. " tip
        else if barSeen
            why := "The power bar was seen, but no fight. Check that the line lands in open water. " tip
        else
            why := "No power bar was seen. Check for an open menu or a disconnect, and that the rod is in slot " ROD_SLOT "."
        Status("STOPPED after " MAX_RESETS " resets in a row")
        Note(why)
        Alert("Stopped after " MAX_RESETS " resets in a row without a fight.`n`n" why "`n`nF1 starts again.")
        return
    }
    Status("Stalled - reset " fails " of " MAX_RESETS)
    twice := CAST_MODE = "Perfect" ? barSeen : fails & 1
    PressKeys(ROD_SLOT)
    if twice && Nap(500)
        PressKeys(ROD_SLOT)
    Nap(800)
}

Cast() {
    Status("Casting")
    MouseGetPos &mx, &my
    if Abs(mx - cw * 0.5) + Abs(my - ch * 0.5) > 6   ; with a locked mouse every move turns the camera
        MoveTo(cw * 0.5, ch * 0.5)
    if CAST_MODE = "Perfect" {
        meter := PowerBar(), meter.NoteScenery()
        MouseHold(true)
        done := WaitPowerBar(meter)
    } else {
        MouseHold(true)
        done := Nap(CAST_MODE = "Timed" ? CAST_HOLD : INSTANT_HOLD)
    }
    MouseHold(false)
    end := A_TickCount + CAST_SETTLE
    while done && A_TickCount < end && !FishVisible()    ; the fish can bite before that
        done := Nap(15)
    return done ? "ok" : "abort"
}

; Waits for the moment of a perfect cast. Without a visible power bar it ends after CAST_HOLD,
; like a timed cast. Returns false on pause or lost focus.
WaitPowerBar(meter) {
    global barSeen := false
    start := Clock(), giveUp := start + Max(CAST_HOLD / 1000, 1.6) + releaseLead
    swing := SwingTimer(), lost := 0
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
            swing := SwingTimer(), lost := 0
        }
        fill := meter.Read()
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

; Waits for the reel bar. With "Shake" it answers the prompts from the keyboard: UI navigation
; selects the button and Enter presses it. The mouse never moves, so scenery cannot be clicked
; and the camera stays where it is, also with shift lock. "Smart" starts that only if the bar
; does not come by itself; after a cast that needed it, it waits half as long.
Shake(deadline) {
    global shook
    Status(SHAKING = "Shake" ? "Shaking" : "Waiting for the fish")
    hits := 0, result := "", began := A_TickCount, told := false, pressed := false
    pressAt := SHAKING = "Shake" ? began : SHAKING = "Smart" ? began + (shook ? SMART_WAIT // 2 : SMART_WAIT) : 0
    while result = "" {
        if !Active()
            result := "abort"
        else if FishVisible() {
            if ++hits >= 2                       ; two hits in a row: not a stray pixel
                result := "ok"
            else
                Sleep 15
        } else if A_TickCount > deadline {
            Note("no fight. Reel track: " TrackLook())
            result := "timeout"
        } else {
            hits := 0
            if !told && A_TickCount - began > 5000
                told := true, Note("still no fight. Reel track: " TrackLook())
            next := A_TickCount + SHAKE_GAP
            if pressAt && A_TickCount >= pressAt {
                Status("Shaking")
                pressed := true, NavMode(true), PressKeys("{Enter}")
            } else if pressAt
                next := Min(next, pressAt)
            while A_TickCount < next && Active() && !FishVisible()
                Sleep 10
        }
    }
    NavMode(false)
    if result = "ok" && SHAKING = "Smart"
        shook := pressed
    return result
}
; Turns UI navigation on or off. The key toggles, so the state is remembered: if Roblox lost the
; focus in between, it is switched off later, before the next cast.
NavMode(on) {
    global navOn, navWin
    Critical                                     ; F3 cannot exit between the key and the flag
    if navOn && navWin != WinExist(WIN)          ; Roblox was closed or restarted: it is off again
        navOn := false
    if on != navOn && WinActive(WIN) {
        navOn := on, navWin := WinExist(WIN)
        Send "{" NAV_KEY "}"
        if !on
            try IniDelete SAVE_FILE, "State"
    }
    Critical "Off"
}
; Before exit or reload: navigation must not stay on in the game, and the window may have the
; focus. If the game cannot be brought to the front, the next start does it.
NavOff() {
    if !navOn
        return
    if !WinActive(WIN) {
        ToGame()
        WinWaitActive(WIN, , 0.5)
    }
    NavMode(false)
    if navOn
        try IniWrite navWin, SAVE_FILE, "State", "NavOn"
}
NavRestore() {
    global navOn, navWin
    try navWin := Integer(IniRead(SAVE_FILE, "State", "NavOn")), navOn := true
}

; Returns "nothing" if marker and bar were gone at once: that was not a fight.
Reel() {
    if dodge && Lamprey.Visible()
        return Lamprey.Play()
    Status("Reeling")
    if HasMethod(rodPlay, "Play")                ; not a bar at all
        return rodPlay.Play()
    global barWidth
    width := barWidth != "" ? barWidth : Clamp(0.30 + CONTROL, 0.05, 1.0)     ; as a share of the track
    ctl := rodPlay(width), area := Grab(BarZone()), odd := 0
    start := Clock(), last := start, lastSeen := start, progress := start
    markFish := -1, markBar := -1, lastWhite := 0, same := 0, lastFish := "", lastBar := start
    locked := true, lockedAt := "", skin := skinSeen, picked := false
    if dodge {                                   ; more above and below the track than the bar needs
        zone := BarZone(), more := 55 / 1080, middle := (zone[2] + zone[4]) / 2
        attacks := Grab([zone[1], middle - more, zone[3], middle + more]), ctl.guard := Lamprey()
    }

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
                if left != "" && right - left > ctl.Smallest {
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
        if !picked && fish != "" && white > ctl.Smallest { ; nothing moves yet: measure the width
            same := Abs(white - lastWhite) < 0.008 ? same + 1 : 0, lastWhite := white
            if same = 4
                width := barWidth := white, ctl.SetWidth(white), picked := true
        }
        if picked && ctl.Stretch {               ; this rod's bar changes its width: follow it,
            if white > ctl.Smallest && (Abs(white - width) < 0.2 * width || ++odd > 5)   ; but not one odd frame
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

        hidden := fish = "" && bar != "" && ctl.x != "" && now - lastSeen < ctl.Blind
        if hidden                                ; something lies over the marker: play on
            fish := lastFish
        if fish = "" {
            ; Marker missing but the bar is where it should be: a flicker, keep the
            ; button as it is. Otherwise the minigame is over: release at once, or the
            ; held button starts a stray cast. ctl.x is empty until the marker was seen once:
            ; after a catch the bar can stay a moment longer than the marker.
            if bar = "" || ctl.x = "" || Abs(bar - ctl.x) > 0.1 || now - lastSeen > 0.08
                MouseHold(false)
            if now - lastSeen > END_MS / 1000 {  ; caught or lost
                Note("fight of " Round(lastSeen - start, 1) " s" ctl.Report() (dodge && ctl.guard.dodged ? ", dodged " ctl.guard.dodged : ""))
                return lastSeen - start < 1 ? "nothing" : "ok"
            }
            Pause1()
            continue
        }
        lastSeen := hidden ? lastSeen : now, lastFish := fish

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
        if dodge
            attacks.Shot(), ctl.guard.Look(attacks, attacks.h // 2, now)
        MouseHold(ctl.Step(fish, bar, now - last))
        last := now, ctl.Rest(now)

        ; Long fights are normal, so time out only when nothing on the bar moves.
        if Abs(fish - markFish) > 0.004 || (bar != "" && Abs(bar - markBar) > 0.004) {
            progress := now, markFish := fish
            if bar != ""
                markBar := bar
        } else if now - progress > STALL_MS / 1000
            return "timeout"
        if now - start > ctl.Longest             ; no fight takes that long
            return "timeout"
        while Clock() - now < 0.014              ; about one decision per game frame
            Pause1()
    }
}

; Reads one row through the middle of the reel track. Results are 0..1 along the
; track, "" when not seen: fish centre, edges of the white bar, arrow centre.
ReadTrack(area, skin, &fish, &left, &right, &arrow) {
    if useLines
        return ReadLines(area, &fish, &left, &right, &arrow)
    if !ownLook && HasMethod(rodPlay, "Track")   ; this rod's bar is not one colour
        return rodPlay.Track(area, &fish, &left, &right, &arrow)
    if ownLook || HasProp(rodPlay, "LOOK")
        return ReadLook(area, ownLook ? ownLook : rodPlay.LOOK, &fish, &left, &right, &arrow)
    fish := left := right := arrow := ""
    w := area.w, f1 := -1, f2 := -1, l := -1, r := -1, a1 := -1, a2 := -1, mark := Marker(skin), flash := rodPlay.Flash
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
                if Near(p, skin[1], skin[2]) || flash && Near(p, flash[1], flash[2])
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

; Where to look for the reel track: a rod with a taller marker has its own ZONE, one with a LOOK
; gets the whole height of the marker around its bar.
BarZone() => ownLook ? LookZone(ownLook) : HasProp(rodPlay, "LOOK") ? LookZone(rodPlay.LOOK, barDy) : useLines ? LookZone({dy: 0}, barDy) : HasProp(rodPlay, "ZONE") ? rodPlay.ZONE : R_BAR
LookZone(look, down := 0) => [0.2969, 0.8555 + (look.dy + down - 33) / 1080, 0.7031, 0.8555 + (look.dy + down + 33) / 1080]
; In videos the same bar stands at different heights, so these are tried too (pixels at 1080).
Heights() {
    list := [0], own := HasProp(rodPlay, "LOOK") ? rodPlay.LOOK.dy : 0
    for dy in HasProp(rodPlay, "LOOK") && HasProp(rodPlay.LOOK, "also") ? rodPlay.LOOK.also : [0, -30, -44, 18]
        if Abs(dy - own) > 5
            list.Push(dy - own)
    return list
}

; Reads a bar that has a LOOK: an object with
;   dy      how much lower than the normal bar it stands, in pixels at 1920 x 1080
;   bar     its colours, as [colour, tolerance], or a function that says yes or no to a pixel
;   bar2, fish2   darker shades, only tried if the others are not found, because the track has them too
;   also    other heights to try, if the usual ones do not fit
;   faint   true = if the marker's colour is not found, take a greyish one that stands out from both sides
;   side    the marker must also be lighter or darker than the places this many pixels beside it
;   gap     the marker and pictures on the bar hide up to 50 pixels of it; less if something bright is near
;   rows    where to look for them, in pixels from the middle of the bar
;   fish    colours of the marker, and marks: rows where to look for it. Best above and below the
;           bar (it is 18 pixels to each side), where only the marker is
ReadLook(area, look, &fish, &left, &right, &arrow) {
    left := right := arrow := "", w := area.w, u := ch / 1080, mid := area.h / 2
    rows := [], need := (look.rows.Length + 1) // 2
    for y in look.rows
        rows.Push(Clamp(Round(mid + y * u), 0, area.h - 1))
    fish := FindMark(area, look.fish, look.marks, , HasProp(look, "side") ? look.side * u : 0)
    if fish = "" && HasProp(look, "faint") && look.faint
        fish := FindMark(area, IsFaint, look.marks, , 9 * u)
    if fish = "" && HasProp(look, "marks2")
        fish := FindMark(area, look.fish, look.marks2)
    if fish = "" && HasProp(look, "fish2")
        fish := FindMark(area, look.fish2, look.marks, , 9 * u)
    Hit(x) {
        hits := 0
        for y in rows
            if OneOf(area.Px(x, y), look.bar) && ++hits >= need
                return true
        return false
    }
    if span := Widest(w, Hit, (HasProp(look, "gap") ? look.gap : 50) * u, 10 * u)
        left := span[1] / w, right := Min(1, (span[2] + 2) / w)
    else if HasProp(look, "bar2") && span := Widest(w, x => OneOf(area.Px(x, rows[1]), look.bar2) && OneOf(area.Px(x, rows[rows.Length]), look.bar2), 50 * u, 10 * u)
        left := span[1] / w, right := Min(1, (span[2] + 2) / w)
}
; The widest stretch of columns that pass test(x), as [first, last] or "". Pieces up to gap apart belong
; together: the marker, arrows and pictures lie on the bar.
Widest(w, test, gap, inner) {
    x := 0, from := -1, to := -1, l := 0, r := -1, solid := 0, best := 0, one := -1, last := -1, n := 0
    while x < w + 2 {
        if x < w && test(x)
            one := one < 0 ? x : one, last := x, n++
        else if one >= 0 && (x >= w || x - last > inner) {
            if n >= 3 {                          ; a piece; less is an outline or a stray pixel
                if from < 0 || one - to > gap
                    from := one, solid := 0
                to := last, solid += n
                if solid > best && solid * 2 > (to - from) * 0.35     ; not a few pieces far apart
                    best := solid, l := from, r := to
            }
            one := -1, n := 0
        }
        x += 2
    }
    return r - l >= 8 * ch / 1080 ? [l, r] : ""
}
OneOf(p, colours) {
    if !(colours is Array)
        return colours(p)
    for c in colours
        if Near(p, c[1], c[2])
            return true
    return false
}
; Middle of the narrow upright thing that has one of the colours in all rows (one may be hidden if
; there are three or more), as a share of the track, or "".
FindMark(area, colours, marks, step := 2, side := 0) {
    x := Round(0.012 * area.w)                   ; the frame of the track can look like a marker
    step := ch < 1000 ? 1 : step                 ; in a small window the marker is only a few pixels wide
    Thin(x, y) => !side || Abs((l := Lum(area.Px(Max(0, Round(x - side)), y))) - (m := Lum(area.Px(x, y)))) > 20 && Abs((r := Lum(area.Px(Min(w - 1, Round(x + side)), y))) - m) > 20 && (l > m) = (r > m)
    w := area.w, u := ch / 1080, mid := area.h / 2, rows := [], best := 0, at := ""
    for y in marks
        rows.Push(Clamp(Round(mid + y * u), 0, area.h - 1))
    need := rows.Length - (rows.Length > 2), from := -1, to := -1, sum := 0
    while x < w + 8 {
        hits := 0
        if x < 0.988 * w
            for y in rows
                if OneOf(area.Px(x, y), colours) && Thin(x, y)
                    hits++
                else if A_Index - hits > rows.Length - need
                    break
        if hits >= need {
            if from < 0
                from := x, sum := 0
            to := x, sum += hits
        } else if from >= 0 && x - to > 4 {
            if to - from <= 40 * u && to - from >= step && sum > best
                best := sum, at := (from + to) / 2 / w
            from := -1
        }
        x += step
    }
    return at
}
; The normal marker with a tint from light or effects: greyish and neither dark nor light.
IsFaint(p) => Max(p >> 16, p >> 8 & 255, p & 255) - Min(p >> 16, p >> 8 & 255, p & 255) <= 0x20 && Lum(p) >= 0xA0 && Lum(p) <= 0x140
Lum(p) => (p >> 16) + (p >> 8 & 255) + (p & 255)
Grey(p, lo, hi) => Max(p >> 16, p >> 8 & 255, p & 255) <= hi && Min(p >> 16, p >> 8 & 255, p & 255) >= lo && Max(p >> 16, p >> 8 & 255, p & 255) - Min(p >> 16, p >> 8 & 255, p & 255) <= 18
; Places where the brightness jumps by at least gain (0 to 765) between two columns in enough rows: the
; upright edges of things. out.up tells which of them go from dark to light. rows are pixels from the middle at 1080.
Edges(area, rows, gain, need, far := 4) {
    out := [], out.up := [], u := ch / 1080, ys := [], x := 0, end := area.w - Round(far * u) - 1, d := Max(2, Round(far * u)), best := 0, at := 0, last := -9, way := 0
    for y in rows
        ys.Push(Clamp(Round(area.h / 2 + y * u), 0, area.h - 1))
    while x < end {
        up := down := 0
        for y in ys {
            step := Lum(area.Px(x + d, y)) - Lum(area.Px(x, y))
            up += step >= gain, down += step <= -gain
            if A_Index - Max(up, down) > ys.Length - need
                break                            ; it cannot become an edge any more
        }
        if (n := Max(up, down)) >= need {
            if last >= 0 && (x - last > d + 1 || way != (up > down))     ; the sides of the thin marker are close together
                out.Push(at / best), out.up.Push(way), best := at := 0
            way := up > down
            best += n, at += n * (x + d / 2), last := x
        }
        x += 1
    }
    if best
        out.Push(at / best), out.up.Push(way)
    return out
}
; Reads bar and marker by their upright edges, whatever colours they have. The marker is two edges close
; together; the ends of the bar are two edges about as far apart as the bar is wide. The idea to use edges
; comes from DeepFish by Yato.
ReadLines(area, &fish, &left, &right, &arrow) {
    static was := {t: -9.0, left: 0, fish: 0.5}
    fish := left := right := arrow := "", w := area.w, u := ch / 1080, list := Edges(area, [-14, -10, -5, 0, 5, 10, 14], 54, 5)
    wide := barWidth != "" ? barWidth : Clamp(0.30 + CONTROL, 0.05, 1), best := 9, mark := 0, now := Clock(), fresh := now - was.t < 0.3
    outer := Edges(area, [-26, -22, 22, 26], 40, 2)     ; only the marker sticks out of the bar
    Sticks(x) {
        for o in outer
            if Abs(o - x) <= 4 * u
                return true
        return false
    }
    loop list.Length - 1 {
        gap := (list[A_Index + 1] - list[A_Index]) / u, at := (list[A_Index] + list[A_Index + 1]) / 2 / w
        if gap < 3 || gap > 20 || list.up[A_Index] = list.up[A_Index + 1] || at < 0.012 || at > 0.988
            continue
        off := (fresh ? Abs(at - was.fish) : Abs(gap - 9) / 100) + 0.2 * (2 - Sticks(list[A_Index]) - Sticks(list[A_Index + 1]))
        if off < best
            best := off, mark := A_Index, fish := at
    }
    best := (barWidth != "" ? 0.2 : 0.35) * wide
    for i, a in list
        for j, b in list
            if j > i && i != mark && j != mark + 1 && (off := Abs((b - a) / w - wide) + (fresh ? 0.3 * Abs(a / w - was.left) : 0)) < best
                best := off, left := a / w, right := b / w
    if left = "" && fresh                        ; one end is hidden: keep to the other one
        for i, a in list
            if i != mark && i != mark + 1
                if Abs(a / w - was.left) < 0.03
                    left := a / w, right := Min(1, left + wide)
                else if Abs(a / w - was.left - wide) < 0.03
                    right := a / w, left := Max(0, right - wide)
    if left != ""
        was.t := now, was.left := left, was.fish := fish = "" ? was.fish : fish
}
; Colour and tolerance of the fish marker that goes with a bar look.
Marker(skin) => skin.Length > 4 ? [skin[5], skin[6]] : [C_FISH, T_FISH]

; ===== CONTROLLERS (pure maths, no screen or input) =====================
; Reeling. Positions are 0..1 along the track. Holding accelerates the bar right,
; releasing accelerates it left. The controller keeps an estimate of the bar's
; position, speed and acceleration, works out where the bar will be once the clicks
; already sent take effect, and brakes when the stopping distance reaches the fish.
; The files in the rods folder extend this class. They can replace Look (read more from the
; screen), Aim (where the bar should go), Push (when to press) and Report (for the log). A static
; Track replaces ReadTrack, for a bar that has no single colour.
class ReelController {
    static Skins := [], Credit := ""             ; bar looks of the rod, tried before BAR_SKINS
    static Flash := ""                           ; [colour, tolerance] the bar takes on for a moment
    Smallest := 0.08, Longest := 300             ; narrowest bar, as a share of the track; seconds of a fight
    Stretch := false                             ; true = the bar changes its width in a fight
    px := 0.5, pv := 0.0                         ; place and speed when a click sent now takes effect
    Blind := 0                                   ; seconds to play on while only the marker cannot be seen
    guard := ""                                  ; tells the bar where not to be
    dir := 1                                     ; -1 while holding pushes the bar left
    Reach := 0.0                                 ; if the bar has more to each side than what counts: half of all of it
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
    Report() => ""                               ; added to the line in the log after a fight
    Look(area, now) => 0                         ; area: the reel track, just read
    Rest(now) => 0                               ; after the click, for reading that takes long
    Aim(fish, lo) => fish
    ; bar is "" when it cannot be seen: the estimate then runs on by itself.
    Step(fish, bar, dt) {
        this.t += dt, dt := Clamp(dt, 0.008, 0.1), lo := Min(Max(this.half, this.Reach), 0.5)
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
        this.px := x, this.pv := v
        ; The bar centre can never get closer to a wall than half its width.
        this.fish := Clamp(fish + this.vf * this.lag, 0, 1)
        target := Clamp(this.Aim(this.fish, lo), lo, 1 - lo)
        if this.guard                            ; something is about to hit the bar
            target := this.guard.Steer(this, target, lo)
        right := this.Push(target, x, v)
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

; Something that moves evenly towards a place: a knife, a notch. Fed with where it is, it tells how
; many seconds are left until it is there, or "" while that is not known.
class Meeting {
    seen := []
    Add(t, x) {
        if this.seen.Length && (t - this.seen[this.seen.Length][1] > 0.25)
            this.seen := []                      ; gone for a while: a new one
        this.seen.Push([t, x])
        if this.seen.Length > 9
            this.seen.RemoveAt(1)
    }
    In(target, now) {
        n := this.seen.Length, mt := 0, mx := 0, tt := 0, tx := 0
        if n < 4
            return ""
        for p in this.seen
            mt += p[1] / n, mx += p[2] / n
        for p in this.seen
            tt += (p[1] - mt) ** 2, tx += (p[1] - mt) * (p[2] - mx)
        this.speed := tt ? tx / tt : 0
        for p in this.seen                       ; not a straight line: two different things
            if Abs(p[2] - mx - this.speed * (p[1] - mt)) > 0.02 * Abs(target - this.seen[1][2]) + Abs(this.speed) * 0.02
                return ""
        return this.speed ? mt + (target - mx) / this.speed - now : ""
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
    if !down && heldRight
        RightHold(false)
    Critical "Off"
}
; The second bar of Bellona's Waraxe. MouseHold(false) lets go of this one too.
RightHold(down) {
    global heldRight
    if down != heldRight && (!down || Active()) {
        heldRight := down
        Click down ? "Right Down" : "Right Up"
    }
}
; A short press that does not hold up the reeling: the key goes up from a timer, or before the next one.
Tap(key) {
    global tapped
    if tapped != "" || !Active()
        return
    tapped := key = "Shift" ? "LShift" : "RButton"
    Send "{" tapped " down}"
    SetTimer TapUp, -45
}
TapUp() {
    global tapped
    if tapped != ""
        Send "{" tapped " up}"
    tapped := ""
}
MoveTo(x, y) {
    MouseMove Round(x), Round(y), 0
    MouseMove 1, 1, 0, "R"                       ; Roblox needs a real movement to hover
}
; One click on something in a minigame, then back to the middle of the screen with the button as before.
ClickAt(x, y) {
    was := held, MouseHold(false)
    if !Active()
        return
    MoveTo(x, y), Sleep(15)
    Click("Down"), Sleep(25), Click("Up")        ; always up again, also if the focus is lost in between
    MoveTo(cw * 0.5, ch * 0.5), MouseHold(was)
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
    global skinSeen, barDy
    static area := "", size := ""
    if dodge && Lamprey.Visible()                ; its second fight
        return true
    if HasMethod(rodPlay, "Open")
        return rodPlay.Open()
    if useLines || !ownLook && HasProp(rodPlay, "LOOK") {
        static turn := 0
        list := Heights(), was := barDy          ; the height that worked last, then one of the others
        for dy in [barDy, list[Mod(turn++, list.Length) + 1]] {
            barDy := dy, more := Grab(BarZone()), more.Shot(), ReadTrack(more, "", &fish, &left, &right, &arrow)
            if fish != "" && left != "" && right - left < 0.99
                return true
        }
        barDy := was
        return false
    }
    zone := BarZone(), key := cw "x" ch " " zone[1] " " zone[2]
    if size != key
        area := Grab(zone), size := key
    area.Shot(), none := ""
    if ownLook || HasMethod(rodPlay, "Track") {  ; its marker is sure enough by itself
        ReadTrack(area, "", &fish, &left, &right, &arrow)
        return fish != "" && left != "" && right - left < 0.99
    }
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
    area := Grab(BarZone()), area.Shot(), text := ""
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

; Shown in the window and in a tooltip at the left edge, outside both scan regions.
Status(text) {
    static shown := ""
    if text = shown
        return
    shown := text, x := 10, y := 300
    Note(text)
    if panel
        panel.SetStatus(text)
    try {
        WinGetClientPos &wx, &wy, , &wh, WIN
        x := wx + 10, y := wy + wh * 0.4
    }
    ToolTip "Fisch: " text "`nF1 start  F2 pause  F3 stop", x, y
}

; Saves the lower part of the game as a picture, so that the user can pick the colours of the bar
; from it in peace. Works while the macro runs and while the user reels by hand.
SavePicture() {
    if !WinActive(WIN)
        return Status("F6 works only with Roblox in front")
    UpdateSize(), area := Grab(PICTURE), area.Shot()
    if SaveBmp(area, A_ScriptDir "\FischBar.bmp") && panel
        panel.NewPicture()
    Status("Picture saved. Open Minigame > Bar colours")
}
global PICTURE := [0.06, 0.25, 0.94, 0.92]       ; what F6 saves; the window knows its heights too
; Reads the saved picture with colours that are not saved yet. For the window.
TestLook(m, file := A_ScriptDir "\FischBar.bmp") {
    global cw, ch
    if !look := PickedLook(m)
        return ""
    try pic := SavedPicture(A_ScriptDir "\FischBar.bmp")
    catch
        return ""
    was := [cw, ch], cw := pic.w / (PICTURE[3] - PICTURE[1]), ch := pic.h / (PICTURE[4] - PICTURE[2])
    if two := HasProp(rodPlay, "TRACKS")         ; Bellona's Waraxe: the left one
        zone := rodPlay.TRACKS[1], zone := [zone[1], 0.8555 + (look.dy - 33) / 1080, zone[3], 0.8555 + (look.dy + 33) / 1080]
    else
        zone := LookZone(look)
    pic.Crop(zone), ReadLook(pic, look, &fish, &left, &right, &arrow)
    w := zone[3] - zone[1], Place(x) => x = "" ? "" : (zone[1] + x * w - PICTURE[1]) / (PICTURE[3] - PICTURE[1])
    cw := was[1], ch := was[2]
    return {left: Place(left), right: Place(right), fish: Place(fish), wide: left = "" ? 0 : right - left}
}
class SavedPicture {
    __New(file) => (this.raw := FileRead(file, "RAW"), this.full := NumGet(this.raw, 18, "Int"), this.w := this.full, this.h := this.high := NumGet(this.raw, 22, "Int"), this.x := this.y := 0)
    Crop(r) {                                    ; from now on only this part of the game
        this.x := Round((r[1] - PICTURE[1]) * cw), this.y := Round((r[2] - PICTURE[2]) * ch)
        this.w := Round((r[3] - r[1]) * cw), this.h := Min(Round((r[4] - r[2]) * ch), this.h - this.y)
    }
    Px(x, y) => NumGet(this.raw, 54 + ((this.high - 1 - y - this.y) * this.full + x + this.x) * 4, "UInt") & 0xFFFFFF
}
SaveBmp(area, file) {
    size := area.w * area.h * 4, head := Buffer(54, 0)
    NumPut("UShort", 0x4D42, "UInt", 54 + size, head), NumPut("UInt", 54, "UInt", 40, "Int", area.w, "Int", area.h, "UShort", 1, "UShort", 32, "UInt", 0, "UInt", size, head, 10)
    try {
        f := FileOpen(file, "w"), f.RawWrite(head)
        loop area.h                              ; BMP files start with the bottom row
            f.RawWrite(area.bits + (area.h - A_Index) * area.w * 4, area.w * 4)
        f.Close()
        return true
    }
    return false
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
    for r in [BarZone(), R_POWER] {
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
