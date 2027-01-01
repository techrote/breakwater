# Cargo hitch approach gauge

Draft #21, exact parent `a47ed84f33e1a0fd97907d8f3ffde17dbf61e0a6`.
An optional unranked Cargo / Lee Tow handling usability increment, not a
new control or scoring rule. Existing single-line advice remains; the
right HUD ribbon now displays the actual bow or stern gap (target <=19)
and relative speed at that hitch (target <=47), in the same units used
to decide pickup. A pitching hull's point velocity includes its angular
motion, rather than simply reading the COM speed. Cyan indicates both
instantaneous limits met; amber indicates at least one outside the
envelope. Two small bars show remaining approach budget; the nearby
bow cross indicates the measured hook. The ordinary cargo action remains
manual, and the gauge disappears after the real joint is secured.

The ordinary sheltered job offers only the bow. Lee Tow uses the
existing bow-first priority if both hitches could secure; otherwise
an eligible stern is selected, or the closest permitted hitch if
neither is ready. Released-berth recovery gets its meter only once the
existing dwell/delay permits rehooking; the spare-line restriction,
receiver dwell, legal pickup checks and original crate RID remain
unchanged. No assist, braking, new forces, level edits, ranked records,
RC3, live build or deployment.

## Native qualification

Pinned Godot 4.7 official / Rapier2D 0.35.2 on isolated DevRig. Fresh
scratch profile, ordinary key inputs from the normal dock; no directly
assigned hull position, velocity, cargo transform or fake proximity.

| Arm | Gap | Relative speed | Physical result |
|---|---:|---:|---|
| Sheltered slow bow | 12.029 | 40.066 | E attaches original crate tick 85 |
| Lee fast bow | 18.796 | 107.121 | Within distance but E denied, no joint |
| Lee turn-back stern | 14.696 | 45.341 | Actual reverse and E stern attachment tick 585 |

83 + 581 live samples independently recompute the actual hitch point and
relative velocity from observed body states. Same crate RID and actual
joint endpoint checked, the gauge disappears after attachment, and
isolated ranked bytes/dock selection unchanged. Deliberately only the
changed handling approach was tested, not the previously qualified full
cargo delivery routes. Native headless final **14/14** exit 0, no exit
warning. An earlier test-only screenshot coroutine in the headless path
produced six ObjectDB exit instances; explicit headless capture exclusion
and queued fixture teardown corrected the final run.

Independent actual OpenGL 3.3 Compatibility renderer, GTX 1650 SUPER:
**17/17** native checks including three captured frames. Actual
640x360 logical screenshots inspected: mint BOW GAP13/19 REL41/47,
amber BOW GAP19/19 REL108/47, mint STERN GAP15/19 REL46/47. All fit the
right ribbon beside the existing advice. Rendered qualification used
the same exact production code and prior equivalent fixture, with only
test-only headless capture guard/teardown subsequently refined. The
shared capture lease was held during the separate unswitched desktop
run, released afterward; no Main or owner foreground. No human
playthrough, hardware frame-time or full CI claim.

Reproduce in a new isolated user profile:
```
godot --headless --fixed-fps 60 --script res://tests/inlet/test_hitch_gauge.gd -- --isolated-hitch-gauge
```
For the optional rendered witness use a fresh profile and
BREAKWATER_PROOF set to the isolated capture folder.
