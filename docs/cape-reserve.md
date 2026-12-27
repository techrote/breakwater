# Cape Reserve

Select Black Cape (route 15) and press **Z** at the dock or click **Cape Reserve**. This is a separate unranked run in a stock Rescue Runner; normal Depart still launches the campaign with your selected hull. Physics Lab overrides are not applied to Cape Reserve.

Keep both crew aboard, save the jet until the **mint** buoy and fire exactly once before the **amber** buoy. Bring both crew home within **19.50 s**. A premature burn, an extra ignition, or a missed time doesn't stop the boat; finish the crossing and read the specific result. Retry resets the burn count and return-to-dock restores the previously selected hull. No campaign best time, medals, or unlocks come from this run.

The route uses existing Black Cape geometry, water, contacts and real jet ignition. Scripted stock pad input held power and brace and triggered once around x1300; it cleared with both aboard. An early burn from the dock, seven burns after the approach, and a no-boost crossing all reached HOME but missed the objective for different reasons. This is not a claim that a human must use that line or that a physical controller was tested.

DevRig reference: the winning scripted input cleared at tick 1147 in both headless and GTX 1650 SUPER Compatibility, with ignition at x1301.67. The native replay passed 16/16; the rendered winning run passed 13/13. The ranked save fixture stayed byte-identical.

## Optional Air Beacon

On Cape Reserve, use the jet toward the end of the mint-to-amber stretch to catch the suspended mint beacon, then keep brace held through the landing. The buoy is a nonblocking pickup: the actual hull must overlap its circle while airborne and nearly dry. It never bumps or steers the boat. The beacon is banked only after a sustained supported landing with both passengers aboard, and delivered when both make it home. Missing the beacon does not cancel the original One Burn objective or change its 19.50 s target.

In the native DevRig test, driving from the real dock with synthetic standard-pad controls, jet presses around x1283 and x1302 both caught the beacon, landed, and cleared Cape Reserve with both crew. The later case picked up at tick 392, banked at 430, and completed at 1,147 ticks (19.12 s); the earlier case reached home at 1,150 ticks (19.17 s). The no-jet rescue arrived at 1,179 ticks (19.65 s) with both crew but no beacon. Headless and rendered receipts matched; we inspected the lead-in, dry contact and supported landing at 640×360. Retry clears the beacon and the normal Cape departure keeps it absent. No physical controller or campaign score claimed.
