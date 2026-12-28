; Plays the main loop without a game: screen, mouse and keyboard are replaced by a small script of
; events. Checks shaking, UI navigation, pause and the wait after a catch. Prints one line per check:
;   AutoHotkey64.exe /ErrorStdOut tests\loop.ahk | more
#Requires AutoHotkey v2.0
#SingleInstance Off
src := StrReplace(FileRead(A_ScriptDir "\..\FischMacro.ahk"), "`r")
Part(from, to) => SubStr(src, i := InStr(src, from), InStr(src, to, , i) - i)
body := Part("`nMainLoop() {", "`nResetRod() {") Part("`nCast() {", "`n; Waits for the power bar (Instant)")
    . Part("`nShake(deadline) {", '`n; Returns "nothing" if marker')
    . StrReplace(Part("`nReel() {", "`n; Reads one row"), "`nReel() {", "`nRealReel() {")
    . Part("`nclass ReelController {", "`n}`n") "`n}`n"
body := RegExReplace(body, 'm)^( +)Send ', "$1Sent ")
body := StrReplace(body, "WinActive(WIN)", "focus")
test := '
(
#Requires AutoHotkey v2.0
#SingleInstance Off
OnError((e, *) => (FileAppend("ERROR " e.Message " " e.Extra " line " e.Line "``n", "*"), ExitApp(2)))
SetTimer(() => (FileAppend("ERROR took too long``n", "*"), ExitApp(3)), -60000)
global running, paused, focus, SHAKING, NAV_KEY := "\", CAST_MODE := "Instant", SHAKE_MAX := 1500, STALL_MS := 700, SHAKE_GAP := 60
global CAST_SETTLE := 100, CAST_HOLD := 50, cw := 1920, ch := 1080, WIN := "", looping := false, navOn, fails := 0, panel := "", fights := 0
global waited, catchPause, pauseOk, pauseSettled, barSeen, did, nav, fightAt, fightUntil, down, casts, plan, bad := 0, again := false
Sent(keys) {
    global nav, did
    if keys = "{" NAV_KEY "}"
        nav := !nav, did .= nav ? "[" : "]"
    else
        did .= keys = "{Enter}" ? (nav ? "e" : "E") : keys       ; E = Enter without navigation
}
PressKeys(keys) => Active() ? Sent(keys) : 0
Active() => running && !paused && focus
MouseHold(d) {
    global down := d
}
MoveTo(x, y) => 0
UpdateSize() => 0
Status(t) => 0
Note(t) => 0
TrackLook() => ""
Nap(ms) {
    end := A_TickCount + ms // 20
    while A_TickCount < end && Active()
        Sleep 5
    return Active()
}
class PowerBar {
    NoteScenery() => 0
}
WaitPowerBar(m) {                                ; each cast takes its turn from the plan
    global barSeen, fightAt, casts, did
    casts++, did .= "c", step := casts <= plan.Length ? plan[casts] : "stop"
    if step = "stop" {
        global running := false
        return false
    }
    barSeen := step != "nobar", fightAt := step = "nobar" || step = "miss" ? 0 : A_TickCount + step
    return true
}
FishVisible() => fightAt && A_TickCount >= fightAt
Reel() {
    global fightAt := 0, did, again
    did .= nav ? "R!" : "R"
    if again
        again := false, fightAt := A_TickCount
    return "ok"
}
ResetRod() {
    global did
    did .= "r"
}
Run1(mode, steps, extra := "") {
    global
    running := true, paused := false, focus := true, SHAKING := mode, plan := steps, did := "", nav := navOn := false
    fightAt := 0, casts := 0, waited := false, catchPause := pauseOk := 2000, pauseSettled := false, barSeen := false
    if extra
        SetTimer extra, -400
    MainLoop()
    return did
}
Check(name, ok) {
    global bad += !ok
    FileAppend (ok ? "ok    " : "WRONG ") name "``n", "*"
}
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
    global paused := false
}
l := Run1("Shake", ["miss", 300], PauseIt)
Check("Pause while shaking: navigation off during the pause: " l, !InStr(l, "E", true) && !InStr(l, "R!") && !nav)
l := Run1("Disabled", [100, 100, "nobar", 100, 100])
Check("Wait after a catch: one failed cast, repeated at once, then " catchPause " ms: " l, catchPause = 2000 && l = "cRcRccRcRc")
again := true, l := Run1("Disabled", [100])
Check("A fight that is still open teaches nothing about the wait: " l, l = "cRRc" && catchPause = 2000)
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
