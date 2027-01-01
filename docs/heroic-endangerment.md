# Heroic Endangerment

F5 is an optional unranked exhibition on the full Fowl Play course. F4 still ends after the first intercept. Normal Rescue still scores only normal course goals.

## Try the stunt

1. At the dock press **F5**. Hold **W + Space** from the launch.
2. Hold **A** at the white double pennant. Tap **Shift** at the amber diamond without releasing A. At the blue ring, release **A**.
3. Keep driving with **W + Space**. Landing under control banks the stunt. After a swat, the amber bar measures uninterrupted braced support; the cyan bar measures forward travel in that same recovery. Both reset if you lose steady support. If amber fills first, stay braced and keep moving. Stay braced and bring both riders all the way home for the double.

The markers suggest timing; they don't steer, initiate a burn or score the stunt. R or Enter at results starts over. Esc or the results Tab button returns to the previous dock selection. No cruise, throwing or Lab overrides in this exhibition.

## Controller

At the dock, press the top face button (Y on Xbox pads) for the Field Guide, then the left face button (X) to launch Heroic. Hold RT and your brace shoulder, steer left at the white buoy, tap your configured jet shoulder by the amber diamond, and center the stick at the blue ring. The HUD names the active jet and brace mapping. At results the bottom face retries; the right face returns to the previous dock and hull. View still launches the separate short Fowl job when the guide is closed.

The two DevRig native pad replays matched: ignition tick 371, real gull contact 390, recovered and banked at 480, both crew HOME at tick 922 for 200 points. The rendered swapped-shoulder replay matched and the guide, in-run cue, and results were checked. These were injected gamepad events, not a physical-pad test.

## Scoring

- 100 base points for a real airborne bow strike on either eligible gull after a fresh stock ignition (within 90 ticks), followed by 12 consecutive upright, braced, supported forward ticks and at least 12 pixels of travel. That recovery must happen within 180 ticks of the hit, before any crew loss.
- Double only at the real Fowl Play finish with both riders secured. Just clearing the stunt or crossing the line with missing riders does not double.
- Chaos reports unique riders who actually lost their restraints, not pieces, splashes, collision callbacks or cosmetic effects. Losing crew after recovery leaves the earned base, but never pays the finish bonus. The score only lives for the attempt; there is no new persistent record format and the ledger cannot write campaign bests, splits, medals or clears.

## Qualification boundary

The Windows verifier runs both the scoring rules and actual Game raw-key paths from the normal launch: full-throttle risky finish, careful finish without a stunt, a loss before recovery, and a late loss after successfully banking the stunt. The risky proof includes matching native gull body identity, a dry airborne contact and the ordinary home condition. It is reproducible input evidence, not a human playtest or a claim that other stunts and routes are tuned.

## Last-chance gull

If the first chance is missed but both crew are still aboard, keep going. The white double diamond marks where to start lifting the bow, the amber arrow is the reserve jet reference, and the blue ring marks where to center trim and commit to a braced landing. This is the second **existing native gull** farther along Fowl Play. Hitting a marker or merely flying over the gull does not score. A fresh jet, actual airborne bow contact on that original body, and the normal supported landing are all required before the score banks.

The reserve is an alternative, not a second score. An already banked stunt, pending landing or crew loss rules it out. Timing marks help read one tested approach, not a fixed trigger zone. With no hit, keep both crew home or retry. Short **F4** Interception and ranked Fowl Play are unchanged.

DevRig stock Rescue Runner from the normal dock with standard gamepad events: the reserve burn at tick **738** made the dry bow contact at **770**, banked at **803**, and brought both home at **898** (14.97 s) for **200**. A slightly premature burn at **729** missed the same gull, then brought both home at **887** (14.78 s) for **0**. The rendered Compatibility witness passed **20/20** and ranked save bytes stayed identical. Reproduce via `tests/inlet/test_heroic_reserve.gd -- --isolated-heroic-reserve` with a fresh profile. These are native scripted inputs, not a human playtest.
