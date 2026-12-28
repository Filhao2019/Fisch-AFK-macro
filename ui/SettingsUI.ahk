; ======================================================================
;  Settings window and rod profiles for FischMacro.ahk
;  Only classes: including this file opens no window and sets no hotkey.
;    Profiles.Init(A_ScriptDir "\FischMacro.profiles.ini")
;    ui := SettingsUI({Start: f, Pause: f, Stop: f, Overlay: f, OpenLog: f, Changed: f, Exit: f})
;    ui.Show()
; ======================================================================
#Requires AutoHotkey v2.0

; ===== PROFILES ========================================================
; Settings per rod in an INI file: one section [Rod:<name>] each, and [General] for what all
; rods share. Whatever is missing or damaged in the file is read as its default.
class Profiles {
    static File := ""
    ; Built-in rods: name, Lure Speed in %, Control, colour of the bar in the window. The stats
    ; are from the rod pages on fischipedia.org. The name is also the key in RODS of the macro.
    ; A new rod file needs a line here too.
    static Rods := [
        ["Lemonade Serenade", 100, 0.20, 0xFFD146],
        ["Pinion's Aria",     142, 0.00, 0xC9B8FF],
        ["Tranquility Rod",    65, 0.15, 0xADD8E6],
        ["Dreambreaker",      120, 0.23, 0x9AA3B5],
        ["Requiem",           120, 0.10, 0x2ED994],
        ["MiguRod",           427, 0.101, 0xFF6E6E],
        ["Other rod",          "", 0.00, 0xB9CBC8]   ; always last: normal reeling
    ]
    ; Settings: type, then the allowed range or words, then the default.
    static Spec := Map(
        "Control",     ["float", 0, 0.7, 0.0],
        "Shaking",     ["word", ["Disabled", "Shake"], "", "Shake"],
        "CastMode",    ["word", ["Instant", "Perfect", "Timed"], "", "Instant"],
        "CastHold",    ["int", 100, 10000, 1000],
        "ReleaseLead", ["int", 5, 1000, 85],
        "AutoLead",    ["bool", 0, 1, true],
        "ReelLag",     ["int", 0, 300, 40],
        "BarAccel",    ["float", 0.4, 5, 1.0],
        "Brake",       ["float", 0.1, 1, 0.65],
        "CatchPause",  ["int", 600, 10000, 2000],
        "StallMs",     ["int", 5000, 120000, 15000],
        "ShakeMax",    ["int", 10000, 300000, 40000],
        "MaxResets",   ["int", 1, 50, 5],
        "RodSlot",     ["slot", 1, 9, "1"],
        "NavKey",      ["key", "", "", "\"],
        "LogOn",       ["bool", 0, 1, true])
    static IsShared(key) => key = "NavKey" || key = "LogOn"

    static Init(path) {
        this.File := path
        try this.Repair()
        have := this.Names(true)
        for r in this.Rods
            if !this.Among(have, r[1])
                try this.Write(r[1], this.Defaults(r[1]))
        for key in ["NavKey", "LogOn"]
            if this.Check(key, this.Raw("General", key), &v) != ""
                try IniWrite this.Text(this.Spec[key][4]), path, "General", key
    }
    ; Built-in rods first, then the user's own. saved = only those that are in the file.
    static Names(saved := false) {
        list := []
        if !saved
            for r in this.Rods
                list.Push(r[1])
        sections := ""
        try sections := IniRead(this.File)
        loop parse sections, "`n", "`r"
            if SubStr(A_LoopField, 1, 4) = "Rod:" && StrLen(A_LoopField) > 4
                && !this.Among(list, name := SubStr(A_LoopField, 5))
                list.Push(name)
        return list
    }
    static Current() {
        name := this.Find(this.Raw("General", "Current"))
        return name = "" ? this.Rods[1][1] : name
    }
    static Select(name) {
        if (name := this.Find(name)) = ""
            return false
        IniWrite this.Text(name), this.File, "General", "Current"
        return true
    }
    static Get(name := "") {
        name := this.Find(name), name := name = "" ? this.Current() : name
        out := this.Defaults(name)
        for key in this.Spec
            if this.Check(key, this.Raw(this.IsShared(key) ? "General" : "Rod:" name, key), &v) = ""
                out[key] := v
        return out
    }
    ; Values that are missing in the map or not allowed stay as they were. Throws if the file
    ; cannot be written.
    static Save(name, values) {
        if (name := this.Find(name)) = ""
            return false
        out := this.Get(name)
        if values.Has("Rod")
            out["Rod"] := values["Rod"]
        for key in this.Spec
            if values.Has(key) && this.Check(key, values[key], &v) = "" {
                if this.IsShared(key) && !(v == out[key])
                    IniWrite this.Text(v), this.File, "General", key
                out[key] := v
            }
        this.Write(name, out)
        return true
    }
    ; A new profile with the settings of another one, or "" for those of "Other rod" as built in.
    static Add(name, fromName := "") {
        if this.NameError(name) != ""
            return false
        this.Write(Trim(name), fromName = "" ? this.Defaults("") : this.Get(fromName))
        return true
    }
    static Remove(name) {
        if (name := this.Find(name)) = "" || this.BuiltIn(name)
            return false
        was := this.Current()
        IniDelete this.File, "Rod:" name
        if was = name
            this.Select(this.Rods[1][1])
        return true
    }
    static ResetToDefaults(name) {
        if (name := this.Find(name)) = ""
            return false
        this.Write(name, this.Defaults(name))
        return true
    }

    ; --- Helpers, also used by the window ---
    ; The line in Rods for a built-in rod, else "".
    static BuiltIn(name) {
        for r in this.Rods
            if r[1] = name
                return r
        return ""
    }
    ; The line in Rods that a profile plays like: its own, or that of the rod it was copied from.
    static Kind(name) {
        if r := this.BuiltIn(name)
            return r
        r := name = "" ? "" : this.BuiltIn(this.Raw("Rod:" name, "Rod"))
        return r ? r : this.Rods[this.Rods.Length]
    }
    static Defaults(name) {
        r := this.Kind(name), out := Map("Rod", r[2] = "" ? "" : r[1])
        for key, s in this.Spec
            out[key] := s[4]
        out["Control"] := r[3]
        out["Shaking"] := r[2] != "" && r[2] >= 100 ? "Disabled" : "Shake"
        for key in ["NavKey", "LogOn"]               ; these belong to no rod
            if this.Check(key, this.Raw("General", key), &v) = ""
                out[key] := v
        return out
    }
    ; "" and the value in its right type, or what is wrong with it in plain words.
    static Check(key, raw, &value) {
        s := this.Spec[key], raw := String(raw)
        if s[1] = "key" {
            if raw = ""
                return "Type the key here."
            if StrLen(raw) > 1
                return "Type only one character."
            if Ord(raw) < 33 || Ord(raw) > 126 && Ord(raw) < 161
                return "This key cannot be used."
            value := raw
            return ""
        }
        raw := Trim(raw)
        if s[1] = "word" {
            for word in s[2]
                if word = raw {
                    value := word
                    return ""
                }
            return "Choose one of the options."
        }
        if s[1] = "slot" {
            value := raw
            return RegExMatch(raw, "^[1-9]$") ? "" : "Use a number from 1 to 9."
        }
        if s[1] = "bool" {
            value := raw = "1"
            return raw = "0" || raw = "1" ? "" : "Use 1 or 0."
        }
        raw := StrReplace(raw, ",", ".")             ; 0,15 is how many countries write it
        if !IsNumber(raw) || raw < s[2] || raw > s[3] || s[1] = "int" && Number(raw) != Round(raw)
            return "Use " (s[1] = "int" ? "a whole number, " : "") this.Show(s[2]) " to " this.Show(s[3]) "."
        value := s[1] = "int" ? Round(raw) : Float(Round(raw, 4))
        return ""
    }
    static NameError(name) {
        name := Trim(name)
        if name = ""
            return "Type a name."
        if StrLen(name) > 40
            return "Use 40 characters or less."
        if RegExMatch(name, "[\[\]\x00-\x1F]")       ; these would break the INI section
            return "The name cannot contain [ or ]."
        return this.Find(name) = "" ? "" : "There is already a profile with this name."
    }
    static Find(name) => this.Among(this.Names(), Trim(name))
    ; Windows ignores upper and lower case in section names, so names must differ in more.
    static Among(list, name) {
        for item in list
            if !StrCompare(item, name, "Locale")
                return item
        return ""
    }
    ; 0.15 instead of 0.14999999999999999
    static Show(v) => v is Float ? RTrim(RTrim(Format("{:.4f}", v), "0"), ".") : String(v)
    ; In quotes, because Windows takes one pair off when reading: this keeps ; " and spaces.
    static Text(v) => '"' this.Show(v) '"'
    static Raw(section, key) {
        try return IniRead(this.File, section, key, "")
        return ""
    }
    static Write(name, values) {
        r := this.BuiltIn(name), rod := r ? this.Defaults(name)["Rod"] : values["Rod"]
        lines := "Rod=" this.Text(rod)
        for key in this.Spec
            if !this.IsShared(key)
                lines .= "`n" key "=" this.Text(values[key])
        IniWrite lines, this.File, "Rod:" name       ; the whole section in one go
    }
    ; Windows reads INI files as UTF-16 or in the old local encoding only. A file saved by an
    ; editor as UTF-8 would lose accents, and its first section.
    static Repair() {
        if !FileExist(this.File)
            return
        f := FileOpen(this.File, "r", "CP0"), f.Pos := 0, mark := f.Length >= 2 ? f.ReadUShort() : 0, f.Close()
        if mark = 0xFEFF
            return
        text := FileRead(this.File, "UTF-8")
        if InStr(text, Chr(0xFFFD))
            text := FileRead(this.File, "CP0")
        try FileDelete this.File ".tmp"
        FileAppend text, this.File ".tmp", "UTF-16"
        FileMove this.File ".tmp", this.File, true
    }
}

; ===== WINDOW ==========================================================
; Every change is saved to the chosen rod by itself, half a second after the last key.
class SettingsUI {
    static Scale := 1.0                              ; on top of the Windows scaling, for tests
    ; Colours. None is close to one the macro looks for (pure white, the yellow bar, the marker),
    ; so the window cannot be taken for a prompt or a reel bar.
    static Water := 0x12303A, Deep := 0x0B222A, Box := 0x1C434F, Edge := 0x34636F
    static Ink := 0xD0E2DE, Soft := 0x93B4B1, Lemon := 0xF0C54A, Coral := 0xF59A7C

