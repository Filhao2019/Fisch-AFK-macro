; Masterline Rod. Every 1 to 3 seconds a ray hits the fish by itself (+7.5% progress, and the fish stands
; still for a second), so there is nothing to do but to keep the bar on the fish. The enhancement of its
; mastery can borrow the passive of another rod; a minigame that comes with it is not played.
; The bar goes from cream over white to light blue, and the track has nearly the same colours. So the
; script reads just above and below the track, where only the bar sticks out.
; Colours: the user's screenshot, the wiki picture. Checked against frames of public videos.
RODS["Masterline Rod"] := MasterlineRod
class MasterlineRod extends ReelController {
    static LOOK := {dy: 0, also: [13, 8, 18, -30, -44], rows: [-20, 18, 20], marks: [-27, -24, 24, 27], side: 10
        , bar: p => OneOf(p, [[0xFFEBC2, 5], [0xBFFBF9, 5]]) || Max(p >> 16, p >> 8 & 255, p & 255) >= 0xE4 && Min(p >> 16, p >> 8 & 255, p & 255) >= 0x98
        , fish: [[0xFFFFFF, 16]]}
}
