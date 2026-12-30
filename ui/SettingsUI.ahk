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
        ["Bellona's Waraxe", 65, 0.20, 0xD9683A],
        ["Stellarwave Melody", 88, 0.10, 0xB4B5FF],
        ["Oppressor", 300, 0.10, 0x6F828E],
        ["Record Breaker", 70, 0.22, 0xD96C72],
        ["Black Fairy", 188, 0.08, 0x7A8C63],
        ["Xorcist", 75, 0.08, 0x8C8C8C],
        ["Castbound", "Infinite", 0.14, 0x7FFEC9],
        ["Lullaby", 90, 0.25, 0xF0D5BC],
        ["Remembrance", 100, -0.10, 0xA6A6A6],
        ["Chasm-Stalker", 135, 0.30, 0xA54748],
        ["Noiseform", 125, 0.00, 0x3FDF86],
        ["Doomsekkar Rod", 100, 0.10, 0x9D4FD8],
        ["Tryhard Rod", 80, -0.37, 0xE10304],
        ["Nates Blade", 119, 0.00, 0xAA2525],
        ["Ruinous Oath", 95, 0.08, 0xFF5A5A],
        ["Halibut Harpoon", 132, 0.10, 0x6A5FC0],
        ["Webweaver Rod", 125, 0.03, 0xC8303B],
        ["Fabulous Rod", 100, 0.00, 0xE9B9DC],
        ["D.R.E.D.", 145, 0.22, 0x55C4E0],
        ["Verdant Oath", 95, 0.10, 0x6FBF2F],
        ["Astraeus Serenade", 100, 0.30, 0x9E59FF],
        ["Masterline Rod", 1000, 0.20, 0xBFFBF9],
        ["Other rod",          "", 0.00, 0xB9CBC8]   ; always last: normal reeling
    ]
    ; Settings: type, then the allowed range or words, then the default.
    static Spec := Map(
        "Control",     ["float", -0.5, 0.7, 0.0],
        "Shaking",     ["word", ["Disabled", "Shake", "Smart"], "", "Smart"],
        "SmartWait",   ["int", 0, 10000, 2000],
        "CastMode",    ["word", ["Instant", "Perfect", "Timed"], "", "Instant"],
        "InstantHold", ["int", 20, 2000, 300],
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
        "ActionKey",   ["word", ["Shift", "Right click"], "", "Shift"],
        "Colours",     ["word", ["Recommended", "Own", "Lines"], "", "Recommended"],
        "OwnTolerance", ["int", 2, 40, 14],
        "OwnBar",      ["colours", "", "", ""],        ; the next five come from the colour picker
        "OwnFish",     ["colours", "", "", ""],
        "OwnGame",     ["colours", "", "", ""],
        "OwnBarY",     ["int", -300, 300, 0],
        "OwnFishY",    ["int", -30, 30, -22],
        "NavKey",      ["key", "", "", "\"],
        "Lamprey",     ["bool", 0, 1, false],
        "LogOn",       ["bool", 0, 1, true],
        "AutoSave",    ["bool", 0, 1, true])
    static Shared := ["NavKey", "Lamprey", "LogOn", "AutoSave"]     ; these belong to no rod
    static IsShared(key) => key = "NavKey" || key = "Lamprey" || key = "LogOn" || key = "AutoSave"

    static Init(path) {
        this.File := path
        try this.Repair()
        have := this.Names(true)
        for r in this.Rods
            if !this.Among(have, r[1])
                try this.Write(r[1], this.Defaults(r[1]))
        for key in this.Shared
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
        for key in this.Shared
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
        if s[1] = "colours" {                        ; up to 6, like FF00AA,12AB9F
            value := StrUpper(StrReplace(raw, " "))
            return RegExMatch(value, "^([0-9A-F]{6}(,[0-9A-F]{6}){0,5})?$") ? "" : "Pick the colours again."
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
; A frame with a menu, and one page per menu entry. Auto-save on: every change is saved to the
; chosen profile half a second after the last key. Off: the macro gets the changes with Save.
class SettingsUI {
    static Scale := 1.0                              ; on top of the Windows scaling, for tests
    static Version := "Early version", Home := "https://github.com/Filhao2019/Fisch-AFK-macro"
    static RodFiles := A_LineFile "\..\..\rods\"     ; where the macro includes them from
    ; A new page needs a line here (id, name, icon in Segoe MDL2 Assets) and a method "Page" id.
    static Pages := [
        ["Read",     "READ THIS", 0xE7BA],
        ["General",  "General",   0xE713],
        ["Cast",     "Cast",      0xE724],
        ["Shake",    "Shake",     0xE877],
        ["Minigame", "Minigame",  0xE7FC],
        ["Faq",      "FAQ",       0xE897],
        ["About",    "About",     0xE946]]
    ; Colours. None is close to one the macro looks for (white, the yellow bar, the fish marker),
    ; so the window cannot be taken for a prompt or a reel bar.
    static Back := 0x121212, Panel := 0x1B1B1B, Bar := 0x1E1E1E, Face := 0x2A2A2A, Hot := 0x383838
    static Deep := 0x0E0E0E, Edge := 0x8795A8, Line := 0x303030, Ink := 0xDDE1E6, Soft := 0x9AA3AD
    static Blue := 0x4EA1F7, Accent := 0x5EA6FF, Green := 0x22C55E, Red := 0xFF6B6B, Orange := 0xF0A04B
    static ViewH := 396                              ; height of a page on the screen

    ; callbacks: an object with one function per name (called without "this"), or an instance of
    ; a class with these methods.
    __New(callbacks) {
        this.cb := callbacks, this.page := "General", this.ask := "", this.next := "", this.running := this.paused := false
        this.drawn := Map(), this.fields := Map(), this.lists := Map(), this.pages := Map(), this.locked := []
        this.later := ObjBindMethod(this, "Flush"), this.names := [], this.msg := "", this.msgBad := false, this.hovered := 0, this.picker := ""
        this.values := Profiles.Get(), this.saved := this.values.Clone(), this.current := Profiles.Current()
        this.gui := Gui("-MaximizeBox -Resize", "Fisch macro"), this.gui.BackColor := this.Hex(SettingsUI.Back)
        this.gui.OnEvent("Close", (*) => (this.Leave(() => this.Call("Exit")), true))
        px := A_ScreenDPI / 96 * SettingsUI.Scale
        icons(size, weight) => DllCall("CreateFont", "Int", -Round(size * px), "Int", 0, "Int", 0, "Int", 0, "Int", weight, "UInt", 0
            , "UInt", 0, "UInt", 0, "UInt", 1, "UInt", 0, "UInt", 0, "UInt", 4, "UInt", 0, "Str", "Segoe MDL2 Assets", "Ptr")
        this.icons := icons(15, 400), this.small := icons(11, 700)
        this.tips := DllCall("CreateWindowEx", "UInt", 8, "Str", "tooltips_class32", "Ptr", 0, "UInt", 0x80000003
            , "Int", 0, "Int", 0, "Int", 0, "Int", 0, "Ptr", this.gui.Hwnd, "Ptr", 0, "Ptr", 0, "Ptr", 0, "Ptr")
        DllCall("uxtheme\SetWindowTheme", "Ptr", this.tips, "Str", "", "Str", "")     ; else its colours are fixed
        SendMessage 0x413, this.Bgr(SettingsUI.Face), 0, this.tips
        SendMessage 0x414, this.Bgr(SettingsUI.Ink), 0, this.tips
        SendMessage 0x418, 0, Round(300 * px), this.tips                              ; long tips get more lines
        for msg, method in Map(0x2B, "Paint", 0x100, "Key", 0x200, "Hover", 0x2A3, "Hover", 0x20A, "Wheel")
            OnMessage msg, ObjBindMethod(this, method)
        this.Build()
        for item in [[20, 1], [35, this.Bgr(SettingsUI.Back)], [36, this.Bgr(SettingsUI.Ink)]]   ; dark title bar
            try DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", this.gui.Hwnd, "UInt", item[1], "Int*", item[2], "UInt", 4)
        for size in [16, 32]
            SendMessage 0x80, A_Index - 1, this.Fish(Round(size * A_ScreenDPI / 96)), this.gui
        this.Load(), this.Asking(""), this.Turn("General")
    }

    ; --- For the macro ---
    Show(options := "") => this.gui.Show("w" Round(755 * SettingsUI.Scale) " h" Round(512 * SettingsUI.Scale) " " options)
    Hide() => this.gui.Hide()
    SetStatus(text) => this.Change(this.status, text)
    SetFights(count) {
        b := this.drawn[this.status.Hwnd], text := count (count = 1 ? " fight" : " fights")
        if b.fights != text
            b.fights := text, this.status.Redraw()
    }
    SetRunning(running, paused := false) {
        if running && !this.running
            this.Flush(), this.Asking(""), this.ClosePicker()
        this.running := !!running, this.paused := running && paused, this.status.Redraw()     ; the colour of the dot
        this.Refresh()
    }
    ; Before a start. False if a field is wrong (it is then shown), or if changes are not saved:
    ; the window asks what to do with them and then starts by itself.
    Ready() {
        if this.running
            return true
        if !this.Flush() {
            this.ShowWrong()
            return false
        }
        if !this.Dirty()
            return true
        this.Leave(() => this.Call("Start"))
        return false
    }
    ; Does next() now, or after a question if changes would be lost. Also for reload and exit keys.
    Leave(next) {
        if this.running || this.Flush() && !this.Dirty()
            next()
        else
            this.next := next, this.Asking("Leave")
    }

    ; --- Building blocks ---
    ; Sizes are for 100% scaling; AutoHotkey enlarges them for the Windows scaling. New controls go
    ; to the window this.on and are noted in the list this.into, to hide or move them together.
    Put(type, x, y, w, h, options := "", text := "") {
        s := SettingsUI.Scale, c := this.on.Add(type, "x" Round(x * s) " y" Round(y * s) " w" Round(w * s)
            . (h ? " h" Round(h * s) : "") " " options, text)
        this.into.Push({ctrl: c, y: y, at: "", shown: true})
        return c
    }
    ; q4: grey edges. The coloured ones of ClearType could make a colour the macro looks for.
    Font(size, colour := SettingsUI.Ink, weight := 400) {
        this.on.SetFont("norm q4 w" weight " s" Round(size * SettingsUI.Scale, 1) " c" this.Hex(colour), "Segoe UI")
    }
    Text(x, y, w, h, text, colour := SettingsUI.Blue, size := 9.5, weight := 400, back := SettingsUI.Panel, options := "") {
        this.Font(size, colour, weight)
        return this.Put("Text", x, y, w, h, "+0x80 Background" this.Hex(back) " " options, text)     ; 0x80: & is a normal character
    }
    ; Something that Paint() draws. look: plain, go, blue, danger, menu, tick, frame, status, note, bar or scroll.
    Own(type, x, y, w, h, look, more, options := "") {
        c := this.Put(type, x, y, w, h, options, more.HasOwnProp("text") ? more.text : "")
        more.ctrl := c, more.look := look, more.on := false, this.drawn[c.Hwnd] := more
        return c
    }
    ; A message in the bar: one or two lines, in the middle of the height.
    Message(x, w, colour, size := 9) {
        this.Font(size)
        return this.Own("Text", x, 77, w, 33, "note", {text: "", colour: colour}, "+0x10D")
    }
    Button(x, y, w, h, text, action, look := "plain", icon := 0, tip := "", back := SettingsUI.Panel) {
        this.Font(look = "tick" || look = "plain" ? 9.5 : 10, , look = "tick" || look = "plain" ? 400 : 600)
        c := this.Own("Button", x, y, w, h, look, {text: text, action: action, icon: icon, back: back})
        SendMessage 0xF4, 0xB, 0, c                  ; owner-drawn; as an option it is ignored
        c.OnEvent("Click", (*) => action()), c.OnEvent("DoubleClick", (*) => action())   ; two fast clicks are two
        if tip != ""
            this.Tip(c, tip)
        return c
    }
    ; The frame comes after its control, so that it lies behind.
    Frame(x, y, w, h, of, list := false) => this.Own("Text", x, y, w, h, "frame", {of: of, list: list, bad: false}, "+0x400010D")
    Edit(x, y, w, limit) {
        this.Font(9.5)
        e := this.Put("Edit", x + 6, y + 3, w - 12, 18, "-E0x200 -VScroll Limit" limit " Background" this.Hex(SettingsUI.Deep))
        frame := this.Frame(x, y, w, 24, e)
        e.OnEvent("Focus", (*) => (PostMessage(0xB1, 0, -1, e), frame.Redraw()))         ; select all: typing replaces it
        e.OnEvent("LoseFocus", (*) => frame.Redraw())
        return {edit: e, frame: frame, bad: false}
    }
    ; A dark dropdown: the light border and arrow of Windows are cut off, the frame draws its own.
    DropList(x, y, w, words, action) {
        this.Font(9.5)
        c := this.Put("DropDownList", x, y, w, 0, "r20 +0x210 Background" this.Hex(SettingsUI.Deep), words)
        this.drawn[c.Hwnd] := {ctrl: c, look: "list", words: words, on: false}, d := A_ScreenDPI / 96
        for part in [-1, 0]                          ; height of the box, then of the lines in the list
            SendMessage 0x153, part, Round((part ? 18 : 22) * SettingsUI.Scale * d), c
        c.GetPos(, , &cw, &ch)
        DllCall("SetWindowRgn", "Ptr", c.Hwnd, "Ptr", DllCall("CreateRectRgn", "Int", 3, "Int", 3
            , "Int", Round((cw - 26) * d), "Int", Round(ch * d) - 3, "Ptr"), "Int", 1)
        info := Buffer(64, 0), NumPut("UInt", 64, info)
        if DllCall("GetComboBoxInfo", "Ptr", c.Hwnd, "Ptr", info)                        ; dark scrollbar in the list
            DllCall("uxtheme\SetWindowTheme", "Ptr", NumGet(info, 56, "Ptr"), "Str", "DarkMode_Explorer", "Ptr", 0)
        frame := this.Frame(x, y, w, ch / SettingsUI.Scale, c, true)
        frame.OnEvent("Click", (*) => c.Enabled && (c.Focus(), PostMessage(0x14F, 1, 0, c)))
        c.OnEvent("Focus", (*) => frame.Redraw()), c.OnEvent("LoseFocus", (*) => frame.Redraw())
        c.OnEvent("Change", (*) => action(c.Value)), this.locked.Push(c)
        return c
    }
    Tip(c, text) {
        info := Buffer(72, 0), NumPut("UInt", 72, "UInt", 0x11, "Ptr", this.gui.Hwnd, "Ptr", c.Hwnd, info)
        NumPut("Ptr", StrPtr(text), info, 48), SendMessage(0x432, 0, info, this.tips)     ; it copies the text
    }

    ; --- Pages: cards with rows. when() tells if a card or a row is in use now ---
    Card(title, when := "", colour := SettingsUI.Blue) {
        this.made.cards.Push({rows: [], when: when}), this.Row(24)
        this.Text(28, 0, 440, 18, StrUpper(title), colour, 8.5, 700)
    }
    Row(h, when := "") {
        card := this.made.cards[this.made.cards.Length], this.into := []
        card.rows.Push({h: h, when: when, parts: this.into, card: card})
        return card.rows[card.rows.Length]
    }
    Help(text) => this.Tip(this.Text(474, 3, 16, 20, "?", , 10, 700, , "Center +0x100"), text)
    Field(key, label, help, when := "") {
        row := this.Row(28, when), f := {}
        name := this.Text(28, 4, 232, 20, label), f := this.Edit(266, 1, 200, 12), this.Help(help)
        f.row := row, f.page := this.made.id, f.label := name, this.fields[key] := f, this.locked.Push(f.edit)
        f.edit.OnEvent("Change", (*) => SetTimer(this.later, -500))
        f.edit.OnEvent("LoseFocus", (*) => this.Flush())
        this.Row(18, () => f.bad), f.note := this.Text(266, 0, 280, 16, "", SettingsUI.Red, 9)
    }
    ; values: what is saved for each word, if that is something else.
    List(key, label, help, words := Profiles.Spec[key][2], values := words, when := "") {
        this.Row(28, when), this.Text(28, 4, 232, 20, label)
        this.lists[key] := this.DropList(266, 1, 200, words, (n) => this.Pick(key, values[n])), this.Help(help)
        this.drawn[this.lists[key].Hwnd].values := values
    }
    ; Without a row of its own, so that it can share one. Uses the row that is open.
    Tick(key, x, w, text, y := 1, back := SettingsUI.Panel, tip := "") {
        c := this.Button(x, y, w, 24, text, (*) => this.Pick(key, !this.values[key]), "tick", , tip, back)
        this.drawn[c.Hwnd].is := key, this.locked.Push(c)
    }
    Lines(texts*) {
        for text in texts
            this.Row(20), this.Text(28, 0, 510, 18, "•  " text, SettingsUI.Ink, 9)
    }

    ; Text of any length: Windows breaks it into lines, and the row gets their height.
    Para(text, colour := SettingsUI.Ink, mark := "", weight := 400, gap := 6) {
        row := this.Row(0), x := mark = "" ? 28 : 50
        if mark != ""
            this.Text(28, 0, 20, 18, mark, SettingsUI.Blue, 9, 700)
        this.Text(x, 0, 538 - x, 0, text, colour, 9, weight).GetPos(, , , &h)
        row.h := Ceil(h / SettingsUI.Scale) + gap
    }
    Answers(title, pairs*) {
        this.Card(title)
        for text in pairs
            Mod(A_Index, 2) ? this.Para(text, , , 600, 2) : this.Para(text, SettingsUI.Soft, , , 10)
    }

    PageRead() {
        this.Card("Warning", , SettingsUI.Red)
        this.Para("Macros can get your account banned.", SettingsUI.Red, , 700)
        this.Para("Players have reported Fisch bans for using macros, and the game is said to have anti-AFK checks. This macro does nothing to avoid being detected. Use it at your own risk.")
        this.Card("Before you start")
        for text in ["Set Windows display scaling to 100%. Turn off HDR, Night Light and colour filters."
            , "Make Roblox full screen or maximized, and set its graphics to 1."
            , "Put your rod in slot 1 and equip it. Stand close to open water and face it."
            , "Turn off shift lock and zoom out of first person."
            , "Choose your rod in the Profile list at the top of this window."
            , "Press F1 to start. F2 pauses and F3 stops."]
            this.Para(text, , A_Index ".")
        this.Card("Good to know")
        for text in ["Every rod has its own settings. You can make your own profiles with the + button."
            , "For Perfect casts you must see the power bar beside your character. Keep grass and white scenery out of view."
            , "You can type the Control of your rod on the Minigame page. The macro also measures the bar in each fight."
            , "Something does not work? Look at the FAQ page."]
            this.Para(text, , "•")
    }
    PageGeneral() {
        this.Card("Hotkeys")
        for k in [["Start", "F1"], ["Pause or resume", "F2"], ["Stop", "F3"], ["Exit", "Shift + F3"], ["Show or hide the scan boxes", "F4"], ["Save a picture for your own colours", "F6"]]
            this.Row(24), this.Text(28, 2, 232, 20, k[1] ":"), this.Text(266, 2, 66, 20, k[2], SettingsUI.Ink)
        this.Button(336, -1, 130, 26, "Scan boxes", (*) => this.Call("Overlay"))
        this.Help("Draws boxes where the macro looks in Roblox, and shows the colour under the mouse. Roblox must be open.")
        this.Card("Recovery")
        this.Field("MaxResets", "Stop after failed resets in a row:", "A reset puts the rod away, takes it out and casts again. After this many without a fight the macro stops and tells you why.")
        this.Field("StallMs", "Reset when nothing happens for (ms):", "Normal: 15000, which is 15 seconds. Raise it if your fish take longer to bite with Shaking on Disabled.")
        this.Field("RodSlot", "Rod slot in the hotbar:", "The number key of your rod, 1 to 9. A reset uses it to put the rod away and take it out.")
        this.Field("CatchPause", "Longest wait after a catch (ms):", "Normal: 2000. The macro tries shorter waits by itself and goes back one step when a cast fails.")
        this.Card("Log")
        this.Row(28), this.Tick("LogOn", 28, 232, "Write a log file (all profiles)")
        this.Button(336, 0, 130, 26, "Open log", (*) => this.Call("OpenLog"))
        this.Help("FischMacro.log shows what the macro did, for example why it stopped.")
    }
    PageCast() {
        only(mode) => () => this.values["CastMode"] = mode
        this.Card("Mode")
        this.List("CastMode", "Cast mode:", "Instant: a short hold. Perfect: waits for the green zone of the power bar. Timed: a hold of any length.")
        this.Card("Timing")
        this.Field("InstantHold", "Hold time (ms):", "Normal: 300. How long the mouse button is held down for a cast.", only("Instant"))
        this.Field("ReleaseLead", "Release delay (ms):", "Normal: 85. Time from letting go to the game reacting. Raise it if the macro lets go too late.", only("Perfect"))
        this.Row(28, only("Perfect")), this.Tick("AutoLead", 28, 440, "Learn the release delay from each cast")
        this.Help("Recommended. It follows your ping. The number above is then only the first guess.")
        this.Field("CastHold", "Hold time (ms):", "Normal: 1000, which is one second. In Perfect mode the macro looks for the power bar for at least 1600 ms."
            , () => this.values["CastMode"] != "Instant")
        this.Card("Quick rules: Instant", only("Instant"))
        this.Lines("Holds the button for the hold time, then lets go. The fastest mode.", "Does not look at the power bar, so bright scenery cannot confuse it."
            , "Casts are short and rarely perfect.", "The rod does not cast? Raise the hold time a little.")
        this.Card("Quick rules: Perfect", only("Perfect"))
        this.Lines("Watches the power bar and lets go in the green zone.", "Stand so that you can see the whole bar beside your character."
            , "Keep grass, snow and other bright things out of view.", "Give it a few casts to learn the delay of your connection.")
        this.Card("Quick rules: Timed", only("Timed"))
        this.Lines("Holds the button for the same time in every cast.", "Does not look at the power bar, so bright scenery cannot confuse it."
            , "Change the hold time to change how far you cast.", "The bar goes up and down: too long can give a short cast again.")
    }
    PageShake() {
        used := () => this.values["Shaking"] != "Disabled"
        this.Card("Mode")
        this.List("Shaking", "Shaking:", "With less than 100% Lure Speed (bait and enchants included) the game shows shake buttons before the fight.")
        this.Row(24), this.shakeHint := this.Text(28, 2, 510, 18, "", SettingsUI.Soft, 9)
        this.Field("NavKey", "UI navigation key in Roblox:", "The key that turns on UI Navigation in Roblox, normally \. It is the same for all profiles.", used)
        this.Card("Timing", used)
        this.Field("SmartWait", "Wait before shaking (ms):", "Normal: 2000. How long Smart waits for the reel bar. After a cast that needed a shake it waits half as long."
            , () => this.values["Shaking"] = "Smart")
        this.Field("ShakeMax", "Longest wait for the fight (ms):", "Normal: 40000. Time from the bobber landing to the reel bar. After that the macro resets the rod.")
    }
    PageMinigame() {
        bar := () => this.HasBar(), words := [], values := []
        for r in Profiles.Rods
            words.Push(r[1]), values.Push(r[2] = "" ? "" : r[1])
        this.Card("Rod")
        this.List("Rod", "Play the minigame of:", "Some rods change the reeling minigame. The macro plays each of them in its own way.", words, values)
        this.Row(20), this.rodHint := this.Text(28, 2, 510, 18, "", SettingsUI.Soft, 9)
        this.Row(20), this.rodFacts := this.Text(28, 2, 510, 18, "", SettingsUI.Soft, 9)
        this.Row(20, () => Profiles.BuiltIn(this.current)), this.Text(28, 2, 510, 18, "This profile always plays its own rod. Copy it to choose another one.", SettingsUI.Soft, 9)
        this.Row(36, () => this.NoFile()), this.noFileHint := this.Text(28, 2, 510, 34, "", SettingsUI.Red, 9)
        this.Card("Bar colours", bar)
        own := () => this.values["Colours"] = "Own"
        this.List("Colours", "Colours to look for:", "Recommended fits the normal look of the rod. With a skin, or if the macro does not follow the bar, pick your own.", ["Recommended", "My own colours", "None: look for lines"], ["Recommended", "Own", "Lines"])
        this.Row(24, () => this.values["Colours"] = "Lines"), this.Text(28, 2, 510, 18, "For a skin or an unknown rod. Finds edges, not colours. Less exact, and it needs the right Control.", SettingsUI.Soft, 9)
        this.Row(24, () => this.values["Colours"] = "Recommended"), this.Text(28, 2, 510, 18, "Do you use a skin, or does the macro not follow the bar? Choose My own colours.", SettingsUI.Soft, 9)
        for text in ["Cast and reel one fish by yourself. Press F6 while you can see the bar and the fish marker.", "Press the button below. It shows that picture."
            , "Click the bar, then the marker. The window tells you each step and checks the result."]
            this.Row(20, own), this.Text(28, 0, 510, 18, A_Index ".  " text, SettingsUI.Ink, 9)
        this.Row(34, own), this.Button(266, 4, 200, 26, "Pick colours...", (*) => this.OpenPicker(), "blue"), this.pickHint := this.Text(28, 8, 232, 20, "", SettingsUI.Soft, 9)
        this.Field("OwnTolerance", "Allowed difference:", "Normal: 14. Raise it if the bar is lost now and then. Lower it if scenery is taken for the bar.", own)
        this.Card("Minigame key", () => InStr("|Record Breaker|Black Fairy|Oppressor|", "|" this.values["Rod"] "|"))
        this.List("ActionKey", "Special action:", "The key for Special Action in the settings of Fisch. This rod needs it at the right moment.")
        this.Card("Control bar", bar)
        this.Field("Control", "Control:", "The value on your rod's card in the game, with bait and enchants. 0.2 means 20%. More Control makes the bar wider.")
        this.Row(26), this.Text(28, 3, 232, 20, "Bar width:"), this.bar := this.Own("Text", 266, 1, 200, 22, "bar", {seen: ""}, "+0x10D")
        this.barHint := this.Text(474, 4, 88, 18, "", SettingsUI.Soft, 9)
        this.Card("Legionnaire Lamprey")
        this.Row(28), this.Tick("Lamprey", 28, 440, "Dodge its attacks and play its boss fight (all profiles)")
        this.Help("Moves the bar away from the red swords and orange fields, and plays the 60 seconds after the catch. Turn it off for other fish.")
        this.Card("Bar movement", bar)
        this.Field("ReelLag", "Delay of the bar (ms):", "Normal: 40. Time from a click to seeing the bar react.")
        this.Field("BarAccel", "Speed-up of the bar:", "Normal: 1. How fast the bar gains speed, in track widths per second squared. Only the first guess: the macro measures it while reeling.")
        this.Field("Brake", "Brake:", "Normal: 0.65. If the bar goes past the fish, lower it by 0.1. The macro then brakes earlier.")
        this.Card("Keys", () => !this.HasBar())
        this.Lines("This rod has notes and no control bar, so there is nothing to set here."
            , "In the game, leave its keys (D F J K) and the falling direction on their defaults.")
    }
    static RodHelp := Map(
        "", "Normal reeling: keeps the bar on the fish.",
        "Lemonade Serenade", "Follows the bar while it is squeezed. The lemon drops come by themselves.",
        "Pinion's Aria", "Follows the fish, and moves under each note just before it lands.",
        "Tranquility Rod", "Presses D F J K when a note reaches the line.",
        "Dreambreaker", "Notices when the controls are swapped, and swaps too.",
        "Requiem", "Presses and lets go every 0.2 seconds for the bonus.",
        "MiguRod", "Moves the bar away from the ! marks. Does not play the Shift counterattack.",
        "Bellona's Waraxe", "Reels both fish at once: left button for the left bar, right button for the right one.",
        "Stellarwave Melody", "Clicks the zodiac signs in the order in which they show up, and follows the fish.",
        "Oppressor", "Follows the fish and presses the action key when the corners around the ball close in.",
        "Record Breaker", "Follows the fish and presses the action key when the notch is on the yellow part.",
        "Black Fairy", "Follows the fish and presses the action key when the knife is over the star.",
        "Xorcist", "Follows the fish and right-clicks every 4 seconds to spend static.",
        "Castbound", "Follows the fish and the bar while it gets narrower.",
        "Lullaby", "Presses only while a part of the ring is lit, because other presses cost progress.",
        "Remembrance", "Follows the white fish.",
        "Chasm-Stalker", "Follows the fish, also through the whirlpools.",
        "Noiseform", "Follows the fish and goes to the zone that the big sign shows.",
        "Doomsekkar Rod", "Keeps the bar on the fish. The fish sets off the bombs by itself.",
        "Tryhard Rod", "Follows the fish with a very narrow bar. The rod needs a Control enchantment.",
        "Nates Blade", "Follows the fish and the bar while it gets wider.",
        "Ruinous Oath", "Follows the fish and the bar, which gets narrower and turns red.",
        "Halibut Harpoon", "Keeps the fish and the ! of the next harpoons in the bar together, if they fit.",
        "Webweaver Rod", "Keeps the bar on the fish. The venom works by itself.",
        "Fabulous Rod", "Follows the fish and the bar while it changes its width.",
        "D.R.E.D.", "Keeps both fish on the bar if they fit, otherwise the nearer one.",
        "Verdant Oath", "Keeps the fish in the green part, away from the wood on both sides.",
        "Astraeus Serenade", "Keeps the bar on the fish. The stars hit by themselves.",
        "Masterline Rod", "Keeps the bar on the fish. The rays hit by themselves.")
    ; Things in a minigame that the macro finds by their colour, so a skin can hide them.
    static GameMarks := Map(
        "Pinion's Aria", "a falling note",
        "MiguRod", "the dark outline of a ! mark",
        "Halibut Harpoon", "the round badge with the !",
        "Record Breaker", "the yellow part of the ring",
        "Black Fairy", "the green top of the knife")
    NoFile() => this.values["Rod"] != "" && !FileExist(SettingsUI.RodFiles this.values["Rod"] ".ahk")
    HasBar() => this.values["Rod"] != "Tranquility Rod" || this.NoFile()     ; without its file: normal reeling
    PageFaq() {
        this.Answers("When it gets stuck"
            , "What is a reset?", "Without a fight for a while, the macro puts the rod away, takes it out again and casts."
            , "Why did it stop by itself?", "It stops after 5 resets in a row without a fight, and shows a message. You can change the number on the General page. The log shows what happened before."
            , "It resets before a fish bites.", "With Shaking on Disabled, raise `"Reset when nothing happens for`" on the General page. With Smart or Shake, raise `"Longest wait for the fight`" on the Shake page.")
        this.Answers("Casting and shaking"
            , "Which modes look at the power bar?", "Only Perfect. Instant and Timed hold the button for a fixed time and let go."
            , "Perfect misses the green zone.", "It learns the release delay after each cast, so give it a few casts. You can also turn the learning off on the Cast page and change the delay. Raise it if the macro lets go too late."
            , "Perfect does not find the power bar.", "It lets go after about 1.6 seconds and goes on. With a longer hold time on the Cast page it waits that long."
            , "It casts too early after a catch.", "The macro shortens the wait after a catch until a cast fails once, then goes back a step. If it still happens, change the hold time on the Cast page."
            , "Why does it shake only sometimes?", "Smart shakes only if the reel bar does not come by itself.")
        this.Answers("Reeling"
            , "The bar goes past the fish.", "Lower Brake on the Minigame page by 0.1."
            , "The macro does not follow the bar.", "Some rods and skins have other colours. On the Minigame page, choose My own colours and follow the three steps."
            , "The scan boxes are in the wrong place.", "Press F4 during a fight. The lower box should fit the reel track. If it does not, change R_BAR in FischMacro.ahk, save the file and press F3.")
    }
    PageAbout() {
        this.Card("What it is")
        this.Para("Fisch macro fishes for you in the Roblox game Fisch: cast, shake, reel, repeat. It can also play the minigames of some special rods.")
        this.Para("It only reads pixels on the screen and sends normal mouse and keyboard input. It does not read the memory of the game or change the game.")
        this.Card("Project page")
        this.Row(30), this.Text(28, 5, 330, 20, StrReplace(SettingsUI.Home, "https://"), SettingsUI.Ink)
        this.Button(396, 0, 142, 26, "Open in browser", (*) => Run(SettingsUI.Home))
        this.Card("Credits")
        for text in ["The rules of the rods come from fischipedia.org."
            , "The lane layout for Tranquility Rod and the click speed for Requiem come from DeepFish by Yato."
            , "From DeepFish by Yato also come the idea to look for lines, the meaning of the signs of Noiseform and some bar colours."
            , "Shaking with only the keyboard follows what FischMate does."
            , "No code was copied from DeepFish or FischMate."
            , "The first colours and screen areas come from public Fisch macros and from measurements in the game."
            , "Bar colours of 14 rods and the layout of Stellarwave Melody and Lullaby: FischMacro by NoOnesZ (MIT licence)."
            , "The place of Black Fairy's knife and the buttons for Bellona's Waraxe: FischFlow by Dimasbdev."]
            this.Para(text, , "•")
    }

    ; --- Colour picker: shows the picture that F6 saved, at its real size, and guides through it ---
    static Picture := A_ScriptDir "\FischBar.bmp"
    static PictureTop := 0.25, PictureHigh := 0.67, BarAt := 0.8555     ; as shares of the game's height; see PICTURE
    OpenPicker() {
        if this.running
            return
        if !FileExist(SettingsUI.Picture)
            return this.Say("There is no picture yet. Reel a fish by yourself and press F6 in the game.", true)
        this.ClosePicker(), this.Say("")
        raw := FileRead(SettingsUI.Picture, "RAW"), w := NumGet(raw, 18, "Int"), h := NumGet(raw, 22, "Int")
        old := this.on, was := this.into, S := SettingsUI
        g := Gui("+Owner" this.gui.Hwnd " -DPIScale -MinimizeBox", "Pick your colours"), g.BackColor := this.Hex(S.Bar)
        g.OnEvent("Close", (*) => this.ClosePicker())
        for item in [[20, 1], [35, this.Bgr(S.Back)], [36, this.Bgr(S.Ink)]]       ; dark title bar
            try DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", g.Hwnd, "UInt", item[1], "Int*", item[2], "UInt", 4)
        p := this.picker := {gui: g, raw: raw, w: w, h: h, step: 1, bar: [], fish: [], game: [], barY: 0, fishY: -22, ready: false, keys: []}
        this.on := g, this.into := [], u := S.Scale
        for part in [["bar", "1  Bar"], ["fish", "2  Fish marker"], ["game", "3  Minigame"]]
            if A_Index < 3 || S.GameMarks.Has(this.values["Rod"])
                p.keys.Push(this.Button(12 + 142 * (A_Index - 1), 10, 134, 30, part[2], this.PickStep.Bind(this, A_Index), "plain", , , S.Bar))
        this.Button(446, 10, 112, 30, "Undo click", (*) => this.PickUndo(), "plain", , , S.Bar)
        p.use := this.Button(570, 10, 172, 30, "Use these colours", (*) => this.PickUse(), "blue", , , S.Bar)
        this.Button(754, 10, 90, 30, "Cancel", (*) => this.ClosePicker(), "plain", , , S.Bar)
        this.Font(10.5, S.Ink), p.text := this.Put("Text", 14, 50, 830, 42, "+0x80 Background" this.Hex(S.Bar))
        p.top := Round(98 * u), p.lines := []
        for colour in [S.Green, S.Green, S.Accent]       ; where the macro sees the bar's ends and the marker
            p.lines.Push(g.Add("Text", "x0 y0 w3 h40 Hidden Background" this.Hex(colour)))
        p.pic := g.Add("Picture", "x0 y" p.top " w" w " h" h " +0x4000000", S.Picture)
        p.pic.OnEvent("Click", (*) => Clicked()), p.pic.OnEvent("DoubleClick", (*) => Clicked())
        this.on := old, this.into := was, this.PickStep(1)
        g.Show((this.HasOwnProp("quiet") ? "Hide" : "") " w" Max(w, Round(860 * u)) " h" p.top + h)
        Clicked() {
            at := Buffer(8), DllCall("GetCursorPos", "Ptr", at), DllCall("ScreenToClient", "Ptr", p.pic.Hwnd, "Ptr", at)
            this.PickAt(NumGet(at, 0, "Int"), NumGet(at, 4, "Int"))
        }
    }
    ClosePicker() {
        if !p := this.picker
            return
        this.picker := ""
        for hwnd, b in this.drawn.Clone()                ; its buttons are gone too
            if b.ctrl.Gui.Hwnd = p.gui.Hwnd
                this.drawn.Delete(hwnd)
        p.gui.Destroy()
    }
    PickStep(n, *) {
        p := this.picker, p.step := n
        this.PickSay(n = 1 ? "Click the coloured bar, at the middle of its height and beside the arrow. If it has several colours, click each one (up to 6)."
            : n = 2 ? "Click the thin fish marker where it sticks out above or below the bar, not the small fish picture."
            : "Click " SettingsUI.GameMarks.Get(this.values["Rod"], "") ". If you cannot see it, press F6 again at the right moment, or leave this step out.")
    }
    PickSay(text, colour := SettingsUI.Ink) {
        p := this.picker, p.text.SetFont("c" this.Hex(colour)), this.SetText(p.text, text)
        for key in p.keys {
            list := p.%["bar", "fish", "game"][A_Index]%, name := ["1  Bar", "2  Fish marker", "3  Minigame"][A_Index]
            this.Change(key, name (list.Length ? "  (" list.Length ")" : ""), , A_Index = p.step ? "blue" : "plain")
        }
        p.ready := p.bar.Length && p.fish.Length, this.Enable(p.use, p.ready)
    }
    PickAt(x, y) {
        p := this.picker
        if x < 0 || y < 0 || x >= p.w || y >= p.h
            return
        c := NumGet(p.raw, 54 + ((p.h - 1 - y) * p.w + x) * 4, "UInt") & 0xFFFFFF, hex := this.Hex(c)
        high := (SettingsUI.PictureTop + y / p.h * SettingsUI.PictureHigh - SettingsUI.BarAt) * 1080     ; from the normal bar, in pixels at 1080
        list := p.%["bar", "fish", "game"][p.step]%
        for old in list
            if this.Close(old, hex, 3)
                return this.PickSay("You already have this colour. Click another place.", SettingsUI.Orange)
        if list.Length >= 6
            return this.PickSay("Six colours are the most. Undo one first.", SettingsUI.Orange)
        if p.step = 1 {
            if !p.bar.Length {                           ; a click that is a little off means the usual height
                usual := this.Call("BarHeight"), usual := usual = "" ? 0 : usual
                p.barY := Round(Abs(high - usual) <= 18 ? usual : high)
            } else if Abs(high - p.barY) > 24
                return this.PickSay("That is too far above or below your first click. Click on the bar.", SettingsUI.Orange)
        } else if p.step = 2 {
            if !p.bar.Length
                return (this.PickStep(1), this.PickSay("The bar comes first: click its colour.", SettingsUI.Orange))
            if Abs(high - p.barY) > 32
                return this.PickSay("That is not the marker. It is the thin upright line that crosses the bar. Click just above or below the bar.", SettingsUI.Orange)
            for old in p.bar
                if this.Close(old, hex, 14)
                    return this.PickSay("This is the colour of the bar. Click the marker just above or below the bar.", SettingsUI.Orange)
            if !p.fish.Length
                p.fishY := Round(Max(-30, Min(30, high - p.barY)))
        }
        list.Push(hex), this.PickCheck()
    }
    Close(a, b, tol) {
        a := Integer("0x" a), b := Integer("0x" b)
        return Max(Abs((a >> 16) - (b >> 16)), Abs((a >> 8 & 255) - (b >> 8 & 255)), Abs((a & 255) - (b & 255))) <= tol
    }
    PickUndo() {
        list := this.picker.%["bar", "fish", "game"][this.picker.step]%
        if list.Length
            list.Pop()
        this.PickCheck()
    }
    PickValues() {
        p := this.picker, v := this.values.Clone(), v["Colours"] := "Own", v["OwnBarY"] := p.barY, v["OwnFishY"] := p.fishY
        for key in ["OwnBar", "OwnFish", "OwnGame"] {
            text := ""
            for c in p.%["bar", "fish", "game"][A_Index]%
                text .= (text = "" ? "" : ",") c
            v[key] := text
        }
        return v
    }
    ; Lets the macro read the picture with these colours, shows where it sees the bar, and says what to do next.
    PickCheck() {
        p := this.picker, S := SettingsUI, found := this.Call("TestLook", this.PickValues())
        for line in p.lines
            line.Visible := false
        if !p.bar.Length || !p.fish.Length
            return p.bar.Length ? this.PickSay("Good. More colours in the bar? Click them too. Then press `"2  Fish marker`".") : this.PickStep(p.step)
        if !IsObject(found)
            return this.PickSay("Picked. Press `"Use these colours`".")
        y := p.top + ((S.BarAt + p.barY / 1080 - S.PictureTop) / S.PictureHigh) * p.h - 20
        for x in [found.left, found.right, found.fish]
            if x != ""
                p.lines[A_Index].Move(Round(x * p.w) - 1, Round(y)), p.lines[A_Index].Visible := true
        if found.left = ""
            this.PickSay("The bar is not found yet. Press `"1  Bar`" and click more of its colours, left and right of the marker.", S.Orange)
        else if found.fish = ""
            this.PickSay("The bar is found, the marker is not. Press `"2  Fish marker`", undo, and click the middle of the thin line again.", S.Orange)
        else if found.fish < found.left - 0.01 || found.fish > found.right + 0.01 || found.wide > 0.97
            this.PickSay("Something else has these colours too. The lines show what was found. Undo the last click, or lower the allowed difference.", S.Orange)
        else
            this.PickSay("Bar and marker are found: the bar is " Round(100 * found.wide) "% of the track. The lines should be at both ends of the bar and on the marker."
                . (p.keys.Length > 2 && !p.game.Length ? " Next: `"3  Minigame`", if its colour is different too." : " If so, press `"Use these colours`"."), S.Green)
    }
    PickUse() {
        if !this.picker.ready
            return
        for key, v in this.PickValues()
            this.values[key] := v
        this.ClosePicker(), this.Flush()
    }

    static ShakeHelp := Map(
        "Disabled", "Never presses a key. For rods with 100% Lure Speed or more.",
        "Shake", "Shakes right after the cast, until the fight starts.",
        "Smart", "Waits for the reel bar first. Shakes only if it does not show up.")

    ; --- The frame around the pages ---
    Build() {
        U := SettingsUI, this.on := this.gui, this.into := []
        h := this.Fish(Round(30 * A_ScreenDPI / 96 * U.Scale))
        this.Put("Picture", 16, 13, 30, 30, "Background" this.Hex(U.Bar), "HICON:" h)
        this.Text(52, 11, 130, 26, "Fisch macro", , 14, 700, U.Bar)
        this.Text(18, 45, 160, 18, U.Version, U.Soft, 9, , U.Bar)
        this.Font(9.5)
        this.status := this.Own("Text", 270, 17, 350, 36, "status", {text: "Idle", fights: "0 fights"}, "+0x10D")
        this.stop := this.Button(538, 17, 82, 36, "Stop", (*) => this.Call("Stop"), "danger", 0xE71A, "F3")
        this.start := this.Button(632, 17, 108, 36, "Start", (*) => this.running ? this.Call("Pause") : this.Ready() && this.Call("Start")
            , "go", 0xE768, "F1 starts, F2 pauses and resumes")

        this.into := this.tools := []
        this.Text(18, 84, 46, 20, "Profile:", , , , U.Bar)
        this.rods := this.DropList(68, 81, 170, [], (n) => this.Choose(n))
        for b in [["New", 0xE710, "New profile"], ["Copy", 0xE8C8, "Copy this profile"], ["Reset", 0xE777, "Reset this profile to its defaults"], ["Delete", 0xE74D, "Delete this profile"]]
            this.%b[1]% := this.Button(212 + 32 * A_Index, 80, 28, 26, "", this.Question.Bind(this, b[1]), b[1] = "Delete" ? "danger" : "plain", b[2], b[3])
            , this.locked.Push(this.%b[1]%)
        this.note := this.Message(380, 160, U.Soft)
        this.save := this.Button(546, 80, 92, 26, "Save", (*) => this.SaveNow(), "blue", 0xE74E, "The macro uses changes after they are saved"), this.locked.Push(this.save)
        this.Tick("AutoSave", 650, 92, "Auto-save", 81, U.Bar, "Saves every change by itself")

        this.into := this.asks := []                 ; takes the place of these tools
        this.sure := this.Message(18, 420, U.Ink, 9.5)
        this.no := this.Button(446, 80, 92, 26, "Discard", (*) => this.Answer(false), "danger")
        this.yes := this.Button(546, 80, 92, 26, "Create", (*) => this.Answer(), "blue")
        this.Button(646, 80, 94, 26, "Cancel", (*) => this.Asking(""))
        this.into := this.naming := []
        this.name := this.Edit(178, 81, 170, 60), this.nameNote := this.Message(358, 180, U.Red)

        this.into := [], this.menu := Map()
        for p in U.Pages
            this.menu[p[1]] := this.Button(0, 122 + 38 * (A_Index - 1), 168, 34, p[2], this.Turn.Bind(this, p[1]), "menu", p[3], , U.Bar)
        this.scroller := this.Own("Text", 743, 124, 8, U.ViewH - 16, "scroll", {seen: ""}, "+0x10D")
        this.scroller.OnEvent("Click", (*) => this.Drag())
        for r in [[0, 70, 755, 1, U.Line], [0, 115, 755, 1, U.Line], [0, 0, 755, 115, U.Bar], [0, 116, 174, U.ViewH, U.Bar]]
            this.Put("Text", r[1], r[2], r[3], r[4], "+0x4000000 Background" this.Hex(r[5]))

        for p in U.Pages {
            this.on := Gui("-Caption +E0x10000 +Parent" this.gui.Hwnd), this.on.BackColor := this.Hex(U.Back)     ; E0x10000: Tab goes into it
            this.made := this.pages[p[1]] := {id: p[1], gui: this.on, cards: [], scroll: 0, height: 0}
            if HasMethod(this, "Page" p[1])
                this.%"Page" p[1]%()
            for card in this.made.cards             ; behind the rows, so they come last
                this.into := [], card.back := this.Put("Text", 12, 0, 552, 10, "+0x4000000 Background" this.Hex(U.Panel)), card.part := this.into[1]
        }
    }
    ; Places the cards and rows in use, one below the other. Only what changed is touched.
    Layout() {
        p := this.pages[this.page], s := SettingsUI.Scale, y := 8 - p.scroll, todo := []
        Place(part, on, y, h := "") {
            if on != part.shown || on && (part.at != y || h != "" && part.h != h)
                todo.Push([part, on, y, h])
        }
        for card in p.cards {
            on := card.when = "" || card.when.Call(), top := y, y += 10
            for row in card.rows {
                show := on && (row.when = "" || row.when.Call())
                for part in row.parts
                    Place(part, show, y + part.y)
                y += show ? row.h : 0
            }
            if !card.part.HasOwnProp("h")
                card.part.h := 0
            y += 6, Place(card.part, on, top, y - top)
            y := on ? y + 10 : top
        }
        p.height := y + p.scroll - 2
        if p.scroll > most := Max(0, p.height - SettingsUI.ViewH) {
            p.scroll := most
            return this.Layout()
        }
        if todo.Length {
            live := p.gui.Hwnd && WinGetStyle(p.gui) & 0x10000000
            if live                                  ; WM_SETREDRAW: draw once, at the end
                SendMessage 0xB, 0, 0, p.gui
            for t in todo {
                part := t[1], c := part.ctrl
                if t[2]
                    c.Move(, Round(t[3] * s), , t[4] = "" ? unset : Round(t[4] * s)), part.at := t[3]
                if t[4] != ""
                    part.h := t[4]
                if part.shown != t[2]
                    c.Visible := part.shown := t[2]
            }
            if live
                SendMessage(0xB, 1, 0, p.gui), DllCall("RedrawWindow", "Ptr", p.gui.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x85)
        }
        b := this.drawn[this.scroller.Hwnd], seen := p.height " " p.scroll
        if b.seen != seen
            b.seen := seen, this.scroller.Visible := most > 0, this.scroller.Redraw()
    }
    ScrollTo(y) {
        p := this.pages[this.page], y := Round(Max(0, Min(y, p.height - SettingsUI.ViewH)))
        if y != p.scroll
            p.scroll := y, this.Layout()
    }
    Wheel(wParam, lParam, msg, hwnd) {
        if !this.Mine(hwnd)
            return
        for , b in this.drawn
            if b.look = "list" && SendMessage(0x157, 0, 0, b.ctrl)     ; an open list scrolls itself
                return
        this.ScrollTo(this.pages[this.page].scroll - (wParam << 32 >> 48) / 120 * 56)
        return 0                                     ; so that a closed list does not change its value
    }
    Drag() {
        MouseGetPos , &from
        p := this.pages[this.page], start := p.scroll, this.scroller.GetPos(, , , &h)
        while GetKeyState("LButton", "P") {
            MouseGetPos , &y
            this.ScrollTo(start + (y - from) * 96 / A_ScreenDPI / h * p.height)
            Sleep 10
        }
    }
    ; Brings the control with the focus into view.
    Reveal() {
        c := this.gui.FocusedCtrl, p := this.pages[this.page]
        if !c || c.Gui.Hwnd != p.gui.Hwnd
            return
        c.GetPos(, &y, , &h), y /= SettingsUI.Scale, h /= SettingsUI.Scale
        if y < 8 || y + h > SettingsUI.ViewH - 12
            this.ScrollTo(p.scroll + y - (y < 8 ? 40 : SettingsUI.ViewH - 40 - h))
    }

    ; --- What the user does ---
    Call(name, args*) {
        if this.cb.HasOwnProp(name)
            return (f := this.cb.%name%)(args*)
        if HasMethod(this.cb, name)
            return this.cb.%name%(args*)
    }
    Mine(hwnd) => hwnd = this.gui.Hwnd || DllCall("IsChild", "Ptr", this.gui.Hwnd, "Ptr", hwnd)
    ; Enter presses the focused button, or confirms what was typed. Escape cancels a question.
    Key(wParam, lParam, msg, hwnd) {
        if this.picker && wParam = 27 && WinActive(this.picker.gui)
            return (this.ClosePicker(), 0)
        if !this.Mine(hwnd)
            return
        b := this.drawn.Get(hwnd, "")
        if wParam = 9
            SetTimer () => this.Reveal(), -30
        else if b && b.look = "list" && SendMessage(0x157, 0, 0, hwnd)
            return
        else if wParam = 27 && this.ask != ""
            this.Asking("")
        else if wParam = 13 {
            if lParam & 0x40000000                   ; held down: only once
                return 0
            if b && b.HasOwnProp("action")
                b.action.Call()
            else if this.ask != ""
                this.Answer()
            else
                this.Flush()
            return 0
        }
    }
    Hover(wParam, lParam, msg, hwnd) {
        now := msg = 0x200 && this.drawn.Has(hwnd) ? hwnd : 0, was := this.hovered
        if now = was
            return
        this.hovered := now
        for h in [was, now]
            if h
                this.drawn[h].ctrl.Redraw()
        if now {                                     ; asks Windows to tell when the mouse leaves
            ask := Buffer(24, 0), NumPut("UInt", 24, "UInt", 2, "Ptr", now, ask)
            DllCall("TrackMouseEvent", "Ptr", ask)
        }
    }
    Turn(id, *) {
        s := SettingsUI.Scale, old := this.page, this.page := id
        this.Refresh()
        this.pages[id].gui.Show("NoActivate x" Round(174 * s) " y" Round(116 * s) " w" Round(566 * s) " h" Round(SettingsUI.ViewH * s))
        if old != id
            this.pages[old].gui.Hide()
    }
    Choose(n) {
        name := this.names[n], this.ShowName()       ; back to the old one until it is decided
        Change() {
            if this.Do(() => Profiles.Select(name))
                this.Load(), this.Call("Changed", this.saved.Clone())
        }
        if !this.running && name != this.current
            this.Leave(Change)
    }
    Pick(key, value) {
        if this.running
            return
        this.Flush()
        if key = "AutoSave" && !this.Do(() => Profiles.Save(this.current, Map(key, value)))
            return                                   ; the switch itself is always saved at once
        if key = "AutoSave"
            this.saved[key] := value, this.Say("")
        this.values[key] := value, this.Flush()
    }
    ; Reads and checks all fields, and saves if Auto-save is on. Returns false if one is wrong.
    Flush() {
        SetTimer this.later, 0
        if this.running
            return true
        good := true
        for key, f in this.fields {
            r := f.row, wrong := ""
            if (r.when = "" || r.when.Call()) && (r.card.when = "" || r.card.when.Call()) {
                if (wrong := Profiles.Check(key, f.edit.Value, &v)) = ""
                    this.values[key] := v
                else
                    good := false
            } else if f.edit.Value != text := Profiles.Show(this.values[key])
                f.edit.Value := text                 ; not in use and not visible
            f.bad := wrong != "", b := this.drawn[f.frame.Hwnd], this.SetText(f.note, wrong)
            if b.bad != f.bad
                b.bad := f.bad, f.frame.Redraw()
        }
        if good && this.msgBad
            this.Say("")
        if this.values["AutoSave"] && this.Dirty()
            this.Commit()
        this.Refresh()
        return good
    }
    Dirty() {
        for key, v in this.values
            if !(v == this.saved[key])
                return true
        return false
    }
    Commit() {
        if !this.Do(() => Profiles.Save(this.current, this.values))
            return false
        this.saved := this.values.Clone(), this.Say("Saved.")
        this.Call("Changed", this.saved.Clone())
        return true
    }
    SaveNow() {
        if !this.Flush()
            this.ShowWrong()
        else if !this.Dirty()
            this.Say(this.msgBad ? this.msg : "Everything is saved.", this.msgBad)
        else
            this.Commit(), this.Refresh()
    }
    ShowWrong() {
        for , f in this.fields
            if f.bad {
                if f.page != this.page
                    this.Turn(f.page)
                f.frame.GetPos(, &y), this.ScrollTo(this.pages[f.page].scroll + y / SettingsUI.Scale - 150)
                this.Focus(f.edit)
                break
            }
        this.Say("Correct the marked field first.", true)
    }
    Focus(c) => WinActive(this.gui.Hwnd) ? c.Focus() : 0       ; never takes the focus from the game
    ; New, Copy, Reset or Delete. The first two leave this profile, so they ask about changes first.
    Question(what, *) => what = "New" || what = "Copy" ? this.Leave(() => this.Asking(what)) : this.Asking(what)
    ; Asks in the bar with the profile. "" ends that.
    Asking(what) {
        this.ask := what, make := what = "New" || what = "Copy", bad := false
        for , f in this.fields
            bad := bad || f.bad
        this.Change(this.sure, what = "New" ? "Name of the new profile:" : what = "Copy" ? "Name of the copy:"
            : what = "Reset" ? "Reset all settings of '" this.current "'?" : what = "Delete" ? "Delete '" this.current "'? This cannot be undone."
            : bad ? "The marked field is wrong and cannot be saved." : "Your changes are not saved yet.")
        this.Change(this.yes, make ? "Create" : what = "Leave" ? "Save" : what, , what = "Reset" || what = "Delete" ? "danger" : "blue")
        if make
            this.name.edit.Value := what = "New" ? "" : SubStr(this.current, 1, 35) " copy", this.Change(this.nameNote, "")
        for p in this.tools
            p.ctrl.Visible := what = ""
        for p in this.asks
            p.ctrl.Visible := what != ""
        for p in this.naming
            p.ctrl.Visible := make
        this.sure.Move(, , Round((make ? 156 : 420) * SettingsUI.Scale))
        this.no.Visible := what = "Leave", this.yes.Visible := what != "" && !(what = "Leave" && bad)
        this.Refresh(), this.Focus(what = "" ? this.rods : make ? this.name.edit : this.yes.Visible ? this.yes : this.no)
    }
    Answer(yes := true) {
        what := this.ask, name := Trim(this.name.edit.Value), old := this.current
        if what = "" || this.running
            return
        if what = "Leave" {
            if yes && !(this.Flush() && (!this.Dirty() || this.Commit()))
                return this.Asking(what)             ; still wrong, or the file cannot be written
            if !yes
                this.Load()
            next := this.next, this.Asking("")
            return next()
        }
        if what = "New" || what = "Copy" {
            if (wrong := Profiles.NameError(name)) != ""
                return this.Change(this.nameNote, wrong)
            job := () => (Profiles.Add(name, what = "New" ? "" : old), Profiles.Select(name))
        } else
            job := () => what = "Delete" ? Profiles.Remove(old) : Profiles.ResetToDefaults(old)
        done := this.Do(job)
        if done
            this.Load(), this.Say(what = "Delete" ? "Deleted." : what = "Reset" ? "Reset to the defaults." : "Created.")
        this.Asking("")
        if done
            this.Call("Changed", this.saved.Clone())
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
    ; Fills the window with the current profile, as it is in the file.
    Load() {
        this.current := Profiles.Current(), this.saved := Profiles.Get(this.current), this.values := this.saved.Clone()
        this.names := Profiles.Names(), this.drawn[this.rods.Hwnd].words := this.names
        this.rods.Delete(), this.rods.Add(this.names), this.ShowName()
        for key, f in this.fields
            f.edit.Value := Profiles.Show(this.values[key])
        this.Say(""), this.Flush()
    }
    ShowName() {
        for name in this.names
            if name = this.current
                this.rods.Choose(A_Index)
    }
    Refresh() {
        U := SettingsUI, v := this.values, run := this.running, own := Profiles.BuiltIn(this.current)
        for c in this.locked
            this.Enable(c, !run && !(own && (c = this.Delete || c = this.lists["Rod"])))
        this.Change(this.start, run ? (this.paused ? "Resume" : "Pause") : "Start", run && !this.paused ? 0xE769 : 0xE768, run && !this.paused ? "blue" : "go")
        if this.stop.Visible != run                  ; Stop takes its place from the status box
            this.stop.Visible := run, this.status.Move(Round((run ? 178 : 270) * U.Scale)), this.status.Redraw()
        for key, c in this.lists
            for word in this.drawn[c.Hwnd].values
                if word = v[key] && c.Value != A_Index
                    c.Choose(A_Index)
        for , b in this.drawn {
            on := b.HasOwnProp("is") ? !!v[b.is] : b.look = "menu" && b.ctrl = this.menu[this.page]
            if on != b.on
                b.on := on, b.ctrl.Redraw()
        }
        this.SetText(this.shakeHint, U.ShakeHelp[v["Shaking"]])
        this.SetText(this.fields["CastHold"].label, v["CastMode"] = "Timed" ? "Hold time (ms):" : "Hold time without a power bar (ms):")
        rod := this.RodLine(), b := this.drawn[this.bar.Hwnd], seen := v["Control"] " " v["Rod"]
        this.SetText(this.rodHint, U.RodHelp.Get(v["Rod"], ""))
        this.SetText(this.rodFacts, rod[2] = "" ? "See the rod's card for its Lure Speed and Control."
            : "The rod alone has " rod[2] (rod[2] is Number ? "%" : "") " Lure Speed and " Profiles.Show(rod[3]) " Control.")
        this.SetText(this.noFileHint, "The file rods\" v["Rod"] ".ahk is missing, so this rod gets normal reeling. Download the file and press F3, or choose Other rod.")
        this.SetText(this.pickHint, v["OwnBar"] = "" || v["OwnFish"] = "" ? "Not picked yet: uses Recommended." : "Picked: bar, marker" (v["OwnGame"] = "" ? "." : " and minigame."))
        this.SetText(this.barHint, Round(100 * Max(0.02, Min(1, 0.3 + v["Control"]))) "% of track")
        if b.seen != seen
            b.seen := seen, this.bar.Redraw()
        dirty := !run && !this.msgBad && this.Dirty(), b := this.drawn[this.note.Hwnd]
        ink := this.msgBad && !run ? U.Red : dirty ? U.Orange : U.Soft
        if b.colour != ink
            b.colour := ink, this.note.Redraw()
        this.Change(this.note, run ? "Stop the macro to change settings." : dirty ? "Not saved yet. Press Save to use the changes." : this.msg)
        this.Layout()
    }
    RodLine() {                                      ; of the chosen rod, in Profiles.Rods
        for r in Profiles.Rods
            if r[1] = this.values["Rod"]
                return r
        return Profiles.Rods[Profiles.Rods.Length]   ; "" is normal reeling
    }
    Say(text, bad := false) {
        this.msg := text, this.msgBad := bad, this.Refresh()
    }
    Enable(c, on) {
        if c.Enabled != on {
            c.Enabled := on
            for , b in this.drawn
                if b.look = "frame" && b.of = c
                    b.ctrl.Redraw()
        }
    }
    ; Another text, icon or look for something that Paint() draws.
    Change(c, text, icon := "", look := "") {
        b := this.drawn[c.Hwnd]
        if b.text == String(text) && (look = "" || look = b.look)
            return
        b.text := c.Text := String(text), b.look := look = "" ? b.look : look
        if icon != ""
            b.icon := icon
        c.Redraw()
    }
    ; Only on a change: less flicker, and the macro calls this often.
    SetText(c, text) {
        if !(c.Text == String(text))
            c.Text := text
    }
    Hex(rgb) => Format("{:06X}", rgb)
    Bgr(rgb) => (rgb & 255) << 16 | rgb & 0xFF00 | rgb >> 16

    ; The program's own small fish as an icon, drawn with GDI+ for smooth edges.
    Fish(size) {
        DllCall("LoadLibrary", "Str", "gdiplus"), start := Buffer(24, 0), NumPut("UInt", 1, start)
        DllCall("gdiplus\GdiplusStartup", "Ptr*", &token := 0, "Ptr", start, "Ptr", 0)
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", size, "Int", size, "Int", 0, "Int", 0x26200A, "Ptr", 0, "Ptr*", &pic := 0)
        DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", pic, "Ptr*", &g := 0), DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", g, "Int", 4)
        Shape(colour, method, points*) {             ; points in hundredths of the size
            buf := Buffer(4 * points.Length)
            for n in points
                NumPut("Float", n * size / 100, buf, 4 * A_Index - 4)
            DllCall("gdiplus\GdipCreateSolidFill", "UInt", 0xFF000000 | colour, "Ptr*", &brush := 0)
            if method = "curve"
                DllCall("gdiplus\GdipFillClosedCurve", "Ptr", g, "Ptr", brush, "Ptr", buf, "Int", points.Length // 2)
            else
                DllCall("gdiplus\GdipFillPolygon", "Ptr", g, "Ptr", brush, "Ptr", buf, "Int", points.Length // 2, "Int", 0)
            DllCall("gdiplus\GdipDeleteBrush", "Ptr", brush)
        }
        Shape(SettingsUI.Accent, "line", 38, 50, 3, 22, 12, 50, 3, 78)                   ; tail
        Shape(SettingsUI.Accent, "line", 46, 30, 58, 10, 78, 32)                         ; fin
        Shape(SettingsUI.Accent, "curve", 98, 52, 80, 30, 54, 25, 27, 50, 54, 77, 80, 73)
        Shape(SettingsUI.Back, "curve", 83, 45, 77, 39, 71, 45, 77, 51)                  ; eye
        DllCall("gdiplus\GdipCreateHICONFromBitmap", "Ptr", pic, "Ptr*", &icon := 0)
        DllCall("gdiplus\GdipDeleteGraphics", "Ptr", g), DllCall("gdiplus\GdipDisposeImage", "Ptr", pic), DllCall("gdiplus\GdiplusShutdown", "Ptr", token)
        return icon
    }

    ; WM_DRAWITEM for everything in this.drawn.
    Paint(wParam, lParam, msg, hwnd) {
        id := NumGet(lParam, 24, "Ptr")
        if !this.drawn.Has(id)
            return
        b := this.drawn[id], state := NumGet(lParam, 16, "UInt"), dc := NumGet(lParam, 32, "Ptr")
        x1 := NumGet(lParam, 40, "Int"), y1 := NumGet(lParam, 44, "Int"), x2 := NumGet(lParam, 48, "Int"), y2 := NumGet(lParam, 52, "Int")
        U := SettingsUI, d := A_ScreenDPI / 96 * U.Scale, off := state & 4, down := state & 1, hot := id = this.hovered
        focus := state & 0x10 && !(state & 0x200), saved := DllCall("SaveDC", "Ptr", dc)
        for n in [18, 19]                            ; brush and pen with a free colour
            DllCall("SelectObject", "Ptr", dc, "Ptr", DllCall("GetStockObject", "Int", n, "Ptr"))
        font := SendMessage(0x31, 0, 0, id), DllCall("SetBkMode", "Ptr", dc, "Int", 1)
        switch b.look {
        case "list":
            n := NumGet(lParam, 8, "Int") + 1, off := !b.ctrl.Enabled
            Box(x1, y1, x2, y2, down && !(state & 0x1000) ? U.Hot : U.Deep)              ; 0x1000: the box, not a line of the list
            if n > 0 && n <= b.words.Length
                Words(b.words[n], x1 + 6 * d, x2, off ? U.Soft : U.Ink)
        case "frame":
            off := !b.of.Enabled, focus := this.gui.FocusedCtrl = b.of
            Box(x1, y1, x2, y2, U.Deep, b.bad ? U.Red : focus ? U.Accent : off ? U.Hot : hot ? U.Ink : U.Edge, b.bad || focus ? 2 : 1)
            if b.list
                Words(Chr(0xE70D), x2 - 24 * d, x2 - 6 * d, off ? U.Hot : U.Ink, 1, this.small)
        case "status":
            Box(x1, y1, x2, y2, U.Back), left := x2 - 14 * d - Wide(b.fights)
            Words("●", x1 + 12 * d, x2, !this.running ? U.Soft : this.paused ? U.Orange : U.Green)
            Words(b.fights, left, x2, U.Soft), Words(b.text, x1 + 28 * d, left - 8 * d, this.running ? U.Ink : U.Soft)
        case "note":
            Box(x1, y1, x2, y2, U.Bar), high := Wide(b.text, x2 - x1, 12)
            y1 += Max(0, (y2 - y1 - high) // 2), Words(b.text, x1, x2, b.colour, , , 0x8810)       ; 0x10: more lines
        case "scroll":
            p := this.pages[this.page], part := (y2 - y1) / Max(1, p.height), Box(x1, y1, x2, y2, U.Back)
            Box(x1 + d, y1 + p.scroll * part, x2 - d, y1 + (p.scroll + U.ViewH) * part, hot ? 0x565656 : U.Hot)
        case "bar":                                  ; the reel track with the control bar and a fish
            size := (x2 - x1) * Max(0.02, Min(1, 0.3 + this.values["Control"])), mid := (x1 + x2) / 2, y := (y1 + y2) / 2
            Box(x1, y1, x2, y2, U.Deep, U.Edge), Box(mid - size / 2, y1 + 3 * d, mid + size / 2, y2 - 3 * d, this.RodLine()[4])
            DllCall("SetDCPenColor", "Ptr", dc, "UInt", this.Bgr(U.Deep)), DllCall("SetDCBrushColor", "Ptr", dc, "UInt", this.Bgr(U.Deep))
            DllCall("Ellipse", "Ptr", dc, "Int", Round(mid - 9 * d), "Int", Round(y - 4 * d), "Int", Round(mid + 7 * d), "Int", Round(y + 5 * d))
            tail := Buffer(24)
            for n in [mid + 4 * d, y, mid + 11 * d, y - 5 * d, mid + 11 * d, y + 5 * d]
                NumPut("Int", Round(n), tail, 4 * A_Index - 4)
            DllCall("Polygon", "Ptr", dc, "Ptr", tail, "Int", 3)
        case "tick":
            y := (y1 + y2) / 2, s := 8 * d, Box(x1, y1, x2, y2, b.back)
            Box(x1, y - s, x1 + 2 * s, y + s, b.on ? (off ? U.Hot : U.Accent) : U.Deep, focus || hot && !off ? U.Ink : off ? U.Hot : b.on ? U.Accent : U.Edge, focus ? 2 : 1)
            if b.on
                Words(Chr(0xE73E), x1, x1 + 2 * s, off ? U.Soft : U.Back, 1, this.small)
            Words(b.text, x1 + 24 * d, x2, off ? U.Soft : U.Blue)
        case "menu":
            ink := b.ctrl = this.menu["Read"] ? U.Red : U.Blue
            Box(x1, y1, x2, y2, b.on ? U.Back : hot || down ? U.Face : U.Bar, focus ? U.Ink : b.on ? U.Back : hot || down ? U.Face : U.Bar)
            if b.on
                Box(x1, y1, x1 + 4 * d, y2, U.Accent)
            Words(Chr(b.icon), x1 + 14 * d, x1 + 32 * d, ink, 1, this.icons), Words(b.text, x1 + 42 * d, x2, ink)
        default:
            full := b.look = "go" || b.look = "blue", base := b.look = "go" ? U.Green : b.look = "blue" ? U.Accent : U.Face
            light := b.look = "go" ? 0x4ADE80 : b.look = "blue" ? 0x8CC0FF : U.Hot
            fill := off ? 0x222222 : hot || down ? light : base
            ink := off ? 0x7A828C : full ? U.Back : b.look = "danger" ? U.Red : U.Ink
            Box(x1, y1, x2, y2, fill, focus ? U.Ink : fill)
            if focus && full                         ; a light line alone does not show on green or blue
                Box(x1 + d, y1 + d, x2 - d, y2 - d, fill, U.Back)
            if b.icon && b.text = ""
                Words(Chr(b.icon), x1, x2, b.look = "plain" && !off ? U.Blue : ink, 1, this.icons)
            else if b.icon {
                left := (x1 + x2 - Wide(b.text) - 24 * d) / 2
                Words(Chr(b.icon), left, left + 18 * d, ink, 1, this.icons), Words(b.text, left + 24 * d, x2, ink)
            } else
                Words(b.text, x1, x2, ink, 1)
        }
        DllCall("RestoreDC", "Ptr", dc, "Int", saved)
        return true

        Box(l, t, r, b, fill, line := fill, thick := 1) {
            DllCall("SetDCPenColor", "Ptr", dc, "UInt", this.Bgr(line)), DllCall("SetDCBrushColor", "Ptr", dc, "UInt", this.Bgr(fill))
            loop thick
                i := A_Index - 1, DllCall("Rectangle", "Ptr", dc, "Int", Round(l) + i, "Int", Round(t) + i, "Int", Round(r) - i, "Int", Round(b) - i)
        }
        Wide(text, w := 0, side := 8) {              ; the width, or with side 12 the height in lines of w
            DllCall("SelectObject", "Ptr", dc, "Ptr", font), rc := Buffer(16, 0), NumPut("Int", w, rc, 8)
            DllCall("DrawText", "Ptr", dc, "Str", text, "Int", -1, "Ptr", rc, "UInt", w ? 0xC10 : 0xC20)
            return NumGet(rc, side, "Int")
        }
        Words(text, l, r, colour, align := 0, with := font, how := 0x8824) {                 ; align: 0 left, 1 centre
            old := DllCall("SelectObject", "Ptr", dc, "Ptr", with, "Ptr")
            rc := Buffer(16), NumPut("Int", Round(l), "Int", y1, "Int", Round(r), "Int", y2, rc)
            DllCall("SetTextColor", "Ptr", dc, "UInt", this.Bgr(colour))
            DllCall("DrawText", "Ptr", dc, "Str", text, "Int", -1, "Ptr", rc, "UInt", how | align)
            DllCall("SelectObject", "Ptr", dc, "Ptr", old)
        }
    }
}
