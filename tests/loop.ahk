; Plays the main loop without a game: screen, mouse and keyboard are replaced by a small script of
; events. Checks casting, shaking, UI navigation, pause, exit and the wait after a catch. Prints one line per check:
;   AutoHotkey64.exe /ErrorStdOut tests\loop.ahk | more
#Requires AutoHotkey v2.0
#SingleInstance Off
src := StrReplace(FileRead(A_ScriptDir "\..\FischMacro.ahk"), "`r")
Part(from, to) => SubStr(src, i := InStr(src, from), InStr(src, to, , i) - i)
body := Part("`nMainLoop() {", "`nResetRod() {") Part("`nCast() {", "`nWaitPowerBar(meter) {")
    . StrReplace(Part("`nResetRod() {", "`nCast() {"), "`nResetRod() {", "`nRealResetRod() {")
    . StrReplace(Part("`nNap(ms) {", "`nUpdateSize() {"), "`nNap(ms) {", "`nRealNap(ms) {")
    . Part("`nShake(deadline) {", '`n; Returns "nothing" if marker')
    . StrReplace(Part("`nReel() {", "`n; Reads one row"), "`nReel() {", "`nRealReel() {")
    . Part("`nclass ReelController {", "`n}`n") "`n}`n"
body := RegExReplace(body, 'm)^( +)Send ', "$1Sent ")
body := StrReplace(StrReplace(body, "WinActive(WIN)", "focus"), "WinExist(WIN)", "gameId")
body := StrReplace(body, "WinWaitActive(WIN, , 0.5)", "Sleep(0)")
test := '
(
#Requires AutoHotkey v2.0
#SingleInstance Off
#Warn All, StdOut
#Warn LocalSameAsGlobal, Off
OnError((e, *) => (FileAppend("ERROR " e.Message " " e.Extra " line " e.Line "``n", "*"), ExitApp(2)))
SetTimer(() => (FileAppend("ERROR took too long``n", "*"), ExitApp(3)), -60000)
global dodge := false, running := false, paused := false, focus := true, SHAKING := "", NAV_KEY := "\", CAST_MODE := "Instant", SHAKE_MAX := 1500, STALL_MS := 700, SHAKE_GAP := 60
global CAST_SETTLE := 100, CAST_HOLD := 50, INSTANT_HOLD := 50, SMART_WAIT := 600, cw := 1920, ch := 1080, WIN := "", looping := false, fails := 0, panel := "", fights := 0
global navOn := false, navWin := 0, gameId := 1, canFocus := true, SAVE_FILE := A_ScriptFullPath ".ini", held := false, MAX_RESETS := 5, ROD_SLOT := "1"
global waited := false, catchPause := 2000, pauseOk := 2000, pauseSettled := false, barSeen := false, shook := false
global did := "", said := "", nav := false, fightAt := 0, down := false, casts := 0, plan := [], step := "", meters := 0, bad := 0, again := false
global downAt := 0, upAt := 0, holds := [], presses := [], offMeanwhile := false, afterCatch := "", alerted := ""
Sent(keys) {
    global nav, did
    if keys = "{" NAV_KEY "}" {
        nav := !nav, did .= nav ? "[" : "]"
        if nav
            presses.Push(A_TickCount - upAt)     ; ms from letting go of the cast to the first Enter
    } else
        did .= keys = "{Enter}" ? (nav ? "e" : "E") : keys       ; E = Enter without navigation
}
PressKeys(keys) => Active() ? Sent(keys) : 0
Active() => running && !paused && focus
MouseHold(d) {                                   ; a press casts, and takes its turn from the plan
    global down, downAt, upAt, casts, did, step, fightAt, running
    if d = down || d && !Active()
        return
    down := d
    if !IsObject(plan)
        return
    if d {
        downAt := A_TickCount, fightAt := 0, casts++, did .= "c", step := casts <= plan.Length ? plan[casts] : "stop"
        if step = "stop"
            running := false
    } else {
        upAt := A_TickCount, holds.Push(upAt - downAt)
        fightAt := IsNumber(step) ? upAt + step : 0
    }
}
MoveTo(x, y) => 0
UpdateSize() => 0
Status(t) {
    global said
    if !InStr(said, t ";")
        said .= t ";"
}
Note(t) => 0
TrackLook() => ""
ShowState() => 0
Alert(t) {
    global alerted := t
}
ToGame() {
    global focus
    if canFocus
        focus := true
}
Nap(ms) => RealNap(down ? ms : ms // 20)         ; the cast is held in real time, other waits are cut short
class PowerBar {
    __New() {
        global meters += 1
    }
    NoteScenery() => 0
}
WaitPowerBar(m) {                                ; Perfect only; a "nobar" turn shows none
    global barSeen := step != "nobar"
    return true
}
FishVisible() => fightAt && A_TickCount >= fightAt
Reel() {
    global fightAt := 0, did, again
    did .= nav ? "R!" : "R"
    if again
        again := false, fightAt := A_TickCount
    if afterCatch
        SetTimer afterCatch, -20
    return "ok"
}
ResetRod() {
    global did
    did .= "r"
}
Run1(mode, steps, extra := "", after := 400) {
    global
    running := true, paused := false, focus := true, SHAKING := mode, plan := steps, did := said := "", nav := navOn := false
    fightAt := 0, casts := 0, waited := false, catchPause := pauseOk := 2000, pauseSettled := false, barSeen := false
    shook := false, holds := [], presses := [], meters := 0, offMeanwhile := false
    if extra
        SetTimer extra, -after
    MainLoop()
    return did
}
Check(name, ok) {
    global bad += !ok
    FileAppend (ok ? "ok    " : "WRONG ") name "``n", "*"
}
Times(list) {
    text := ""
    for t in list
        text .= t " "
    return Trim(text)
}
About(t, ms) => t >= ms - 15 && t <= ms + 90
l := Run1("Disabled", [300, 300])
Check("Disabled presses no key at all: " l, l = "cRcRc")
l := Run1("Shake", [400, 400])
Check("Shake: navigation on, Enter, off again before reeling: " l, RegExMatch(l, "^c\[e+\]Rc\[e+\]Rc$"))
l := Run1("Shake", ["miss", 300])
Check("Shake without a fish: off again, then a reset: " l, RegExMatch(l, "^c\[e+\]rc\[e+\]Rc$"))
l := Run1("Disabled", ["miss", 200])
Check("Disabled without a fish: a reset: " l, l = "crcRc")
Away() {
    global focus := false
    SetTimer Back, -300
}
Back() {
    global focus := true
}
l := Run1("Shake", ["miss", 300], Away)
Check("Focus lost while shaking: navigation is not left the wrong way round: " l, !InStr(l, "E", true) && !InStr(l, "R!") && !nav)
PauseIt() {
    global paused := true
    SetTimer Resume1, -300
}
Resume1() {
    global paused := false, offMeanwhile := !nav && !down
}
l := Run1("Shake", ["miss", 300], PauseIt)
Check("Pause while shaking: navigation off during the pause: " l, !InStr(l, "E", true) && !InStr(l, "R!") && !nav && offMeanwhile)

; Smart: the reel bar is looked for first. A turn of N = the bar comes N ms after the cast; the wait
; starts CAST_SETTLE (100) after it and lasts SMART_WAIT (600), after a shaken cast half of that.
l := Run1("Smart", [100, 150])
Check("Smart, bar at once: no key: " l, l = "cRcRc" && said = "Casting;Waiting for the fish;Waiting for the catch;")
l := Run1("Smart", [650])
Check("Smart, bar just before the wait is over: no key: " l, l = "cRc")
l := Run1("Smart", [900])
Check("Smart, no bar: Enter until it shows, navigation off before reeling: " l, RegExMatch(l, "^c\[e+\]Rc$") && InStr(said, "Waiting for the fish;Shaking;"))
Check("Smart starts pressing when the wait is over: " Times(presses), presses.Length = 1 && About(presses[1], 700))
l := Run1("Smart", [900, 900, 200, 900])
Check("Smart, shake needed and then not: " l, RegExMatch(l, "^c\[e+\]Rc\[e+\]RcRc\[e+\]Rc$"))
Check("Smart, half the wait after a shaken cast, the full one after a bar that came by itself: " Times(presses)
    , presses.Length = 3 && About(presses[1], 700) && About(presses[2], 400) && About(presses[3], 700))
l := Run1("Smart", [150, 900])
Check("Smart, shake not needed and then needed: " l, RegExMatch(l, "^cRc\[e+\]Rc$") && presses.Length = 1 && About(presses[1], 700))
l := Run1("Smart", ["miss", 150])
Check("Smart, no bar at all: navigation off, then a reset: " l, RegExMatch(l, "^c\[e+\]rcRc$") && !nav)
l := Run1("Smart", ["miss", 150], Away, 900)
Check("Smart, focus lost while shaking: " l, RegExMatch(l, "^c\[e+\]cRc$") && !nav)
l := Run1("Smart", ["miss", 150], PauseIt, 900)
Check("Smart, pause while shaking: " l, RegExMatch(l, "^c\[e+\]cRc$") && !nav && offMeanwhile)

; Exit and Reload (also Stop in the window) while shaking. The window has the focus then.
FromWindow() {
    global focus := false, running
    NavOff()
    running := false
}
Saved() => IniRead(SAVE_FILE, "State", "NavOn", "")
l := Run1("Shake", ["miss"], FromWindow)
Check("Exit while shaking: the game comes to the front and navigation goes off: " l, RegExMatch(l, "^c\[e+\]$") && !nav && Saved() = "")
canFocus := false, l := Run1("Shake", ["miss"], FromWindow)
Check("Exit while shaking, the game does not come to the front: remembered: " l, nav && Saved() = gameId)
canFocus := focus := true, navOn := false, navWin := 0, did := ""
NavRestore(), NavMode(false)
Check("At the next start it is switched off and forgotten: " did, did = "]" && !nav && Saved() = "")
canFocus := false, l := Run1("Shake", ["miss"], FromWindow)
canFocus := focus := true, navOn := false, navWin := 0, did := "", gameId := 2
NavRestore(), NavMode(false)
Check("Not carried over to a restarted Roblox: " did, did = "" && !navOn)
navOn := true, navWin := 1
NavMode(false)
Check("Nor while the macro stays open: " did, did = "" && !navOn)

; Reset after a stall
running := focus := true, paused := false, plan := "", did := "", fails := 0, SHAKING := "Smart"
navOn := true, navWin := gameId, focus := false
RealResetRod()
Check("Reset: no rod key while navigation is on: " did, did = "" && navOn)
focus := true, nav := true
RealResetRod()
Check("Reset switches navigation off before the rod key: " did, SubStr(did, 1, 1) = "]" && !navOn)
for mode in ["Instant", "Timed"] {
    CAST_MODE := mode, fails := 0, did := "", barSeen := false
    RealResetRod(), one := did, did := ""
    RealResetRod()
    Check("Reset, " mode " tries the rod key twice and once in turn: " one " " did, one = "11" && did = "1")
}
CAST_MODE := "Instant", fails := MAX_RESETS, running := true
RealResetRod()
Check("Too many resets: stops, and the help names no power bar", !running && InStr(alerted, "slot 1") && InStr(alerted, "hold") && InStr(alerted, "navigation") && !InStr(alerted, "power bar"))

; Instant and Timed hold the button for their own time and never look for the power bar
INSTANT_HOLD := 200, CAST_HOLD := 350
l := Run1("Disabled", [100])
Check("Instant never looks for the power bar", meters = 0)
Check("Instant holds for INSTANT_HOLD: " Times(holds), holds.Length && About(holds[1], 200) && !down)
CAST_MODE := "Timed", l := Run1("Disabled", [100])
Check("Timed holds for CAST_HOLD: " Times(holds), meters = 0 && holds.Length && About(holds[1], 350) && !down)
INSTANT_HOLD := 600, l := Run1("Disabled", [100])
Check("INSTANT_HOLD does not change Timed: " Times(holds), holds.Length && About(holds[1], 350))
CAST_MODE := "Instant"
l := Run1("Disabled", ["miss", 100], PauseIt, 200)
Check("Pause while holding the button: let go: " Times(holds), holds.Length = 3 && holds[1] < 300 && offMeanwhile && !down)
l := Run1("Disabled", ["miss", 100], Away, 200)
Check("Focus lost while holding the button: let go: " Times(holds), holds.Length = 3 && holds[1] < 300 && !down)
INSTANT_HOLD := CAST_HOLD := 50

; The wait after a catch. Instant and Timed go by whether the next cast led to a fight.
for mode in ["Instant", "Timed"] {
    CAST_MODE := mode, l := Run1("Disabled", [100, 100, 100, 100])
    Check(mode ", wait after a catch gets shorter after fights: " catchPause " ms", catchPause = 1400 && pauseOk = 1600)
    l := Run1("Disabled", [100, 100, "miss", 100, 100])
    Check(mode ", and goes back after a cast without a fight: " l " " catchPause " ms", catchPause = 2000 && pauseSettled && l = "cRcRcrcRcRc")
}
CAST_MODE := "Instant", l := Run1("Smart", [100, 100, "miss", 100])
Check("The same with Smart: " catchPause " ms", catchPause = 2000 && pauseSettled)
waited := true, pauseSettled := false, catchPause := pauseOk := 600
Check("A failed cast at a wait that has worked teaches nothing", LearnPause(false) && !pauseSettled && catchPause = 600)
afterCatch := PauseIt, l := Run1("Disabled", [100, 100]), afterCatch := ""
Check("A pause teaches nothing about the wait: " catchPause " ms", catchPause = 2000 && !pauseSettled)
CAST_MODE := "Perfect", l := Run1("Disabled", [100, 100, "nobar", 100, 100])
Check("Perfect: one cast without a power bar, repeated at once, then " catchPause " ms: " l, catchPause = 2000 && l = "cRcRccRcRc" && meters > 0)
CAST_MODE := "Instant"
again := true, l := Run1("Disabled", [100])
Check("A fight that is still open teaches nothing about the wait: " l, l = "cRRc" && catchPause = 2000)
plan := ""
; The real Reel() with a made-up track: the bar shows all the time, the marker only from "from" to "to" seconds.
global BAR_SKINS := [1], skinSeen := 1, barWidth := "", CONTROL := 0, END_MS := 700, BAR_ACCEL := 1.0, REEL_LAG := 40, BRAKE := 0.65
global rodPlay := ReelController, markFrom := 0, markTo := 0, reelStart := 0
Clamp(v, lo, hi) => Max(lo, Min(hi, v))
Clock() => A_TickCount / 1000
Pause1() => Sleep(5)
BarZone() => 0
class Grab {
    __New(zone) => 0
    Shot() => this.t := Clock()
}
ReadTrack(area, skin, &fish, &left, &right, &arrow) {
    t := Clock() - reelStart, left := 0.35, right := 0.65, arrow := ""
    fish := t >= markFrom && t < markTo ? 0.5 + 0.02 * Sin(9 * t) : ""
}
class Stretchy extends ReelController {
    Stretch := true
}
for kind in [ReelController, Stretchy]
    for name, mark in Map("bar without a marker is no fight", [9, 9, "nothing"], "marker comes late", [0.3, 1.8, "ok"]) {
        rodPlay := kind, markFrom := mark[1], markTo := mark[2], barWidth := "", running := focus := true, paused := false
        reelStart := Clock(), l := RealReel()
        Check("Reeling, " kind.Prototype.__Class ", " name ": " l, l = mark[3] && !down)
    }
FileAppend bad ? bad " WRONG``n" : "all ok``n", "*"
ExitApp bad ? 1 : 0

)' body
temp := A_Temp "\fisch_loop_test_" A_TickCount ".ahk"
FileAppend test, temp, "UTF-8"
code := RunWait(A_ComSpec ' /c ""' A_AhkPath '" /ErrorStdOut "' temp '" > "' temp '.txt" 2>&1"', , "Hide")
FileAppend FileRead(temp ".txt"), "*"
FileDelete temp "*"
ExitApp code
