# Cinder Ferry: a readable acid pass

Course 8 still has one native Acid Gull. Its collision body approaches, aims
during windup, and releases its existing free Rapier payload. Keep moving
when the gull commits to its aim, or brace if its drop is going to land on
the hull. There is no timeout or aim-radius damage: the cue follows the
real actor, live drop, or accepted hull contact.

Cinder Ferry alone gives an unbraced direct hit enough impact to lose the
bow rider. The braced version still has the existing impact reduction.
Other gull courses, ship handling, diving, cargo, hull collision, wave fields,
and route timing are unchanged. This revision uses new Cinder Ferry PB and
split keys, retaining the old values in the save without comparing them.

The isolated raw-key ordinary dock witness starts under Ctrl precision.
All three arms match through the sampled windup at tick 621. Releasing Ctrl
and continuing W evades the drop and finishes at tick 1289 with both riders.
Instead, 65 ticks of S then forward throttle accepts a genuine collision
with the observed drop at tick 718. Both crew stay aboard under Space;
releasing Space only once the real drop exists loses one rider at that
same impact tick. Matched release coordinates and the same native-collider
receipt distinguish the response to physical impact from a scripted zone.
Retry gives each arm newly instantiated native hull, gull and dropped body.

This is scripted ordinary-key evidence with the current Inlet Runner
and default helm, not hands-on or qualification of every boat or phase.

## Optional Cinder Sample job

Select **Cinder Ferry** at the ordinary dock and press **X**, choose **Cinder Sample**, or use the controller's advertised **LT** shortcut. The job uses the stock Inlet Runner and the original live gull. It changes neither the ranked course nor the selected dock hull.

Keep braced, and drive out of the falling drop's path as it commits. A real splash in the sea activates an amber sampler buoy at that location. Slow and brace alongside it; if the gull aims behind you, reverse back rather than staying on the throttle. The tethered buoy follows the waterline and drifts downhill with the local swell, stopping within 32 units of the actual splash. Aim for the amber float itself, not the original splash point, and only the real hull touching its receiver while wet, settled and moving at 105 units/s or less may collect the sample. Keep both crew and the sample through the ordinary home finish. An attempted braced hull interception may save both riders, but there is no water sample to recover. Missing the sample does not stop the crossing. Retry and Back keep their usual meanings.

Native DevRig raw-key witness: normal Cinder dock, same windup **621**, live drop **702**. Evading created an actual splash at **725**, near **x1240.90**. Matching it astern reached **−61.27** units/s, followed the float (up to **22.45** units from its anchor), sampled at **1279** at **61.15** units/s and delivered both crew at **1980**. Rushing on from the same splash brought both home at **1289** without the sample. The braced approach that met the collider at **718** brought both home at **1396**, but never showed a sample. The ranked save stayed byte-identical. Reproduce with `tests/inlet/test_cinder_sample.gd -- --isolated-cinder-sample` in a fresh user profile. The isolated native and Classic 640×360 runs passed 16/16 and 24/24 respectively. This is ordinary scripted input, not a human playtest.

### Alternate recovery: the bow net

Keep the original alongside/astern pickup by leaving the net stowed. To make a standoff catch instead, deploy the bow net with **E** or the controller's **top face (Y on Xbox)**. Get to the west of the amber float, turn your approach back toward home and creep bow-first, braced, until the mint ring closes. The hull must stay off the float: touching with the hull, breaking net contact, getting airborne, moving too fast or retracting the net resets the hold. The same action stows it for the original pickup. It is optional and has no effect in ranked Cinder, including on the controller's X/left-face throw.

The drawn hoop reaches 60 units forward of the actual scaled bow. Its contact follows the moving sea-level sampler, not its old splash coordinate. A sample requires 15 uninterrupted valid ticks of contact with the deployed net, native wet/settled support, bracing, forward or nearly stationary movement, and low absolute/relative speed. The net adds no hull thrust, stabilization or automatic steering.

From the ordinary Cinder dock, the matched native witness took the original live splash at tick 725, reversed to -60.56 units/s, then repositioned to the west and approached bow-first. Retracting during partial contact reset the progress. The second approach picked up at tick 1732 with the native hull receiver still clear, at 15.38 units/s (13.48 forward), and brought both crew HOME at tick 2452, unranked. Stowed alongside still picked up at tick 1279 and brought both home at 1980; the same rush missed at 1289, and the genuine braced hull hit at 718 still reached home at 1396 without a sample. The updated existing witness also covers top-face deploy/stow, retries, returning to the originally selected hull, and unchanged ranked save bytes. Scripted input on Godot 4.7 and Rapier; no human or physical-pad claim.