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


## Optional Two-Berth Relay - white then amber

There is now an optional earlier relay stop in Still Reach at the two white floats (x920–1055). Approach under control, keep both crew aboard, brace, and sustain a genuinely supported wet hull at no more than 48 units/s for 30 physics ticks. Once the white floats turn mint the receipt is banked on that same hull. Continue to the ordinary amber berth and settle as before. Bringing both crew home with a cleared final berth (including a valid astern recovery) delivers the relay. Skipping the white floats is allowed; it leaves the original mooring outcome unchanged. Banking the relay and rushing the final berth does not deliver it. Retry resets the optional receipt. No new ranked record, hull tuning or world mechanics are involved; this is a native, physically constrained optional route objective, not an actual inventory item or simulated contact pickup.

### WIP / native evidence – 2027-01-01 04:50 UTC

Base 6e2f0819d82fdd92c6b1bc616bf28780110253be. All 34 production script/shader/scene/config raw Git blobs matched the current draft before edits. Real standard-pad input on isolated DevRig Godot 4.7 / Rapier2D 0.35.2. Two initial native runs used real-time scheduling, 14/14 checks passed. Fixed-fps 60 final run repeated the same two tick-exact outcomes and added the fast-home negative. All 24 final assertions passed, exit 0. No renderer or physical-pad claim. The native harness emitted ObjectDB shutdown warnings (two initial, six final instances); no script errors and exact normal input gameplay results.

| Native line | White relay | Final berth | HOME / crew | Result |
| --- | --- | --- | --- | --- |
| Brake and brace at both stops | tick 589, 33.93 units/s, 30 dwell | tick 1343; arrival 34.44 | tick 1679 / 2 | MOORING CLEARED, relay delivered |
| Skip relay, normal final approach | no receipt, 0 dwell | tick 986; arrival 34.13 | tick 1321 / 2 | MOORING CLEARED, no extra credit |
| First relay banked, rush final stretch | tick 589, 33.93 units/s, 30 dwell | missed; arrival 216.24 | tick 1159 / 2 | SLOW ZONE MISSED, no delivery |

Same native hull RID and crew instance maintained from each ordinary departure to HOME. The bank observation verifies actual support, wetness, bracing, speed and no pre-home delivery. Retry clears the receipt, the original dock is restored, and ranked record bytes stay exact. Reproduce with a fresh user profile: tests/inlet/test_mooring_relay.gd -- --isolated-mooring-relay. Next useful qualification: native normal-camera review of the distinct white/mint floats and optional cue when GPU is available; no need to replay the headless routes without a source change.
