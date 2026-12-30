; Checks the profiles and the settings window without showing it. No game and no input needed:
;   AutoHotkey64.exe /ErrorStdOut ui\test_ui.ahk | more
#Requires AutoHotkey v2.0
#SingleInstance Off
#Warn All, StdOut
#Warn LocalSameAsGlobal, Off
#NoTrayIcon
Persistent false
#Include SettingsUI.ahk
OnError((e, *) => (Out("ERROR " e.Message " " e.Extra " line " e.Line " " e.File "`n" e.Stack), Clean(), ExitApp(2)))
SetTimer(() => ExitApp(3), -60000)
global bad := 0, INI := A_Temp "\fisch_ui_test_" ProcessExist() ".ini", PA := "Pinion's Aria", LS := "Lemonade Serenade"
Out(text) => FileAppend(text "`n", "*")
Clean() {
    for end in ["", ".tmp"]
        try FileDelete INI end
}
Eq(what, got, want) {                            ; same value and same type
    global bad
    good := Type(got) = Type(want) && got == want
    bad += !good
    Out((good ? "ok     " : "WRONG  ") what (good ? "" : ": got " Type(got) " <" String(got) ">, expected " Type(want) " <" String(want) ">"))
}
Same(what, a, b) {                               ; two maps
    diff := a.Count = b.Count ? "" : "count "
    for key, v in b
        if !a.Has(key) || Type(a[key]) != Type(v) || !(a[key] == v)
            diff .= key " "
    Eq(what, diff, "")
}
Fresh(text := "", enc := "UTF-16") {
    Clean()
    if text != ""
        FileAppend text, INI, enc
    Profiles.Init(INI)
}

; --- Including the file does nothing ---
windows := 0
DetectHiddenWindows true
for h in WinGetList("ahk_pid " ProcessExist())
    windows += WinGetClass(h) = "AutoHotkeyGUI"
DetectHiddenWindows false
Eq("include opens no window", windows, 0)
Eq("include touches no file", Profiles.File, "")
code := FileRead(A_LineFile "\..\SettingsUI.ahk"), stray := ""
loop parse code, "`n", "`r"
    if A_LoopField != "" && !RegExMatch(A_LoopField, "^(\s|;|\}|class \w+ \{$|#Requires )")
        stray .= A_LoopField "|"
