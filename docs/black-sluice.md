# Black Sluice â€” bow-burial preview

Press F9 at the dock. W is power, Space braces the riders, and D gives nose-down trim. Start the descent around the cyan marker before the gate. Once the stern has cleared, release D, ease power or lift the bow with A. E calls the slower physical surface lock. F7 remains optional tap accessibility for ordinary held keys, not a diving mode.

The earlier imposed centre force and pitch-to-target are removed. Every hull has stronger manual nose-down steering around level, tapered before steep angles. A buried bow sheds existing upward hydrostatic lift, more at the front than the back. Velocity damping remains; at depth the stern contributes reserve lift and the surface-planing term fades. Native gravity, momentum, thrust and pad forces determine the path. There is no depth target, dive toggle or injected downward force. Actual boat and passenger clearance is checked separately from native gate contact.

Baseline, steering-only, lift-only and combined checks use the same inputs. The combined version cleared the closed gate at the tested early approach points; late approach is not assured and hanging on to nose-down trim risks a capsize. F9 remains unranked. Its gate, scoring, and clearance rules are exclusive to Black Sluice; the hull handling applies throughout the campaign.
Corrective D also keeps authority during a wet-stern wheelie. The added manual authority is absent in flight and at neutral. Use tests/inlet/test_black_sluice_wheelie.gd with -- --isolated-bow-control for a seeded steering comparison; passenger survival is covered by the separate full-course game test.

### Controller surface route
From the dock, press **Start** for Black Sluice (keyboard **F9**). Use RT/LT for power, the left stick for trim, L3 for precision, and the configured brace shoulder. To take the surface route, press the left face button (X on Xbox-style pads; keyboard E) at the radio mast. Ease off at the red stand-off lamp and use the countdown; continue when the lamp turns mint and the gate opens. Pressing lock outside the call range does not queue a request. The original dive triangle and keyboard dive are unchanged. Read the surface-window count before committing past the stand-off lamp. The trial and retries do not write campaign records.

Reproduce the controller route with `tests/inlet/test_sluice_pad.gd` and `-- --isolated-sluice-pad` in a clean profile. It uses injected controller events from the dock, not forced boat positions, and checks both crew home, zero gate hits, a fresh retry and return to the previous dock selection. The existing `test_black_sluice.gd` covers the keyboard dive, surface line and closed gate. No physical controller test is implied.


### Missed surface window and recovery

The surface gate no longer waits indefinitely for an approaching boat. At mint,
look for **GATE OPEN …S / CROSS**. The lock waits 4.5 seconds after fully
lifting, then physically closes if the entire boat is still outside its
approach corridor. The gate stays up for a vessel already in the corridor
and remains up once that crossing is complete. The close takes 1.8 seconds;
amber means stay behind the marker, not try to squeeze through.

If you deliberately let the first window go, hold clear until **WINDOW MISSED /
RECALL LOCK**. Press the same lock button (E or the left face button) in radio
range. A press during the closing phase does not queue anything. Reopening takes
the same time as the first call. You can still bring both crew home without
restarting, but you give up the time gained by taking the first safe window.

Native DevRig Godot 4.7 / Rapier 0.35.2 using injected ordinary pad events from
the dock. The unchanged first-window witness (13 checks) called at tick 321 and
brought both home at 1677 (27.95 s), without a door hit. The matched stand-off
arm let the door close all the way, recalled around tick 1015, and brought both
home at 2302 (38.37 s) with no door or bed hits. Its three 640×360 Compatibility
captures witness the amber warning, the closed gate and recall cue, and HOME.
The rendered recall check passed 18 assertions, including fresh Retry and no
record file. This is not a physical-pad or human reaction-time claim.

Reproduce the recovery with a fresh Godot profile and
`--fixed-fps 60 --script res://tests/inlet/test_lock_recall.gd -- --isolated-lock-recall`.