    ; Fields of the Advanced page: setting, label, note.
    static Fields := [
        ["ReleaseLead", "Release lead", "ms. Delay from letting go to the game reacting"],
        ["ReelLag",     "Reel lag", "ms. Delay from a click to the bar moving"],
        ["BarAccel",    "Bar acceleration", "First guess. It is measured in each fight"],
        ["Brake",       "Brake", "Lower it if the bar overshoots the fish"],
        ["CatchPause",  "Catch pause", "ms. Longest wait after a catch"],
        ["StallMs",     "Stall time", "ms. Reset when nothing happens this long"],
        ["ShakeMax",    "Max shake time", "ms. Longest wait from the cast to a bite"],
        ["MaxResets",   "Max resets", "Stops after this many without a fight"],
        ["RodSlot",     "Rod slot", "Number of the rod in your hotbar, 1 to 9"]]
    static CastHelp := Map(
        "Instant", "Lets go once the power bar shows up. Fast, but short casts.",
        "Perfect", "Waits for the green zone of the power bar. Better casts.",
        "Timed", "Always holds for the time below. It does not look at the power bar.")

    ; callbacks: an object with one function per name (called without "this"), or an instance of
    ; a class with these methods.
    __New(callbacks) {
        this.cb := callbacks, this.page := "main", this.ask := "", this.running := this.paused := false
        this.buttons := Map(), this.fields := Map(), this.parts := [], this.locked := [], this.group := ""
        this.later := ObjBindMethod(this, "Flush"), this.names := [], this.values := Profiles.Get()
        this.gui := Gui("-MaximizeBox -Resize", "Fisch macro"), this.gui.BackColor := this.Hex(SettingsUI.Water)
        this.gui.MarginX := this.gui.MarginY := 0
        this.gui.OnEvent("Close", (*) => (this.Flush(), this.Call("Exit"), true))
        this.gui.OnEvent("Escape", (*) => this.ask != "" && this.Asking(""))
        OnMessage 0x2B, this.painter := ObjBindMethod(this, "Paint")     ; WM_DRAWITEM
        this.Build()
        for item in [[20, 1], [35, this.Bgr(SettingsUI.Deep)], [36, this.Bgr(SettingsUI.Ink)]]   ; dark title bar
            try DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", this.gui.Hwnd, "UInt", item[1], "Int*", item[2], "UInt", 4)
        this.Load()
    }