Eq("only classes at the top level", stray, "")
Eq("no hotkeys", RegExMatch(code, "m)^\s*[^;`"\s]*::|\bHotkey\b\s*\(?`""), 0)

; --- Missing file and defaults ---
Fresh()
Eq("missing file is created", !!FileExist(INI), true)
Eq("29 built-ins", Profiles.Names().Length, 29)
Eq("all of them are saved", Profiles.Names(true).Length, 29)
Eq("default profile", Profiles.Current(), LS)
for row in [[LS, 0.2], [PA, 0.0], ["Tranquility Rod", 0.15], ["Dreambreaker", 0.23], ["Requiem", 0.1], ["MiguRod", 0.101], ["Castbound", 0.14], ["Remembrance", -0.1], ["Tryhard Rod", -0.37], ["Bellona's Waraxe", 0.2], ["Other rod", 0.0]] {
    m := Profiles.Get(row[1])
    Eq("Shaking of " row[1], m["Shaking"], "Smart"), Eq("Control of " row[1], m["Control"], row[2])
    Eq("Rod of " row[1], m["Rod"], row[1] = "Other rod" ? "" : row[1])
}
config := Map("Rod", LS, "Control", 0.2, "Shaking", "Smart", "SmartWait", 2000, "CastMode", "Instant", "InstantHold", 300, "CastHold", 1000, "ReleaseLead", 85, "AutoLead", 1
    , "ReelLag", 40, "BarAccel", 1.0, "Brake", 0.65, "CatchPause", 2000, "StallMs", 15000, "ShakeMax", 40000, "MaxResets", 5
    , "RodSlot", "1", "ActionKey", "Shift", "Colours", "Recommended", "OwnTolerance", 14, "OwnBar", "", "OwnFish", "", "OwnGame", "", "OwnBarY", 0, "OwnFishY", -22, "NavKey", "\", "Lamprey", 0, "LogOn", 1, "AutoSave", 1)
Same("all keys and types", Profiles.Get(), config)

; --- Saving ---
mine := Map("Control", 0.35, "Shaking", "Shake", "SmartWait", 1500, "CastMode", "Timed", "InstantHold", 250, "CastHold", 750, "ReleaseLead", 120, "AutoLead", 0
    , "ReelLag", 55, "BarAccel", 1.25, "Brake", 0.55, "CatchPause", 1800, "StallMs", 20000, "ShakeMax", 60000, "MaxResets", 9
    , "RodSlot", "3", "ActionKey", "Right click", "Colours", "Own", "OwnTolerance", 9, "OwnBar", "FF00AA,12AB9F", "OwnFish", "102030", "OwnGame", "00FF10", "OwnBarY", -33, "OwnFishY", 21, "NavKey", "#", "Lamprey", 1, "LogOn", 0, "AutoSave", 0)
for key, v in mine {                             ; one at a time: nothing else may change
    want := Profiles.Get(PA), want[key] := v
    Profiles.Save(PA, Map(key, v)), Same("save and load " key, Profiles.Get(PA), want)
}
Eq("the auto-save box is shared", Profiles.Get("Requiem")["AutoSave"], 0)
Eq("other rods keep their settings", Profiles.Get("Requiem")["CastHold"], 1000)
Eq("the navigation key is shared", Profiles.Get("Requiem")["NavKey"], "#")
Eq("the log switch is shared", Profiles.Get("Requiem")["LogOn"], 0)
Eq("choose a rod with an apostrophe", Profiles.Select(PA) && Profiles.Current(), PA)
want := Profiles.Get(PA), Profiles.Init(INI)
Same("a second start keeps the values", Profiles.Get(PA), want)
Eq("a second start keeps the choice", Profiles.Current(), PA)
Profiles.Save(PA, Map("CastHold", 5, "Control", "x", "NavKey", ""))
Same("wrong values are not saved", Profiles.Get(PA), want)
for key in StrSplit("``;\`"'=[]{}^+!#%&,./-~a?") {
    Profiles.Save(PA, Map("NavKey", key))
    Eq("navigation key " key, Profiles.Get(LS)["NavKey"], key)
}
Profiles.Save(PA, Map("NavKey", "A")), Profiles.Save(PA, Map("NavKey", "a"))
Eq("navigation key keeps its case", Profiles.Get()["NavKey"], "a")
Eq("comma as decimal point", (Profiles.Check("Control", "0,15", &v), v), 0.15)

; --- Add, duplicate, delete, reset ---
Eq("duplicate", Profiles.Add("Aria + bait", PA), true)
want := Profiles.Get(PA), Same("the copy has the same settings", Profiles.Get("Aria + bait"), want)
Eq("the copy plays the same rod", Profiles.Get("Aria + bait")["Rod"], PA)
Eq("add with a new name", Profiles.Add("Plain rod"), true)
Eq("a new profile has normal reeling", Profiles.Get("Plain rod")["Rod"], "")
accents := 'Vara M' Chr(0xE1) 'gica "2" = ' Chr(0x1F41F)
Eq("name with accents, quotes and =", Profiles.Add(accents, PA) && Profiles.Select(accents) && Profiles.Current(), accents)
for name in ["", "  ", "aria + BAIT", LS, "a]b", "a`nb", "12345678901234567890123456789012345678901"]
    Eq("refused name <" StrReplace(name, "`n", "\n") ">", Profiles.Add(name, PA), false)
Eq("built-ins cannot be deleted", Profiles.Remove(PA), false)
Eq("delete the current profile", Profiles.Remove(accents), true)
Eq("then the default is chosen", Profiles.Current(), LS)
Eq("two own profiles left", Profiles.Names().Length, 31)
Profiles.ResetToDefaults(PA), m := Profiles.Get(PA)
Eq("reset Shaking", m["Shaking"], "Smart"), Eq("reset hold time", m["CastHold"], 1000), Eq("reset keeps the shared key", m["NavKey"], "a")
Eq("unknown name", Profiles.Save("nope", Map()) || Profiles.Select("nope") || Profiles.Remove("nope"), 0)

; --- A file from before Smart and the fixed hold: the choice stays, new settings get their defaults ---
Fresh("[Rod:" PA "]`nShaking=Disabled`n[Rod:Tranquility Rod]`nShaking=Shake`n")
Eq("a saved Disabled stays", Profiles.Get(PA)["Shaking"], "Disabled"), Eq("a saved Shake stays", Profiles.Get("Tranquility Rod")["Shaking"], "Shake")
Eq("new settings are filled in", Profiles.Get(PA)["SmartWait"] " " Profiles.Get(PA)["InstantHold"], "2000 300")

; --- Damaged files ---
Fresh("[General]`nNavKey=abc`nLogOn=maybe`nCurrent=gone`n[Rod:" PA "]`nRod=xx`nControl=9`nShaking=yes`nCastMode=`nCastHold=-1`n"
    . "ReleaseLead=1.5`nAutoLead=7`nReelLag=nan`nBarAccel=0`nBrake=--`nCatchPause=99999999999999999999`nStallMs`nShakeMax= `nMaxResets=0`nRodSlot=12`n")
want := config.Clone(), want["Rod"] := PA, want["Control"] := 0.0
Same("wrong values become defaults", Profiles.Get(PA), want)
Eq("unknown current profile", Profiles.Current(), LS)
Fresh("[Rod:" PA "]`nBrake=0.4`n")
Eq("a cut-off section keeps what it has", Profiles.Get(PA)["Brake"], 0.4)
Fresh("[Rod:Vara M" Chr(0xE1) "gica]`nBrake=0.4`n", "UTF-8")
Eq("saved as UTF-8 by an editor", Profiles.Get("Vara M" Chr(0xE1) "gica")["Brake"], 0.4)
Fresh("[Rod:Vara M" Chr(0xE1) "gica]`nBrake=0.4`n", "CP1252")
Eq("old ANSI file", Profiles.Get("Vara M" Chr(0xE1) "gica")["Brake"], 0.4)
Clean(), junk := Buffer(3001)
loop 3001
    NumPut("UChar", Mod(A_Index * 7919, 256), junk, A_Index - 1)
f := FileOpen(INI, "w", "CP0"), f.RawWrite(junk), f.Close(), Profiles.Init(INI)
Same("a file full of rubbish", Profiles.Get(), config)
Profiles.Save(LS, Map("CastHold", 1234))
Eq("and it can be saved to", Profiles.Get()["CastHold"], 1234)

; --- The window, never shown ---
Fresh()
calls := [], Log(name) => (args*) => calls.Push([name, args*])
ui := SettingsUI({Start: Log("Start"), Pause: Log("Pause"), Stop: Log("Stop"), Overlay: Log("Overlay"), OpenLog: Log("OpenLog"), Changed: Log("Changed"), Exit: Log("Exit")})
nav := ui.fields["NavKey"], hold := ui.fields["CastHold"], wait := ui.fields["SmartWait"], TR := "Tranquility Rod"
Last() => calls.Length ? calls[calls.Length] : ["none"]
Choose(name) {
    for n in ui.names
        if n = name
            ui.Choose(A_Index)
}
Press(text) {                                    ; what a click on that button does
    for , b in ui.drawn
        if b.HasOwnProp("action") && b.text = text && Shown(b.ctrl)
            return b.action.Call()
    Eq("button " text, "missing", "")
}
Shown(c) => c.Visible && (c.Gui.Hwnd = ui.gui.Hwnd || c.Gui.Hwnd = ui.pages[ui.page].gui.Hwnd)
Note(text) => ui.drawn[ui.note.Hwnd].text = text
Type_(f, text) => (f.edit.Value := text, ui.Flush())
Eq("building it calls nothing", calls.Length, 0)
Eq("window is hidden", !!DllCall("IsWindowVisible", "Ptr", ui.gui.Hwnd), false)
ui.Show("Hide"), DetectHiddenWindows(true), WinGetPos(&x, &y, &w, &h, ui.gui), DetectHiddenWindows(false), MonitorGetWorkArea(MonitorGetPrimary(), &l, &t, &r, &b)
Eq("it comes up whole and in the middle of the screen", x >= l && y >= t && x + w <= r && y + h <= b && Abs(x + w / 2 - (l + r) / 2) < 5, 1)
Eq("and is still hidden", !!DllCall("IsWindowVisible", "Ptr", ui.gui.Hwnd), false)
used := "Rod "
for list in [ui.fields, ui.lists]
    for key in list
        used .= key " "
for , b in ui.drawn
    used .= b.HasOwnProp("is") ? b.is " " : ""
missing := "", used .= "OwnBar OwnFish OwnGame OwnBarY OwnFishY "     ; the colour picker sets these, see below
for key in Profiles.Spec
    missing .= InStr(used, key " ") ? "" : key " "
Eq("every setting has a control", missing, "")

ui.Turn("Shake"), Choose(TR)
Eq("choosing a rod tells the macro", Last()[1] = "Changed" && Last()[2]["Rod"], TR)
Eq("Smart shows key and wait", Shown(nav.edit) + Shown(wait.edit) + Shown(ui.fields["ShakeMax"].edit), 3)
ui.Pick("Shaking", "Shake"), Eq("Shake hides the wait only", Shown(nav.edit) + 2 * Shown(wait.edit), 1)
ui.Pick("Shaking", "Disabled"), Eq("Disabled hides all", Shown(nav.edit) + Shown(wait.edit) + Shown(ui.fields["ShakeMax"].edit), 0)
Eq("saved to the rod at once", Profiles.Get(TR)["Shaking"] " " Last()[2]["Shaking"], "Disabled Disabled")
ui.Pick("Shaking", "Shake"), nav.edit.Value := ""
Eq("empty key stops the start", ui.Ready(), false), Eq("and says why", nav.note.Text, "Type the key here.")
Type_(nav, "ab"), Eq("two characters", nav.note.Text, "Type only one character."), Eq("the message has room", Shown(nav.note), 1)
n := calls.Length, Press("Start"), Eq("Start does not run with an error", calls.Length, n)
nav.edit.Value := "``", Eq("a good key is accepted", ui.Ready(), true), Eq("and saved", Profiles.Get()["NavKey"], "``")
Eq("the message is gone", nav.note.Text (Shown(nav.note) ? "x" : ""), "")
nav.edit.Value := "", ui.Pick("Shaking", "Disabled"), Eq("a hidden wrong key does not matter", ui.Ready(), true)
ui.Pick("Shaking", "Smart"), Eq("and the old one comes back", nav.edit.Value, "``")
ui.Turn("Cast"), S(key) => Shown(ui.fields[key].edit)
Eq("Instant shows its hold time", S("InstantHold") S("CastHold") S("ReleaseLead"), "100")
ui.Pick("CastMode", "Timed"), Eq("Timed", S("InstantHold") S("CastHold") S("ReleaseLead"), "010")
ui.Pick("CastMode", "Perfect"), Eq("Perfect", S("InstantHold") S("CastHold") S("ReleaseLead"), "011")
Press("Learn the release delay from each cast"), Eq("tick box", Profiles.Get()["AutoLead"], 0)
ui.fields["StallMs"].edit.Value := "3", Eq("range is checked", ui.Ready(), false)
Eq("range is explained", ui.fields["StallMs"].note.Text, "Use a whole number, 5000 to 120000."), Eq("the page with the error is shown", ui.page, "General")
Choose(PA), Eq("a wrong field is not dropped silently", ui.ask " " Profiles.Current(), "Leave " TR), Eq("it cannot be saved", !!ui.yes.Visible, false)
Press("Cancel"), Type_(ui.fields["StallMs"], "20000"), Eq("typed value is saved", Profiles.Get()["StallMs"], 20000)

; --- Profiles ---
Eq("delete is off for built-ins", !!ui.Delete.Enabled, false)
ui.Question("Copy"), ui.name.edit.Value := LS, Press("Create"), Eq("name in use", ui.drawn[ui.nameNote.Hwnd].text, "There is already a profile with this name.")
ui.name.edit.Value := "My copy", Press("Create"), Eq("copy made and chosen", Profiles.Current(), "My copy")
Eq("with the same settings", Last()[2]["StallMs"], 20000), Eq("delete is on", !!ui.Delete.Enabled, true)
ui.Question("Reset"), Press("Reset"), Eq("reset", Last()[2]["StallMs"], 15000), Eq("it stays the same rod", Last()[2]["Rod"], TR)
ui.Question("Delete"), Press("Cancel"), Eq("cancel keeps it", Profiles.Current(), "My copy")
ui.Question("Delete"), Press("Delete"), Eq("deleted", Profiles.Current(), LS)

; --- Auto-save off ---
ui.Turn("Shake"), Press("Auto-save"), Eq("the switch is saved", Profiles.Get()["AutoSave"], 0), n := calls.Length
Type_(wait, "2500"), Eq("a change waits", Profiles.Get()["SmartWait"] " " (calls.Length - n), "2000 0")
Eq("and is visible", Note("Not saved yet. Press Save to use the changes."), 1)
Press("Save"), Eq("Save saves and tells the macro", Profiles.Get()["SmartWait"] " " Last()[1] " " Last()[2]["SmartWait"], "2500 Changed 2500")
Type_(wait, "2600"), Eq("a start asks first", ui.Ready(), false), n := calls.Length, Press("Save")
Eq("then it saves and starts", Profiles.Get()["SmartWait"] " " calls[n + 1][1] " " Last()[1], "2600 Changed Start")
Type_(wait, "2700"), Choose(PA), Eq("another profile asks", ui.ask " " Profiles.Current(), "Leave " LS)
Press("Discard"), Eq("discard goes there", Profiles.Current(), PA), Eq("and drops the change", Profiles.Get(LS)["SmartWait"], 2600)
Type_(wait, "2700"), PostMessage(0x10, 0, 0, ui.gui), Sleep(50), Eq("closing asks", ui.ask " " (Last()[1] = "Exit"), "Leave 0")
Press("Cancel"), Eq("cancel keeps the change", ui.values["SmartWait"], 2700)
ui.Question("New"), Eq("a new profile asks", ui.ask, "Leave"), Press("Save"), Eq("and then for the name", ui.ask, "New"), Press("Cancel")
Type_(wait, "2800"), Press("Auto-save"), Eq("Auto-save on saves what is open", Profiles.Get()["SmartWait"], 2800)

; --- Every setting: change it in the window, save it, read it back ---
Profiles.Add("Mine", LS), ui.Load(), Choose("Mine")
global other := Map("Rod", "Requiem", "Control", 0.35, "Shaking", "Shake", "SmartWait", 1500, "CastMode", "Timed", "InstantHold", 250, "CastHold", 750, "ReleaseLead", 120, "AutoLead", 0
    , "ReelLag", 55, "BarAccel", 1.25, "Brake", 0.55, "CatchPause", 1800, "StallMs", 20000, "ShakeMax", 60000, "MaxResets", 9, "RodSlot", "3", "ActionKey", "Right click", "Colours", "Own", "OwnTolerance", 9, "NavKey", "#", "Lamprey", 1, "LogOn", 0)
needs := Map("InstantHold", ["CastMode", "Instant"], "CastHold", ["CastMode", "Timed"], "ReleaseLead", ["CastMode", "Perfect"], "AutoLead", ["CastMode", "Perfect"], "SmartWait", ["Shaking", "Smart"], "OwnTolerance", ["Colours", "Own"], "ActionKey", ["Rod", "Black Fairy"])
ControlOf(key) {
    if ui.fields.Has(key)
        return ui.fields[key].edit
    if ui.lists.Has(key)
        return ui.lists[key]
    for , b in ui.drawn
        if b.HasOwnProp("is") && b.is = key
            return b.ctrl
}
Use(key, v) {                                    ; through the control itself, as the user does
    c := ControlOf(key)
    for id, page in ui.pages
        if page.gui.Hwnd = c.Gui.Hwnd
            ui.Turn(id)
    seen := Shown(c) && c.Enabled
    if ui.fields.Has(key)
        c.Value := Profiles.Show(v), ui.Flush()
    else if ui.lists.Has(key) {
        for item in ui.drawn[c.Hwnd].values
            if item = v
                SendMessage(0x14E, A_Index - 1, 0, c), SendMessage(0x111, 1 << 16 | DllCall("GetDlgCtrlID", "Ptr", c.Hwnd), c.Hwnd, c.Gui)
        Sleep 20
    } else
        SendMessage(0xF5, 0, 0, c), Sleep(20)    ; a click on the tick box
    return seen
}
Eq("the list covers every setting", other.Count, Profiles.Spec.Count - 5)     ; Rod instead of AutoSave, and without the picker
for auto in [1, 0]
    for key, v in other {
        Profiles.ResetToDefaults("Mine"), Profiles.Save("Mine", Map("Rod", LS, "NavKey", "\", "Lamprey", 0, "LogOn", 1, "AutoSave", auto)), ui.Load()
        if needs.Has(key)
            ui.Pick(needs[key]*), ui.SaveNow()
        want := Profiles.Get("Mine"), was := want.Clone(), want[key] := v, n := calls.Length, name := key (auto ? ", Auto-save on" : ", Auto-save off")
        Eq(name ": can be used", Use(key, v), 1)
        if !auto {
            Same(name ": waits", Profiles.Get("Mine"), was), Eq(name ": macro not told", calls.Length, n)
            Press("Save")
        }
        Same(name ": saved", Profiles.Get("Mine"), want), Same(name ": macro told", Last()[2], want)
        ui.Load(), c := ControlOf(key), b := ui.drawn.Get(c.Hwnd, "")
        Eq(name ": shown again", ui.fields.Has(key) ? c.Value : ui.lists.Has(key) ? b.values[c.Value] : String(b.on), Profiles.Show(v))
    }
Press("Auto-save"), ui.SetRunning(true), was := Profiles.Get("Mine"), open := ""
for key in other
    open .= ControlOf(key).Enabled ? key " " : ""
Eq("all of them are locked while running", open ControlOf("AutoSave").Enabled, "0"), ui.Pick("Rod", PA), ui.Pick("LogOn", 1)
Same("and nothing changes", Profiles.Get("Mine"), was), ui.SetRunning(false)

; --- Own colours: a picture with a violet bar and a green marker, 22 pixels above the bar ---
SettingsUI.Picture := A_Temp "\fisch_ui_test_" ProcessExist() ".bmp", ui.quiet := true
ui.Turn("Minigame"), ui.Pick("Rod", "Halibut Harpoon"), ui.Pick("Colours", "Own")
Eq("not picked yet", ui.pickHint.Text, "Not picked yet: uses Recommended."), ui.OpenPicker(), Eq("without a picture it explains F6", !ui.picker && InStr(ui.msg, "F6") > 0, 1)
Paint2(file) {
    w := 1690, h := 724, raw := Buffer(54 + w * h * 4, 0)
    NumPut("UShort", 0x4D42, raw), NumPut("UInt", 54, "UInt", 40, "Int", w, "Int", h, "UShort", 1, "UShort", 32, raw, 10)
    y := Round((0.8555 - 0.25) / 0.67 * h)
    FillBox(raw, w, 500, y - 18, 300, 36, 0x8040E0), FillBox(raw, w, 640, y - 31, 9, 62, 0x20D040), FillBox(raw, w, 900, 40, 30, 30, 0x3050F0)
    f := FileOpen(file, "w"), f.RawWrite(raw), f.Close()
    return y
}
FillBox(raw, w, x, y, bw, bh, c) {
    loop bh {
        row := y + A_Index - 1
        loop bw
            NumPut("UInt", c, raw, 54 + ((723 - row) * w + x + A_Index - 1) * 4)
    }
}
mid := Paint2(SettingsUI.Picture), ui.OpenPicker(), p := ui.picker
Eq("the picker opens and starts with the bar", p.step " " p.keys.Length " " p.ready, "1 3 0"), Eq("it is not shown in the test", !!DllCall("IsWindowVisible", "Ptr", p.gui.Hwnd), 0)
ui.PickStep(2), ui.PickAt(644, mid - 24), Eq("the marker before the bar: sent back to step 1", p.step " " p.fish.Length, "1 0")
ui.PickAt(520, mid + 5), Eq("a click near the middle of the bar", p.bar[1] " " p.barY, "8040E0 0"), ui.PickAt(560, mid), Eq("the same colour twice", p.bar.Length, 1)
ui.PickStep(2), ui.PickAt(560, mid), Eq("the bar is not the marker", p.fish.Length, 0), ui.PickAt(900, 45), Eq("neither is something far away", p.fish.Length, 0)
ui.PickAt(644, mid - 24), Eq("the marker", p.fish[1] " " (p.fishY > -26 && p.fishY < -22) " " p.ready, "20D040 1 1")
ui.PickStep(3), ui.PickAt(910, 50), Eq("the minigame", p.game[1], "3050F0"), ui.PickUndo(), Eq("undo", p.game.Length, 0), ui.PickAt(910, 50), ui.PickUse()
Eq("the picker closes", ui.picker, ""), m := Profiles.Get("Mine"), Eq("the colours are saved", m["Colours"] " " m["OwnBar"] " " m["OwnFish"] " " m["OwnGame"], "Own 8040E0 20D040 3050F0")
Eq("and shown", ui.pickHint.Text, "Picked: bar, marker and minigame."), ui.OpenPicker(), ui.SetRunning(true), Eq("a start closes the picker", ui.picker, ""), ui.OpenPicker(), Eq("and it stays closed while running", ui.picker, ""), ui.SetRunning(false)
FileDelete SettingsUI.Picture
for r in Profiles.Rods                           ; each file is there, and none of these colours is one the macro looks for
    if r[2] != ""
        Eq("file of " r[1], !!FileExist(SettingsUI.RodFiles r[1] ".ahk"), 1)

; --- Minigame, READ THIS, FAQ, About ---
ui.Turn("Minigame"), bar := ui.fields["Control"].edit
ui.Pick("Rod", "Tranquility Rod"), Eq("a rod without a bar hides the bar settings", Shown(bar) + Shown(ui.bar) + Shown(ui.fields["Brake"].edit), 0)
SettingsUI.RodFiles := A_Temp "\none\", ui.Refresh(), Eq("a missing rod file is shown", Shown(ui.noFileHint) && InStr(ui.noFileHint.Text, "rods\Tranquility Rod.ahk") > 0, 1)
Eq("and it is reeled as normal", Shown(bar), 1), SettingsUI.RodFiles := A_LineFile "\..\..\rods\", ui.Refresh(), Eq("with the file it is gone", Shown(ui.noFileHint), 0)
for r in Profiles.Rods
    Eq("help for " r[1], SettingsUI.RodHelp.Has(r[2] = "" ? "" : r[1]), 1)
ui.Pick("Rod", ""), Eq("normal reeling can be chosen", Profiles.Get("Mine")["Rod"], ""), Eq("and is shown", ui.lists["Rod"].Text, "Other rod"), Eq("no file is needed for it", Shown(ui.noFileHint), 0)
Type_(ui.fields["Control"], "0,2"), Eq("bar width", ui.barHint.Text, "50% of track")
Type_(ui.fields["Control"], "0.9"), Eq("wrong Control", ui.fields["Control"].note.Text, "Use -0.5 to 0.7."), Type_(ui.fields["Control"], "0.7"), Eq("a bar as wide as the track", ui.barHint.Text, "100% of track")
Choose(PA), Eq("a built-in rod cannot be changed", ui.lists["Rod"].Enabled, 0), Eq("and shows its own", ui.lists["Rod"].Text, PA)
Choose("Mine"), ui.Question("Delete"), Press("Delete"), Eq("back to a built-in", Profiles.Current(), LS)
for id in ["Read", "Faq", "About"] {
    ui.Turn(id), page := ui.pages[id], cut := ""
    ui.ScrollTo(9999), Eq(id " has text and scrolls to its end", page.cards.Length > 1 && page.scroll = Max(0, Round(page.height - SettingsUI.ViewH)), 1)
    for card in page.cards
        for row in card.rows
            for part in row.parts
                part.ctrl.GetPos(, , , &h), cut .= h / SettingsUI.Scale + part.y > row.h + 1 && row.h ? SubStr(part.ctrl.Text, 1, 30) "|" : ""
    Eq(id ": no text is cut", cut, "")
}

; --- Speed: the macro reports its state often, and that must not slow it down ---
ui.SetRunning(true), paints := 0, OnMessage(0x2B, Counter := (*) => (paints++, 0) || "")
Timed(job, n) {
    DllCall("QueryPerformanceFrequency", "Int64*", &f := 0), DllCall("QueryPerformanceCounter", "Int64*", &a := 0)
    loop n
        job(A_Index)
    DllCall("QueryPerformanceCounter", "Int64*", &b := 0)
    return (b - a) * 1000 / f / n
}
ui.SetStatus("Reeling"), ui.SetFights(5)
idle := Timed((i) => (ui.SetStatus("Reeling"), ui.SetFights(5)), 2000), news := Timed((i) => (ui.SetStatus("Reeling " i), ui.SetFights(i)), 500)
Out("       same text " Round(idle, 4) " ms, new text " Round(news, 4) " ms"), Eq("the same status costs nothing", idle < 0.05, 1), Eq("a new one under 1 ms", news < 1, 1)
OnMessage(0x2B, Counter, 0), ui.SetRunning(false)

; --- F3: the real Quit() of the macro with the real window, in a second hidden script ---
macro := StrReplace(FileRead(A_LineFile "\..\..\FischMacro.ahk"), "`r")
for line in ["F3::Quit(() => Reload())", "+F3::Quit(() => ExitApp())"]
    Eq(line, !!InStr(macro, "`n" line "`n"), true)
Eq("Stop and closing do the same", InStr(macro, "Stop: (*) => Quit(() => Reload())") && InStr(macro, "Exit: (*) => Quit(() => ExitApp())") ? 1 : 0, 1)
from := InStr(macro, "`nQuit(next) {"), quitCode := SubStr(macro, from, InStr(macro, "`n}`n", , from) - from + 3)
child := A_Temp "\fisch_quit_test_" ProcessExist() ".ahk"
FileAppend "#Requires AutoHotkey v2.0`n#SingleInstance Off`n#NoTrayIcon`n#Include " A_LineFile "\..\SettingsUI.ahk`n" quitCode '
(

OnError((e, *) => (Out("WRONG  ERROR " e.Message " " e.Extra " line " e.Line), ExitApp(2)))
SetTimer(() => ExitApp(3), -20000)
Out(t) => FileAppend(t "``n", "*")
global running := false, paused := false, did := "", panel := "", INI := A_ScriptFullPath ".ini"
class Hidden extends SettingsUI {
    Show(*) => Add("show")
}
Add(t) {
    global did .= t " "
}
Next() => Add("next")
MouseHold(d) {
    global at := A_TickCount
    Add("up")
}
ShowState() => panel ? panel.SetRunning(running, paused) : 0
Status(t) => 0
Test(what, want, more := true) {
    global did
    Out((did = want && more && !running ? "ok     " : "WRONG  ") "F3, " what ": " did (more ? "" : "(state)")), did := ""
}
Go(wait := "") {                                 ; running, with a change that is not saved
    global running := true, did := ""
    ShowState()
    if wait != ""
        panel.values["SmartWait"] := wait, panel.fields["SmartWait"].edit.Value := wait
}
Saved() => Profiles.Get()["SmartWait"]
running := true, Quit(Next), Test("no window yet", "up next ")
Profiles.Init(INI), panel := Hidden({Exit: (*) => Quit(Next)})
Go(), Quit(Next), Test("running, nothing to save", "up next ")
panel.Pick("AutoSave", 0)
Go(2500), Quit(Next), Test("running, unsaved: stops first, then asks", "up show ", panel.ask = "Leave" && !panel.running)
Quit(Next), Test("again while it asks: still asks", "up show ", panel.ask = "Leave")
panel.Answer(false), Test("Discard goes on", "next ", Saved() = 2000)
Go(2500), Quit(Next), did := "", panel.Answer(), Test("Save goes on", "next ", Saved() = 2500)
Go(2600), Quit(Next), did := "", panel.Asking(""), Test("Cancel stays, and is stopped", "", panel.values["SmartWait"] = 2600)
Go(2600), PostMessage(0x10, 0, 0, panel.gui), Sleep(50), Test("closing the window while running", "up show ", panel.ask = "Leave")
panel.Answer(false), Test("then it closes", "next ")
FileSetAttrib "+R", INI
Go(2700), Quit(Next), did := "", panel.Answer(), Test("file cannot be written: asks again", "", panel.ask = "Leave")
panel.Answer(false), Test("and Discard gets out", "next "), FileSetAttrib("-R", INI)
panel.Pick("AutoSave", 1), panel.fields["StallMs"].edit.Value := "3", Quit(Next), Test("wrong field: asks", "up show ", panel.ask = "Leave")
panel.Answer(false), Test("and Discard gets out", "next ")
panel.Pick("AutoSave", 0), Go(2900), at := 0
SetTimer () => Quit(Next), -100
while running && A_Index < 400
    Sleep 5
Test("in the middle of the loop: it ends " (A_TickCount - at < 60 ? "at once" : "late"), "up show ", A_TickCount - at < 60)
ExitApp
)', child, "UTF-8"
RunWait A_ComSpec ' /c ""' A_AhkPath '" /ErrorStdOut "' child '" > "' child '.txt" 2>&1"', , "Hide"
result := FileRead(child ".txt"), Out(RTrim(StrReplace(result, "`r"), "`n")), StrReplace(result, "ok     F3", , , &good)
FileDelete child "*"
Eq("all F3 checks", good " " InStr(result, "WRONG", true), "14 0")

; --- Running ---
ui.Turn("Shake")
wait.edit.Value := "77", ui.SetRunning(true, false)
Eq("a start saves what was typed", Profiles.Get()["SmartWait"], 77)
Eq("locked while running", ui.rods.Enabled + wait.edit.Enabled + ui.lists["Shaking"].Enabled + ui.save.Enabled, 0)
ui.Pick("Shaking", "Shake"), Eq("also for clicks still on their way", Profiles.Get()["Shaking"], "Smart")
Press("Pause"), Eq("Pause", Last()[1], "Pause"), ui.SetRunning(true, true), Press("Resume"), Eq("Pause becomes Resume", Last()[1], "Pause")
Press("Stop"), Eq("Stop", Last()[1], "Stop"), ui.SetRunning(false, false), Eq("open again after Stop", ui.rods.Enabled + wait.edit.Enabled + !ui.stop.Visible, 3)
ui.Turn("General")
for name in ["Start", "Overlay", "OpenLog"]
    Press(["Start", "Scan boxes", "Open log"][A_Index]), Eq("button calls " name, Last()[1], name)
ui.SetStatus("Reeling"), ui.SetFights(1), b := ui.drawn[ui.status.Hwnd], Eq("status and fights", b.text ", " b.fights, "Reeling, 1 fight")

; --- Keys and wheel, sent to the window itself ---
PostMessage(0x100, 13, 0, ui.start), Sleep(30), Eq("Enter presses the button", Last()[1], "Start")
ui.fields["StallMs"].edit.Value := "16000", PostMessage(0x100, 13, 0, ui.fields["StallMs"].edit), Sleep(30), Eq("Enter in a field saves", Profiles.Get()["StallMs"], 16000)
ui.Asking("Delete"), PostMessage(0x100, 27, 0, ui.yes), Sleep(30), Eq("Escape cancels", ui.ask, "")
PostMessage(0x20A, -120 << 16, 0, ui.fields["StallMs"].edit), Sleep(30), Eq("the wheel scrolls", ui.pages["General"].scroll > 0, 1)
ui.ScrollTo(9999), p := ui.pages["General"], Eq("to the end and no further", p.scroll, Round(p.height - SettingsUI.ViewH))
h := ui.start.Hwnd, seen := Map(), order := 0
loop 60 {                                        ; the way Tab goes, without moving the focus
    h := DllCall("GetNextDlgTabItem", "Ptr", ui.gui.Hwnd, "Ptr", h, "Int", 0, "Ptr"), seen[h] := true
}
for key in ["MaxResets", "StallMs", "RodSlot", "CatchPause"]
    order += seen.Has(ui.fields[key].edit.Hwnd)
Eq("Tab reaches the fields of the page", order, 4), Eq("but not those of other pages", seen.Has(wait.edit.Hwnd), 0)
class Parent {                                   ; callbacks may also be an instance of a class
    Exit() => this.closed := true
}
ui.cb := Parent(), PostMessage(0x10, 0, 0, ui.gui), Sleep(50), Eq("closing calls Exit", ui.cb.HasOwnProp("closed"), true)
FileSetAttrib "+R", INI
ui.Pick("CastMode", "Perfect"), Eq("a read-only file gives a message", Note("Could not save. Is the settings file read-only?"), 1)
FileSetAttrib "-R", INI
ui.gui.Destroy(), Clean()
Out(bad ? bad " WRONG" : "all ok")
ExitApp bad ? 1 : 0
