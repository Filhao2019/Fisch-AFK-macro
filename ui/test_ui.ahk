; Checks the profiles and the settings window without showing it. No game and no input needed:
;   AutoHotkey64.exe /ErrorStdOut ui\test_ui.ahk | more
#Requires AutoHotkey v2.0
#SingleInstance Off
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
Eq("seven built-ins", Profiles.Names().Length, 7)
Eq("all of them are saved", Profiles.Names(true).Length, 7)
Eq("default profile", Profiles.Current(), LS)
for row in [[LS, "Disabled", 0.2], [PA, "Disabled", 0.0], ["Tranquility Rod", "Shake", 0.15], ["Dreambreaker", "Disabled", 0.23]
    , ["Requiem", "Disabled", 0.1], ["MiguRod", "Disabled", 0.101], ["Other rod", "Shake", 0.0]] {
    m := Profiles.Get(row[1])
    Eq("Shaking of " row[1], m["Shaking"], row[2]), Eq("Control of " row[1], m["Control"], row[3])
    Eq("Rod of " row[1], m["Rod"], row[1] = "Other rod" ? "" : row[1])
}
config := Map("Rod", LS, "Control", 0.2, "Shaking", "Disabled", "CastMode", "Instant", "CastHold", 1000, "ReleaseLead", 85, "AutoLead", 1
    , "ReelLag", 40, "BarAccel", 1.0, "Brake", 0.65, "CatchPause", 2000, "StallMs", 15000, "ShakeMax", 40000, "MaxResets", 5
    , "RodSlot", "1", "NavKey", "\", "LogOn", 1)
Same("all keys and types", Profiles.Get(), config)

; --- Saving ---
mine := Map("Control", 0.35, "Shaking", "Shake", "CastMode", "Timed", "CastHold", 750, "ReleaseLead", 120, "AutoLead", 0
    , "ReelLag", 55, "BarAccel", 1.25, "Brake", 0.55, "CatchPause", 1800, "StallMs", 20000, "ShakeMax", 60000, "MaxResets", 9
    , "RodSlot", "3", "NavKey", "#", "LogOn", 0)
for key, v in mine {                             ; one at a time: nothing else may change
    want := Profiles.Get(PA), want[key] := v
    Profiles.Save(PA, Map(key, v)), Same("save and load " key, Profiles.Get(PA), want)
}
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
Eq("two own profiles left", Profiles.Names().Length, 9)
Profiles.ResetToDefaults(PA), m := Profiles.Get(PA)
Eq("reset Shaking", m["Shaking"], "Disabled"), Eq("reset hold time", m["CastHold"], 1000), Eq("reset keeps the shared key", m["NavKey"], "a")
Eq("unknown name", Profiles.Save("nope", Map()) || Profiles.Select("nope") || Profiles.Remove("nope"), 0)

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
nav := ui.fields["NavKey"], hold := ui.fields["CastHold"]
Last() => calls.Length ? calls[calls.Length] : ["none"]
Choose(name) {
    for n in ui.names
        if n = name
            ui.rods.Choose(A_Index)
    ui.Choose()
}
Press(text) {                                    ; what a click on that button does
    for , b in ui.buttons
        if b.text = text && b.ctrl.Visible
            return b.action.Call()
    Eq("button " text, "missing", "")
}
Eq("building it calls nothing", calls.Length, 0)
Eq("window is hidden", !!DllCall("IsWindowVisible", "Ptr", ui.gui.Hwnd), false)
Eq("key field hidden for Disabled", !!nav.edit.Visible, false)
Choose("Tranquility Rod")
Eq("choosing a rod tells the macro", Last()[1] = "Changed" && Last()[2]["Rod"], "Tranquility Rod")
Eq("key field visible for Shake", !!nav.edit.Visible, true)
Press("Disabled"), Eq("hidden again after Disabled", !!nav.edit.Visible, false)
Eq("and saved to the rod", Profiles.Get("Tranquility Rod")["Shaking"], "Disabled")
Press("Shake"), nav.edit.Value := ""
Eq("empty key stops the start", ui.Ready(), false), Eq("and says why", nav.note.Text, "Type the key here.")
nav.edit.Value := "ab", ui.Flush(), Eq("two characters", nav.note.Text, "Type only one character.")
n := calls.Length, Press("Start"), Eq("Start does not run with an error", calls.Length, n)
nav.edit.Value := "``", Eq("a good key is accepted", ui.Ready(), true), Eq("and saved", Profiles.Get()["NavKey"], "``")
Eq("the message is gone", nav.note.Text, nav.help)
nav.edit.Value := "", Press("Disabled"), Eq("a hidden wrong key does not matter", ui.Ready(), true)
Press("Shake"), Eq("and the old one comes back", nav.edit.Value, "``")
Eq("hold time hidden", !!hold.edit.Visible, false), Press("Timed"), Eq("hold time visible for Timed", !!hold.edit.Visible, true)
Press("Advanced"), ui.fields["Brake"].edit.Value := "3", Eq("range is checked", ui.Ready(), false)
Eq("range is explained", ui.fields["Brake"].note.Text, "Use 0.1 to 1.")
Press("Fishing"), ui.Ready(), Eq("the page with the error is shown", ui.page, "adv")
ui.fields["Brake"].edit.Value := "0,5", ui.Flush(), Eq("typed value is saved", Profiles.Get()["Brake"], 0.5)
Press("Learn the release delay from each cast"), Eq("tick box", Profiles.Get()["AutoLead"], 0)
Eq("delete is off for built-ins", !!ui.delete.Enabled, false)
Press("Duplicate"), ui.name.edit.Value := LS, Press("Create"), Eq("name in use", ui.info.Text, "There is already a profile with this name.")
ui.name.edit.Value := "My copy", Press("Create"), Eq("copy made and chosen", Profiles.Current(), "My copy")
Eq("with the same settings", Last()[2]["Brake"], 0.5), Eq("delete is on", !!ui.delete.Enabled, true)
Press("Reset to defaults"), Press("Reset"), Eq("reset", Last()[2]["Brake"], 0.65), Eq("it stays the same rod", Last()[2]["Rod"], "Tranquility Rod")
Press("Delete"), Press("Cancel"), Eq("cancel keeps it", Profiles.Current(), "My copy")
Press("Delete"), Press("Delete"), Eq("deleted", Profiles.Current(), LS)
ui.fields["ReelLag"].edit.Value := "77", ui.SetRunning(true, false)
Eq("a start saves what was typed", Profiles.Get()["ReelLag"], 77)
Eq("locked while running", ui.rods.Enabled + ui.fields["ReelLag"].edit.Enabled + ui.start.Enabled, 0)
Eq("Pause and Stop work", ui.pause.Enabled + ui.stop.Enabled, 2)
Press("Pause"), Eq("Pause", Last()[1], "Pause"), ui.SetRunning(true, true), Eq("Pause becomes Resume", ui.pause.Text, "ResumeF2")
Press("Stop"), ui.SetRunning(false, false), Eq("open again after Stop", ui.rods.Enabled + ui.start.Enabled, 2)
for name in ["Start", "Overlay", "OpenLog"]
    Press(["Start", "Scan boxes", "Open log"][A_Index]), Eq("button calls " name, Last()[1], name)
ui.SetStatus("Reeling"), ui.SetFights(1), Eq("status and fights", ui.status.Text ", " ui.fights.Text, "Reeling, 1 fight")
class Parent {                                   ; callbacks may also be an instance of a class
    Exit() => this.closed := true
}
ui.cb := Parent(), PostMessage(0x10, 0, 0, ui.gui), Sleep(50), Eq("closing calls Exit", ui.cb.HasOwnProp("closed"), true)
FileSetAttrib "+R", INI
Press("Fishing"), Press("Perfect"), Eq("a read-only file gives a message", ui.note.Text, "Could not save. Is the settings file read-only?")
FileSetAttrib "-R", INI
ui.gui.Destroy(), Clean()
Out(bad ? bad " WRONG" : "all ok")
ExitApp bad ? 1 : 0
