# Still Reach: astern berth recovery

From the default dock, select **Still Reach** (6) and press **X** or choose **Mooring / Unranked**. The controller hatch uses the advertised reverse trigger on that dock, then releases it before applying any thrust. The existing Rescue Runner, wave profile and finish rules for ranked play are unchanged.

Settle the wet hull between the two berth marks for 24 ticks at or below 48 units/s, then arrive at the dock at or below 60. A direct careful approach still works. If you cross the dock too fast or before settling, both crew can still get home: hold reverse before the salmon spillway float, follow the left-facing marks back between the berth floats, then re-enter slowly. After the re-berth, a second fast arrival does not get another recovery. If you press on past the outside float without recovering, the original slow-zone/missed-dock result stands. This is movement through a real extra stretch of water, not a restart, auto-brake or forced reposition.

## Native DevRig witness (raw dock and gamepad input)

| Line | Outcome | Crew | Proof |
|---|---|---:|---|
| Direct settled berth | Mooring cleared | 2/2 | 22.02 s, arrival 34.13 |
| Full approach, brake, then reverse and re-berth | Astern recovery cleared | 2/2 | Overrun tick 725, max x2765.53, reverse reached −68.24, re-berth tick 1123, home 22.62 s at 34.30 |
| Press on at full power | Slow zone missed | 2/2 | Same overrun tick 725, no re-berth; terminates at outer limit, 13.28 s |
| Bank, then accelerate too hard into dock and continue | Dock too fast | 2/2 | Prior bank tick 986; ignores second settle, ends 19.28 s at 213.23 |

The recovered trace uses the same original native body throughout. Godot 4.7 / Rapier 0.35.2, isolated user profile, 16 headless assertions passed; Retry and Back restore state, and ranked save bytes were unchanged. Scripted controls and native captures verify these specific runs, not a hands-on playtest. Reproduce with `tests/inlet/test_still_mooring.gd -- --isolated-still-mooring` and a fresh profile.
