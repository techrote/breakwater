# Deep Survey: two linked underwater transits

From the dock press **F6** for the extended Still Reach survey. **O** still opens the original one-dive survey. Both are unranked, independent of campaign and rescues, and keep your previous course and boat selection.

1. Use the original approach: Ctrl+W+D to the first amber buoy, release the approach keys, then hold Space and G+Shift briefly. Stay braced as the bow returns to an upright, moving surface.
2. After the first supported recovery, stay braced and **coast**. At the second amber buoy around x445, the jet should have recovered under its normal cooldown. Press G+Shift again for about 0.4 seconds, then release both while keeping Space held.
3. Cross the two deeper windows at x532 and x552 with the entire hull underwater, then surface upright. Reaching the far limit without that transit and recovery records **SURVEY MISSED**, not partial success. **R** restarts both legs; **Esc** returns to your prior dock selection.

The extension reuses the existing collision-polygon/wave sampler, underwater continuity rule, and supported surface recovery (15 fixed ticks and 20 px). It changes no hull, thrust, current, cooldown, Rescue behavior, terrain, or campaign scoring. Only the first completed physical recovery enables the second pair. The same physical hull and rider bodies remain in the game throughout.

## Pinned native receipt

Godot 4.7 / Rapier2D 0.35.2 on Windows DevRig, real Game keyboard events from the dock. Exact replay: Ctrl+W+D 42 ticks; Space+G+Shift 24; only Space until the jet is ready and x≥435 (actual x445.036, tick 109); Space+G+Shift another 24; finish braced. These are traceable test cues, not required exact player timings.

| Case | Result |
| --- | --- |
| F6, repeat when ready near x445 | Marks t63/67 and t127/130; all four fully submerged, minimum clearances 3.17/1.97 and 3.12/2.52 px. First recovery t85; second 15 supported ticks and 76.58 px. SURVEY COMPLETE t148, x659.77, same hull, 2 held, no PB. |
| F6, genuinely burn again late near x475 | First pair still scored; real second burn at t119 but no second marks. SURVEY MISSED t181, 2 held, no PB. |
| O, original arm | One boost, one pair, SURVEY COMPLETE t85, 2 held, no PB. |

The focused headless test also verifies Retry/Escape, both crew retained in the positive path, byte-identical planted campaign record/split/clearance records, and ordinary ranked takeover afterward. It does not qualify hands-on navigation, other hulls, or small-screen rendering.
