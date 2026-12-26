# Palm Cut: the Amber Bell

Palm Cut remains the first campaign course. The bell marks a reader's chance to use the original sea, not a gate to pass, a speed boost, an extra course, or an encounter. It is a small navigation float in world space; the cue reads the same sample as the hull. On arrival, finishing is still all about getting both people home.

- **Ordinary line:** keep W and hold Space through the swell. Ignore the bell if you want. Ctrl slows the boat if you prefer a gentler landing. No weapon, launch or bonus is required.
- **Optional jet line:** watch for the amber survey light and read the rising face. Hold the brace and let the bow settle; if the jet is ready, a light press of Shift can carry you over a crest while preserving both riders. When the nose is already steep or the stern no longer has water, keep the restrained line. Don't chase the lamp as if it were a checkpoint.

The dock brief says the jet is optional. On the rising-face window the HUD names the active input: **RISING / TAP SHIFT** or the mapped boost shoulder (**RB** or **LB**). The pause overlay suppresses coaching. Actual ignition switches the HUD to **SETTLE BOW / KEEP BRACE** while in the local window. The first approach advice is visible before the bell. Its brighter phase requires a braced boat, aft support, the jet's normal ready state, a modest bow angle and an actually rising face close to the float. The brief bright phase is confirmation, not a prompt to react on one frame. Use the general approach notice and read the wave itself; a different hull, approach, throttle or wave time can have a different result. No contact shape, route length, sea law, input rule, objective, score class, ship parameter or launch force was changed. Practice, Demo, Lab and every separate job remain separate. There is no separate record or currency.

## Native Windows witness

Fresh isolated profile, ordinary dock Enter, Inlet Runner with the default Blend helm, Rapier 0.35.2 / Godot 4.7. Raw Game key edges, no transforms, no salvage throws. Full route HOME is measured, not inferred from a checkpoint.

| Approach | HOME tick | Crew | Jet | Peak slam | Result |
|---|---:|---:|---:|---:|---|
| W + Space + Ctrl, no jet | 1540 | 2/2 | 0 | .855 | Even gentler but slower |
| W + Space, no jet | 1036 | 2/2 | 0 | 1.161 | Ordinary full-crew clear |
| W + Space, press Shift on the surveyed face | 984 | 2/2 | 1 | 1.088 | ~66.6 px clearance, upright supported rewet at tick 442 |
| Same chord with 60 unpowered settling ticks and slightly later Shift | 980 | 2/2 | 1 | 1.061 | ~66.9 px clearance, upright supported rewet at tick 460 |
| Same W + Space, early Shift on a different face | 965 | 0/2 | 1 | 1.132 | Long airtime, first lost at tick 388, no best-time eligibility |

The instrumented raw-input matrix uses launch positions x1038.57 and x1048.66, each on an actual bright-cue frame with stern support, not a recommended reading of developer coordinates while playing. Early negative uses x880.80, a falling face even though it looks tempting. The early run is faster at the finish but a worse rescue, a decision the pre-existing physics already supported. Results include no assumption about hands-on success, other craft, or other course sectors. A frame capture is not a hands-on playtest.

Reproduce via `Breakwater.ps1 -Verify`, which gives the new `test_palm_cut.gd` a separate fresh profile.

### Compact coaching pass

This pass changes copy and visibility only. On a real 640×360 Windows OpenGL viewport, the timed braced raw-key trial fired once on the advertised rise at tick 373, recorded 66.38 px peak center clearance, regained upright stern support at tick 445, and finished at tick 982 with both passengers and rank eligibility. The companion same-power no-jet trial finished at tick 1031 with both passengers. The first exploratory run did not fire and still finished safely; the paired witness is not human reaction-time or general first-run qualification. The native headless matrix passed 45/45 including the cue bindings, pause, ignition/recovery, and early negative. No physical controller or hands-on beginner study.

### Ranked controller timing regression

The full-course controller timing check in
`tests/inlet/test_palm_bell_timing.gd` uses the ordinary ranked dock and six
runs with Inlet Runner, full RT and LB, and either no jet or one RB press
at +0, +5, +10, +15 or +25 physics ticks after the first bright hint.
The no-jet run showed the hint for 10 ticks (370–379). All five RB presses
fired exactly once, even the three after the switch back to the brace hint.
All six brought both passengers home with record eligibility. The no-jet
run finished at tick 1031; the jet runs finished at 983, 980, 980, 978 and 975.
On this approach, the hint is coaching, not a cutoff for using the jet.
This is one line on one hull, not a recommendation to delay on other approaches.

Verified headless in Godot 4.7 / Rapier 0.35.2: 42 checks passed against
`590bca4004828c2b3a8cf9d7bb2b89b7a1e2dfcd`. Run with a fresh user-data
profile, `--headless --fixed-fps 60 --script res://tests/inlet/test_palm_bell_timing.gd -- --isolated-bell-profile`.
The test uses synthetic events, not physical controller or human input.
