; Requiem. Every press and every release while the fish is on the bar gives +5% progress, but
; clicking too fast snaps the line. So it presses and lets go as often as is safe.
RODS["Requiem"] := Requiem
class Requiem extends ReelController {
    static Credit := " (safe click speed from DeepFish by Yato)"
    static PRESS := 0.2, PAUSE := 0.2            ; seconds; raise both if the line snaps
    ; Green glass bar and marker, from the picture on fischipedia.org.
    static Skins := [[0x2B7B63, 28, 0x08110E, 4, 0x13382D, 8]]
    Push(target, x, v) => this.Pulse(target, x, v, Requiem.PRESS, Requiem.PAUSE)
}
