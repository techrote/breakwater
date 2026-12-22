# Heavy Crew: four aboard in the Outer Bar

Choose **T / Bar 4** at the dock for the optional four-rider run, or **Y / Bar 2** for the original trial. Both use the Heavy Barge and the same Squall Line with 35% taller waves. **W/S** controls power, **A/D** controls trim, and holding **Space** braces the passengers. Level the hull before a hard landing rather than waiting until it slaps the water. Normal **Shift** is the finite stern rocket; it is not required for the validated line. Retry restores all four restraints. Escape or result-screen Tab restores the previous dock boat and route.

This is explicitly unranked. No bests, ranked split comparison or campaign medals; Lab overrides do not bleed into the trial. Standard campaign, two-rider Bar and Underkeel keep their existing crew and hull setup. The HUD distinguishes getting the hull home from getting its people home.

The optional four-rider geometry adds 20 bodies and 20 joints to the two-rider arrangement. Each hip has its own restraint and loss, at -54, -21, 12 and 45 hull-local pixels. The extra riders use disjoint collision groups, retain physical contact with the hull and other riders, and do not share enemy, wreck or thrown salvage layers. The outboard detector still reports only released riders and deduplicates by person.

## Native ordinary-spawn comparison

Identical Heavy Barge and 35%-raised Squall Line, full power, no boost/throw or Lab. The careful scripted control braces and actively corrects pitch; the other uses zero trim with no brace.

| Riders | Input | Home held | Tick | First loss | Peak slam |
|---|---|---:|---:|---|---:|
| Two | Active trim + brace | 2/2 | 2236 | None | 1.426 |
| Two | Zero trim, loose | 0/2 | 2704 | Hard landing, 282 | 1.772 |
| Four | Active trim + brace | 4/4 | 3471 | None | 1.475 |
| Four | Zero trim, loose | 0/4 | 2487 | Hard landing, 284 | 1.682 |

The tested loaded braced line is roughly 21 simulation seconds slower. Seat layout and carried load both differ, so this is not a pure mass isolation. The greedy hull arriving faster is not evidence of a successful crew transfer. Scripted input is not a claim that the same line is easy by hand.

The raw Game lifecycle regression covers 4/4 and 3/4 results, retries, saves, and restoration of dock settings. Injected finishes in that test are used only to falsify record leaks. A separate native contact fixture checks released rider layers 128/256 and the one-event-per-person cap; these are schematic collision cases, not a natural outboard strike.

## Small-window display check

Actual DevRig GTX 1650 Super OpenGL Compatibility, 800x450 window with the
game's 640x360 logical image; no other desktop took focus. The first 250
native braced ticks gave 16.65/17.31 ms median/p95 with two and 16.67/17.47 ms
with four (239 and 244 rendered intervals respectively, 60 fps cap). The
unbraced rendered four-rider arm released everyone on a hard landing at
tick 284 and reached home empty at 2480; the real final scorecard showed
the first-loss cause without covering the hull. This sample is not a
campaign-wide performance claim or a human playtest.