    ; --- For the macro ---
    Show(options := "") => this.gui.Show("w" Round(500 * SettingsUI.Scale) " h" Round(664 * SettingsUI.Scale) " " options)
    Hide() => this.gui.Hide()
    SetStatus(text) => this.SetText(this.status, text)
    SetFights(count) => this.SetText(this.fights, count (count = 1 ? " fight" : " fights"))
    SetRunning(running, paused := false) {
        if running && !this.running
            this.Flush(), this.Asking("")
        this.running := !!running, this.paused := running && paused
        this.Refresh()
    }
    ; Saves what was typed. False if a field is wrong: it is then shown and marked. Good to call
    ; before a start by hotkey.
    Ready() {
        if this.running || this.Flush()
            return true
        for key, f in this.fields
            if f.bad {
                this.page := f.group = "adv" ? "adv" : "main", this.Refresh()
                if WinActive(this.gui.Hwnd)
                    f.edit.Focus()
                break
            }
        this.Say("Correct the marked field first.", true)
        return false
    }

    ; --- Building ---
    ; Sizes are for 100% scaling; AutoHotkey enlarges them for the Windows scaling.
    Put(type, x, y, w, h, options := "", text := "") {
        s := SettingsUI.Scale, c := this.gui.Add(type, "x" Round(x * s) " y" Round(y * s) " w" Round(w * s)
            . (h ? " h" Round(h * s) : "") " " options, text)
        this.parts.Push([c, this.group, y * s])
        return c
    }
    Font(size, name := "Segoe UI", colour := SettingsUI.Ink) {
        this.gui.SetFont("norm s" Round(size * SettingsUI.Scale, 1) " c" this.Hex(colour), name)
    }
    Label(x, y, w, text) {
        this.Font(10.5, "Bahnschrift")
        return this.Put("Text", x, y, w, 20, , text)
    }
    Hint(x, y, w, h, text := "", colour := SettingsUI.Soft) {
        this.Font(9, , colour)
        return this.Put("Text", x, y, w, h, "+0x80", text)       ; 0x80: & is a normal character
    }
    ; look: main, plain, half (one of a set of choices), tab or tick. Drawn in Paint().
    Button(x, y, w, h, text, action, look := "plain", key := "", lock := false) {
        this.Font(look = "tab" ? 11 : 10, "Bahnschrift")
        c := this.Put("Button", x, y, w, h, , text key)
        SendMessage 0xF4, 0xB, 0, c                  ; owner-drawn; as an option it is ignored
        this.buttons[c.Hwnd] := {ctrl: c, text: text, key: key, look: look, on: false, action: action}
        c.OnEvent("Click", (*) => action())
        if lock
            this.locked.Push(c)
        return c
    }
    ; An edit field in a coloured frame. The frame comes second, so that it lies behind.
    Edit(x, y, w, options := "", lock := true) {
        this.Font(10)
        e := this.Put("Edit", x + 7, y + 4, w - 14, 18, "-E0x200 -VScroll Background" this.Hex(SettingsUI.Box) " " options)
        frame := this.Put("Text", x, y, w, 26, "+0x4000000 Background" this.Hex(SettingsUI.Box))
        e.OnEvent("Focus", (*) => PostMessage(0xB1, 0, -1, e))    ; select all: typing replaces it
        if lock
            this.locked.Push(e)
        return {edit: e, frame: frame, bad: false, group: this.group}
    }
    Field(key, x, y, w, noteX, noteW, note, noteH := 18) {
        f := this.Edit(x, y, w, "Limit12"), f.note := this.Hint(noteX, y + 5, noteW, noteH, note), f.help := note
        f.edit.OnEvent("Change", (*) => SetTimer(this.later, -500))
        f.edit.OnEvent("LoseFocus", (*) => this.Flush())
        this.fields[key] := f
    }
    Choice(key, x, y, w, words) {
        n := words.Length, one := (w - 6 * (n - 1)) / n
        for word in words
            c := this.Button(x + (A_Index - 1) * (one + 6), y, one, 30, word, this.Pick.Bind(this, key, word), "half", , true)
            , this.buttons[c.Hwnd].is := [key, word]
    }
    Tick(key, x, y, w, text) {
        c := this.Button(x, y, w, 26, text, (*) => this.Pick(key, !this.values[key]), "tick", , true)
        this.buttons[c.Hwnd].is := [key, true]
    }
    Build() {
        deep := "Background" this.Hex(SettingsUI.Deep), g := this.gui
        ; Status
        this.Font(12, "Bahnschrift")
        this.status := this.Put("Text", 20, 12, 340, 42, "+0x80 " deep, "Ready")
        this.Font(12, "Bahnschrift", SettingsUI.Lemon)
        this.fights := this.Put("Text", 370, 12, 110, 42, "Right " deep, "0 fights")
        this.Put("Text", 0, 0, 500, 62, "+0x4000000 " deep)
        this.start := this.Button(20, 76, 104, 36, "Start", (*) => this.Ready() && this.Call("Start"), "main", "F1")
        this.pause := this.Button(132, 76, 112, 36, "Pause", (*) => this.Call("Pause"), , "F2")
        this.stop := this.Button(252, 76, 92, 36, "Stop", (*) => this.Call("Stop"), , "F3")
        this.Button(352, 76, 128, 36, "Scan boxes", (*) => this.Call("Overlay"), , "F4")

        ; Rod. The list's own frame and arrow are cut off; Paint() draws them in the window's style.
        this.Label(20, 133, 60, "Rod")
        this.Font(11)
        this.rods := this.Put("DropDownList", 130, 129, 350, 0, "r14 +0x210 Background" this.Hex(SettingsUI.Box), [])
        this.rods.OnEvent("Change", (*) => this.Choose())
        this.locked.Push(this.rods)
        d := A_ScreenDPI / 96
        for part in [-1, 0]                          ; height of the box, then of the lines in the list
            SendMessage 0x153, part, Round(23 * SettingsUI.Scale * d), this.rods
        this.rods.GetPos(, , &w, &h)
        DllCall("SetWindowRgn", "Ptr", this.rods.Hwnd, "Ptr", DllCall("CreateRectRgn", "Int", 3, "Int", 3
            , "Int", Round((w - 26) * d), "Int", Round(h * d) - 3, "Ptr"), "Int", 1)
        this.rodBox := this.gui.Add("Text", "x" Round(130 * SettingsUI.Scale) " y" Round(129 * SettingsUI.Scale)
            . " w" w " h" h " +0x400010D")            ; owner-drawn, tells about clicks
        this.rodBox.OnEvent("Click", (*) => this.rods.Enabled && (this.rods.Focus(), PostMessage(0x14F, 1, 0, this.rods)))
        this.rods.OnEvent("Focus", (*) => this.rodBox.Redraw()), this.rods.OnEvent("LoseFocus", (*) => this.rodBox.Redraw())
        this.info := this.Hint(130, 163, 350, 18)
        this.group := "tools"
        this.Button(130, 186, 58, 28, "New", (*) => this.Asking("New"), , , true)
        this.Button(194, 186, 86, 28, "Duplicate", (*) => this.Asking("Duplicate"), , , true)
        this.delete := this.Button(286, 186, 64, 28, "Delete", (*) => this.Asking("Delete"), , , true)
        this.Button(356, 186, 124, 28, "Reset to defaults", (*) => this.Asking("Reset"), , , true)
        this.group := "name"                         ; takes the place of these buttons
        this.name := this.Edit(130, 187, 200, "Limit60", false)
        this.group := "sure"
        this.sure := this.Hint(130, 192, 205, 18, , SettingsUI.Ink)
        this.group := "ask"
        this.yes := this.Button(338, 186, 68, 28, "Create", (*) => this.Answer(), "main")
        this.Button(412, 186, 68, 28, "Cancel", (*) => this.Asking(""))

        this.group := ""
        this.tabs := [this.Button(20, 228, 90, 32, "Fishing", (*) => this.Turn("main"), "tab")
            , this.Button(110, 228, 100, 32, "Advanced", (*) => this.Turn("adv"), "tab")]
        this.Put("Text", 20, 260, 460, 1, "Background" this.Hex(SettingsUI.Edge))

        this.group := "main"
        this.Label(20, 279, 105, "Shaking")
        this.Choice("Shaking", 130, 274, 350, ["Disabled", "Shake"])
        this.Hint(130, 310, 350, 34, "Disabled: rods with 100% Lure Speed or more.`nShake: rods below 100%. Bait and enchants count too.")
        this.group := "nav"
        this.Label(20, 355, 108, "Navigation key")
        this.Field("NavKey", 130, 351, 40, 182, 298, "Key that turns on UI Navigation in Roblox, normally \")
        this.group := "cast"
        this.Label(20, 402, 105, "Cast")
        this.Choice("CastMode", 130, 397, 350, ["Instant", "Perfect", "Timed"])
        this.castHint := this.Hint(130, 433, 350, 34)
        this.group := "hold"
        this.Label(20, 475, 105, "Hold time")
        this.Field("CastHold", 130, 471, 64, 206, 274, "ms. 1000 ms is one second")
        this.group := "control"
        this.Label(20, 519, 105, "Control")
        this.Field("Control", 130, 515, 64, 206, 274, "From the rod's card, with bait and enchants")
        this.bar := this.Put("Text", 130, 551, 350, 22, "+0xD")
        this.barHint := this.Hint(130, 577, 350, 18)

        this.group := "adv"
        for f in SettingsUI.Fields {
            y := 270 + (A_Index - 1) * 30
            this.Label(20, y + 4, 125, f[2])
            this.Field(f[1], 148, y, 64, 222, 258, f[3])
        }
        this.Tick("AutoLead", 20, 542, 460, "Learn the release delay from each cast")
        this.Tick("LogOn", 20, 570, 460, "Write a log file (for all rods)")

        this.group := ""
        this.note := this.Hint(20, 609, 340, 18)
        this.Button(376, 602, 104, 28, "Open log", (*) => this.Call("OpenLog"))
        this.Hint(20, 638, 460, 18, "Macros can get your account banned. Use at your own risk.", SettingsUI.Coral)
        ; Enter presses the focused button, or confirms what was typed.
        g.Add("Button", "x-50 y0 w10 h10 -TabStop Default").OnEvent("Click", (*) => this.Enter())
    }

    ; --- What the user does ---
    Call(name, args*) {
        if this.cb.HasOwnProp(name)
            return (f := this.cb.%name%)(args*)
        if HasMethod(this.cb, name)
            return this.cb.%name%(args*)
    }
    Enter() {
        c := this.gui.FocusedCtrl
        if c && this.buttons.Has(c.Hwnd)
            this.buttons[c.Hwnd].action.Call()
        else if this.ask != ""
            this.Answer()
        else
            this.Flush()
    }
    Turn(page) {
        this.page := page, this.Refresh()
    }
    Choose() {
        if this.running
            return
        name := this.names[this.rods.Value]
        this.Flush()
        if this.Do(() => Profiles.Select(name))
            this.Asking(""), this.Load(), this.Call("Changed", this.values)
    }
    Pick(key, value) {
        if this.running
            return
        this.Flush(), new := this.values.Clone(), new[key] := value
        this.Store(new)
    }
    ; Checks all fields and saves the good ones. Returns false if one of them is wrong.
    Flush() {
        SetTimer this.later, 0
        if this.running
            return true
        new := this.values.Clone(), good := true, changed := false
        for key, f in this.fields {
            text := f.edit.Value, wrong := Profiles.Check(key, text, &v)
            if wrong != "" && (key = "NavKey" && new["Shaking"] != "Shake" || key = "CastHold" && new["CastMode"] != "Timed")
                f.edit.Value := Profiles.Show(new[key]), wrong := ""     ; not in use and not visible
            else if wrong != ""
                good := false
            else if !(v == new[key])
                new[key] := v, changed := true
            this.Mark(f, wrong)
        }
        if changed
            this.Store(new)
        return good
    }
    Store(new) {
        if !this.Do(() => Profiles.Save(this.current, new))
            return
        this.values := new, this.Refresh()
        this.Say("Saved for " this.current ".")
        this.Call("Changed", new)
    }
    Asking(what) {
        this.ask := what, make := what = "New" || what = "Duplicate"
        if what = ""
            this.Stats()
        else {
            this.SetText(this.sure, (what = "Reset" ? "Reset all settings of this rod?" : "Delete this profile?"))
            b := this.buttons[this.yes.Hwnd], b.text := make ? "Create" : what, this.yes.Text := b.text, this.yes.Redraw()
            if make
                this.name.edit.Value := what = "New" ? "" : SubStr(this.current, 1, 35) " copy"
                , this.SetText(this.info, what = "New" ? "Name of the new profile (normal reeling):" : "Name of the copy:")
        }
        this.info.SetFont("c" this.Hex(SettingsUI.Soft))
        this.Refresh()
        if what != "" && WinActive(this.gui.Hwnd)
            (make ? this.name.edit : this.yes).Focus()
    }
    Answer() {
        what := this.ask, name := Trim(this.name.edit.Value), old := this.current
        if what = "" || this.running
            return
        if what = "New" || what = "Duplicate" {
            if (wrong := Profiles.NameError(name)) != "" {
                this.info.SetFont("c" this.Hex(SettingsUI.Coral)), this.SetText(this.info, wrong)
                return
            }
            this.Flush()
            job := () => (Profiles.Add(name, what = "New" ? "" : old), Profiles.Select(name))
        } else
            job := () => what = "Delete" ? Profiles.Remove(old) : Profiles.ResetToDefaults(old)
        if !this.Do(job)
            return
        this.Asking(""), this.Load()
        this.Say(what = "Delete" ? "Deleted " old "." : what = "Reset" ? "Reset " old " to its defaults." : "Created " name ".")
        this.Call("Changed", this.values)
    }
    ; Runs something that writes the file, and says so if that fails.
    Do(job) {
        try {
            job()
            return true
        } catch OSError {
            this.Say("Could not save. Is the settings file read-only?", true)
            return false
        }
    }

    ; --- Showing ---
    ; Fills the window with the current profile.
    Load() {
        this.current := Profiles.Current(), this.values := Profiles.Get(this.current), this.names := Profiles.Names()
        this.rods.Delete(), this.rods.Add(this.names)
        for name in this.names
            if name = this.current
                this.rods.Choose(A_Index)
        for key, f in this.fields
            f.edit.Value := Profiles.Show(this.values[key]), this.Mark(f, "")
        this.Stats(), this.Say(""), this.Refresh()
    }
    Stats() {
        r := Profiles.BuiltIn(this.current)
        if r && r[2] != ""
            text := "Lure Speed " r[2] "%, Control " Profiles.Show(r[3]) " (rod only)"
        else
            text := this.values["Rod"] = "" ? "Normal reeling. See the rod's card for its Lure Speed."
                : "Your profile. Plays like " this.values["Rod"] "."
        this.SetText(this.info, text)
    }
    Refresh() {
        v := this.values, main := this.page = "main", make := this.ask = "New" || this.ask = "Duplicate"
        nav := v["Shaking"] = "Shake", hold := v["CastMode"] = "Timed"
        show := Map("", true, "main", main, "nav", main && nav, "cast", main, "hold", main && hold, "control", main, "adv", !main, "tools", this.ask = "", "ask", this.ask != "", "name", make, "sure", this.ask != "" && !make)
        ; The rows below a hidden one move up.
        up := Map("cast", nav ? 0 : 42, "hold", nav ? 0 : 42, "control", (nav ? 0 : 42) + (hold ? 0 : 44))
        for p in this.parts {
            y := Round(p[3] - up.Get(p[2], 0) * SettingsUI.Scale)
            if up.Has(p[2]) && (p[1].GetPos(, &was), was != y)
                p[1].Move(, y), p[1].Redraw()
            if p[1].Visible != show[p[2]]
                p[1].Visible := show[p[2]]
        }
        for c in this.locked
            this.Enable(c, !this.running && (c != this.delete || !Profiles.BuiltIn(this.current)))
        this.Enable(this.start, !this.running || this.paused), this.Enable(this.pause, this.running), this.Enable(this.stop, this.running)
        b := this.buttons[this.pause.Hwnd], text := this.paused ? "Resume" : "Pause"
        if b.text != text
            b.text := text, this.pause.Text := text b.key, this.pause.Redraw()
        for , b in this.buttons {
            on := b.HasOwnProp("is") ? v[b.is[1]] = b.is[2] : b.look = "tab" && (b.ctrl = this.tabs[1]) = main
            if on != b.on
                b.on := on, b.ctrl.Redraw()
        }
        this.SetText(this.castHint, SettingsUI.CastHelp[v["CastMode"]])
        this.SetText(this.barHint, "Bar width: " Round(100 * Min(1, 0.3 + v["Control"])) "% of the track")
        this.bar.Redraw(), this.rodBox.Redraw()
        if this.running
            this.Say("Stop the macro to change settings.")
        else if this.note.Text = "Stop the macro to change settings."
            this.Say("")
    }
    Enable(c, on) {
        if c.Enabled != on
            c.Enabled := on
    }
    Mark(f, wrong) {
        if f.bad = (wrong != "") && (!f.bad || f.note.Text = wrong)
            return
        f.bad := wrong != ""
        f.frame.Opt("Background" this.Hex(f.bad ? SettingsUI.Coral : SettingsUI.Box)), f.frame.Redraw()
        f.note.SetFont("c" this.Hex(f.bad ? SettingsUI.Coral : SettingsUI.Soft))
        f.note.Text := f.bad ? wrong : f.help
    }
    Say(text, bad := false) {
        this.note.SetFont("c" this.Hex(bad ? SettingsUI.Coral : SettingsUI.Soft)), this.SetText(this.note, text)
    }
    ; Only on a change: less flicker, and the macro calls this often.
    SetText(c, text) {
        if !(c.Text == String(text))
            c.Text := text
    }
    Hex(rgb) => Format("{:06X}", rgb)
    Bgr(rgb) => (rgb & 255) << 16 | rgb & 0xFF00 | rgb >> 16

    ; WM_DRAWITEM: buttons, the rod list and the picture of the reel bar.
    Paint(wParam, lParam, msg, hwnd) {
        if hwnd != this.gui.Hwnd
            return
        id := NumGet(lParam, 24, "Ptr"), state := NumGet(lParam, 16, "UInt"), dc := NumGet(lParam, 32, "Ptr")
        x1 := NumGet(lParam, 40, "Int"), y1 := NumGet(lParam, 44, "Int"), x2 := NumGet(lParam, 48, "Int"), y2 := NumGet(lParam, 52, "Int")
        U := SettingsUI, d := A_ScreenDPI / 96 * U.Scale, off := state & 4, down := state & 1
        focus := state & 0x10 && !(state & 0x200)
        saved := DllCall("SaveDC", "Ptr", dc)
        for n in [18, 19]                            ; brush and pen with a free colour
            DllCall("SelectObject", "Ptr", dc, "Ptr", DllCall("GetStockObject", "Int", n, "Ptr"))
        DllCall("SelectObject", "Ptr", dc, "Ptr", SendMessage(0x31, 0, 0, id))
        DllCall("SetBkMode", "Ptr", dc, "Int", 1)
        if id = this.rods.Hwnd {
            n := NumGet(lParam, 8, "Int") + 1, face := state & 0x1000
            Box(x1, y1, x2, y2, down && !face ? U.Edge : U.Box)
            if n > 0 && n <= this.names.Length
                Words(this.names[n], x1 + 6 * d, x2, off ? U.Soft : U.Ink)
        } else if id = this.rodBox.Hwnd {
            Box(x1, y1, x2, y2, U.Water)
            Box(x1, y1, x2, y2, U.Box, this.gui.FocusedCtrl = this.rods ? U.Ink : U.Box, 4)
            x := x2 - 17 * d, y := (y1 + y2) / 2 - 2 * d
            Shape(this.rods.Enabled ? U.Ink : U.Edge, x - 4 * d, y, x + 4 * d, y, x, y + 5 * d)
        } else if id = this.bar.Hwnd {
            wide := (x2 - x1) * Min(1, 0.3 + this.values["Control"]), mid := (x1 + x2) / 2, y := (y1 + y2) / 2
            Box(x1, y1, x2, y2, U.Water), Box(x1, y1, x2, y2, U.Deep, U.Edge, 4)
            Box(mid - wide / 2, y1 + 3 * d, mid + wide / 2, y2 - 3 * d, Profiles.Kind(this.current)[4], , 3)
            DllCall("SetDCBrushColor", "Ptr", dc, "UInt", this.Bgr(U.Deep)), DllCall("SetDCPenColor", "Ptr", dc, "UInt", this.Bgr(U.Deep))
            DllCall("Ellipse", "Ptr", dc, "Int", mid - 9 * d, "Int", y - 4 * d, "Int", mid + 7 * d, "Int", y + 5 * d)
            Shape(U.Deep, mid + 4 * d, y, mid + 12 * d, y - 5 * d, mid + 12 * d, y + 5 * d)
        } else if this.buttons.Has(id) {
            b := this.buttons[id], ink := off ? U.Soft : U.Ink, box1 := down ? U.Edge : U.Box
            Box(x1, y1, x2, y2, U.Water)
            if b.look = "tab" {
                if focus
                    Box(x1, y1, x2, y2, U.Water, U.Soft, 4)
                Words(b.text, x1, x2, b.on ? U.Ink : U.Soft, 1)
                if b.on
                    Box(x1 + 8 * d, y2 - 3 * d, x2 - 8 * d, y2, U.Lemon)
            } else if b.look = "tick" {
                y := (y1 + y2) / 2, s := 8 * d
                Box(x1, y - s, x1 + 2 * s, y + s, b.on ? (off ? U.Edge : U.Lemon) : U.Box, focus ? U.Ink : U.Edge, 3)
                if b.on
                    Shape(U.Deep, x1 + 3 * d, y, x1 + 7 * d, y + 5 * d, x1 + 13 * d, y - 4 * d, x1 + 7 * d, y + 2 * d)
                Words(b.text, x1 + 26 * d, x2, ink)
            } else {
                strong := b.look = "main" || b.on
                if strong
                    box1 := off ? U.Box : down ? U.Soft : b.look = "main" ? U.Lemon : U.Ink
                else if b.look = "half" || off
                    box1 := down ? U.Edge : U.Water
                if strong && !off
                    ink := U.Deep
                Box(x1, y1, x2, y2, box1, focus ? (strong ? U.Coral : U.Ink) : strong ? box1 : b.look = "half" || off ? U.Edge : box1, 4)
                if b.key = ""
                    Words(b.text, x1, x2, ink, 1)
                else
                    Words(b.text, x1 + 12 * d, x2, ink), Words(b.key, x1, x2 - 12 * d, strong && !off ? U.Deep : U.Soft, 2)
            }
        }
        DllCall("RestoreDC", "Ptr", dc, "Int", saved)
        return true

        Box(l, t, r, b, fill, line := fill, round := 0) {
            DllCall("SetDCBrushColor", "Ptr", dc, "UInt", this.Bgr(fill)), DllCall("SetDCPenColor", "Ptr", dc, "UInt", this.Bgr(line))
            DllCall("RoundRect", "Ptr", dc, "Int", l, "Int", t, "Int", r, "Int", b, "Int", 2 * round * d, "Int", 2 * round * d)
        }
        Shape(colour, points*) {
            buf := Buffer(4 * points.Length)
            for p in points
                NumPut("Int", Round(p), buf, 4 * A_Index - 4)
            DllCall("SetDCBrushColor", "Ptr", dc, "UInt", this.Bgr(colour)), DllCall("SetDCPenColor", "Ptr", dc, "UInt", this.Bgr(colour))
            DllCall("Polygon", "Ptr", dc, "Ptr", buf, "Int", points.Length // 2)
        }
        Words(text, l, r, colour, align := 0) {      ; 0 left, 1 centre, 2 right
            rc := Buffer(16), NumPut("Int", Round(l), "Int", y1, "Int", Round(r), "Int", y2, rc)
            DllCall("SetTextColor", "Ptr", dc, "UInt", this.Bgr(colour))
            DllCall("DrawText", "Ptr", dc, "Str", text, "Int", -1, "Ptr", rc, "UInt", 0x8824 | align)
        }
    }
}
