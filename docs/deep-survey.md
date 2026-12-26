# Deep Survey: two linked underwater transits

From the dock press **F6** for the extended Still Reach survey. **O** still opens the original one-dive survey. Both are unranked and preserve your previous dock selection and campaign records.

1. Approach the first diamond with Ctrl+W+D. Release the approach keys. Stay braced and pulse G+Shift for about a quarter second, then coast through the first supported recovery.
2. Stay braced and coast. When the jet is ready at the second diamond around x365, hold G+Shift for about 0.8 seconds. Waiting for the old x445 cue is too late on the current fleet handling.
3. Pass the two submerged windows at x532 and x552 with the whole hull below the surface, then recover upright. Missing the depth or recovery check still fails the survey. The result gives the missing step or reports a capsize or tow. **R** retries both dives; **Esc** returns to your previous dock selection.

**F7** enables Tap Helm for Deep Survey. Toggle the approach inputs off after reaching the first diamond, and use **F8** for a timed pulse. It emits 15 ticks for the first dive and 48 for the second. A press during cooldown is not queued. Raw keyboard control remains the default.

No changes to hull or water physics, cooldown, marker targets, recovery thresholds (15 fixed ticks and 20 px), crew or ranked play.

## DevRig native receipt

Godot 4.7 / Rapier2D 0.35.2, real game input events, isolated profiles. The old 24/24-tick replay on the preceding draft missed leg two after the first recovery had already carried the boat past the old cue. The new approach does not move the underwater targets or waive recovery.

| Case | Result |
| --- | --- |
| F6: 42 approach ticks, 15-tick first pulse, 48-tick second pulse once ready at x366.64 | All four marks at ticks 67/73/141/144; second minimum depths 4.26/1.03 px. Finished upright at tick 160 with 2/2 crew and the same hull. |
| F6: delay the second burn to x401.60 | Burn fired; zero second-leg marks, SURVEY MISSED at tick 190. |
| F7/F8 on the same course | Tap Helm reproduces the second ignition at tick 109 and the successful finish at tick 160. |
| O: original 24-tick one-dive input | One pair, SURVEY COMPLETE at tick 131 with 2/2. |

Regression totals: raw 18/18, Tap Helm 10/10, result/retry feedback 23/23. The feedback test supplies terminal statuses directly; it is not a driven capsize or tow. These are native headless controller-path and game-state checks, not human or graphical playtests.
