# Cape Reserve

Select Black Cape (route 15) and press **Z** at the dock or click **Cape Reserve**. This is a separate unranked run in a stock Rescue Runner; normal Depart still launches the campaign with your selected hull. Physics Lab overrides are not applied to Cape Reserve.

Keep both crew aboard, save the jet until the **mint** buoy and fire exactly once before the **amber** buoy. Bring both crew home within **19.50 s**. A premature burn, an extra ignition, or a missed time doesn't stop the boat; finish the crossing and read the specific result. Retry resets the burn count and return-to-dock restores the previously selected hull. No campaign best time, medals, or unlocks come from this run.

The route uses existing Black Cape geometry, water, contacts and real jet ignition. Scripted stock pad input held power and brace and triggered once around x1300; it cleared with both aboard. An early burn from the dock, seven burns after the approach, and a no-boost crossing all reached HOME but missed the objective for different reasons. This is not a claim that a human must use that line or that a physical controller was tested.

DevRig reference: the winning scripted input cleared at tick 1147 in both headless and GTX 1650 SUPER Compatibility, with ignition at x1301.67. The native replay passed 16/16; the rendered winning run passed 13/13. The ranked save fixture stayed byte-identical.

## Optional Air Beacon

On Cape Reserve, use the jet toward the end of the mint-to-amber stretch to catch the suspended mint beacon, then keep brace held through the landing. The buoy is a nonblocking pickup: the actual hull must overlap its circle while airborne and nearly dry. It never bumps or steers the boat. The beacon is banked only after a sustained supported landing with both passengers aboard, and delivered when both make it home. Missing the beacon does not cancel the original One Burn objective or change its 19.50 s target.

In the native DevRig test, driving from the real dock with synthetic standard-pad controls, jet presses around x1283 and x1302 both caught the beacon, landed, and cleared Cape Reserve with both crew. The later case picked up at tick 392, banked at 430, and completed at 1,147 ticks (19.12 s); the earlier case reached home at 1,150 ticks (19.17 s). The no-jet rescue arrived at 1,179 ticks (19.65 s) with both crew but no beacon. Headless and rendered receipts matched; we inspected the lead-in, dry contact and supported landing at 640×360. Retry clears the beacon and the normal Cape departure keeps it absent. No physical controller or campaign score claimed.

## Surface recovery

If you miss or skip the jump, stay in the same crossing. When the amber float cue appears, ease the throttle and keep both riders braced. The float rides the water line and the hull must actually touch it while wet, supported, and moving slowly enough to collect it. It does not push the hull. Once aboard, bring both riders home; carrying the float does not clear or extend the separate One Burn objective. The air beacon and surface float are alternative pickups, not two checkpoints to collect in a single rescue. The ranked campaign has neither pickup.

DevRig rendered replay: late jet at x1472 missed the air catch, then eased onto the float at tick 640 and returned both crew at 20.57 s. The quiet no-jet recovery also worked (21.18 s). At full throttle the hull physically overlapped the float too fast to collect it and still brought both home at 19.65 s. The two original dry catches retained their exact ignition, pickup, landing and finish ticks. These are native replays with injected controls, not a physical controller playtest.

## Surface fallback after missing the first float

If you pass the amber float too fast, continue forward. The blue double-pennant spare is farther down Cape Reserve, at 2780. Ease early and brace before coming alongside it; a real contact with the wave-following float only banks it while the hull is supported and under control. A rushed pass can miss both. Carry either float home with both crew to complete the distinct Surface Rescue. This does not award One Burn or a ranked result.

On DevRig with native Rapier and the normal dock controls, a scripted full-power run hit the first float too fast and brought no float home. The matched fallback eased after the first miss, contacted the spare at tick 806 at 80.36 world units/s, and returned both crew on the same hull in 21.12 s with no jet. The 640×360 Compatibility replay matched the headless ticks. The full headless check also kept the original two air-beacon timings, both first-float recovery lines, and the saved ranked record intact.

## If the air catch doesn't survive the landing

Catching the beacon is not the same as banking it. Settle braced while there is still water before the amber-float lead. If you get to that lead without banking the landing, the air catch expires and the actual twin surface floats become available again, as long as both crew are still aboard. Ease and brace to take the amber float, or its downstream spare; both can still be missed at full speed. This is not a second beacon or a rewind. It uses the existing native hull and float contact, and One Burn keeps its separate rules.

The matched DevRig runs all caught the original beacon airborne at tick **392**. The clean landing banked at **430**, followed by both home at **1147**. The missed landing expired at **521**; the same hull slowed into the amber float at **628** at **83.33** units/s and brought both home at **1222**. The full-power miss also expired at **521**, but brought no float home (**1139**). No ranked save bytes changed. Reproduce with `tests/inlet/test_cape_rollback.gd -- --isolated-cape-reserve` and a fresh profile.
