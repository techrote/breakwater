# Fume Wing

At **Fume Bank** dock, **F8** or controller **View** opens Wing Run. The job uses the stock Inlet Runner, the ordinary Fume Bank sea and its real gulls. It starts from the dock and ends when the original race would bring you home. It does not write campaign results. Keyboard F4 still opens the older Fowl challenge.

- **Safe rescue:** hold throttle and brace. Take both crew home. You don't have to hit anything.
- **Stunt and rescue:** carry speed across the chop with brace off. Three white advance stakes give time to choose safe brace or the loose stunt line. The tall white marker points out the crest before the third gull; it is not a trigger. A real dry airborne bow hit changes the cue. Brace as soon as that happens, keep moving while the hull settles, and take both riders home. The blue ring marks the point to return to the safer line if you missed.
- A hit by itself doesn't bank the stunt. The landing needs at least twelve supported, upright, braced ticks and twelve cells of forward travel. The miss still lets you finish a safe rescue. A rough landing can cost a rider.
- **Optional jet exit:** after the first landing is banked, keep brace on and fire between the tall mint double diamond and the amber end bars. They mark the actual jet-credit window; a blue diamond indicates the jet is still unavailable. The jet must actually lift the boat, then you must settle another upright, supported landing and bring both crew home. No jet is needed for the normal stunt. Firing into the earlier chop can skip the gull or wreck the landing.
- **Sling rescue:** If a hard landing throws one intact rider, come off the throttle and use reverse to slow alongside their pulsing mint strobe. Wait for the vest to hit the water, brace while matching speed, then ease home without jerking the line. Your original rider stays on the physical tow line; nobody is teleported back into a seat. At the dock, come in slowly under brace and bring the actual vest between the two blue floats. Keep the line settled until the floats turn mint. A fast overshoot, lost vest or parted tow still counts as a miss; the ordinary tow-free rescue and rocket stunt stay on the stock finish.
- **R** or result **A** retries; **Esc** or result **B** returns to the same dock and restores your selected boat.

Scripted DevRig inputs from the actual dock verified the stock braced safe line (both home), the unbraced wave line (real hit at tick 806), bracing to bank the landing, and the same hit without bracing (both home but no stunt). Releasing brace late at the white approach failed with a hard landing and one missing rider; the buoy is a cue for the line, not a place to suddenly release brace. There is no new handling, rocket tuning, damage, HUD timing for ranked courses or record format. The test is ordinary injected controller/keyboard input, not human play or a physical pad result.

The optional exit also cleared in rendered DevRig Godot: bow contact tick 806, first landing 842, jet 991, second landing 1056, both crew HOME at 1402. The original wave-only line still cleared at 1528. No boat, rocket, sea, or hazard physics were changed.

The matched hard-landing lines at tick 965 end differently: driving past the rider still gives RESCUE MISSED; slowing, bracing near the strobe and towing the original vest gives SLING RESCUE. The scripted pad picked up the same vest at tick 1037 and brought it home with one seated rider, no parted line and no record (tick 1891 native headless, 1894 rendered). The safe and two-landing stunt lines retain their measured results.


### Berth the vest, not just the boat

The two blue floats mark a wet berth stretching across the original finish. Use
precision or ease off and, if needed, short reverse; hold brace with the tow
intact. The original vest must stay inside for twelve consecutive ticks while
the hull is supported by the water and both the hull and vest are moving slowly.
The result still waits for the hull to reach home. If the boat crosses early, it
can keep moving or back up to settle the vest; charging well beyond the berth
ends the attempt as a miss instead of stalling forever. No crew is spawned,
replaced, reseated or moved by the berth. Unassisted and rocket finishes with
both seated crew still use the ordinary finish.

Native DevRig replay (`tests/inlet/test_fume_wing.gd -- --isolated-fume-wing`):
the same hard landing released the rider at tick 965 and the original vest
reattached at 1037 in both arms. A slowed, braced approach completed custody
at 2001 (hull 30.42 and vest 32.21 px/s) and finished at 2077. With the same
vest still under tow, the fast arm reached the ordinary finish at 1951 but
did not qualify and overshot at 2056. The no-tow safe line, stock bow-hit
stunt and jet exit kept their native outcomes. These were scripted pad
inputs, not a claim of hands-on gameplay or input hardware validation.

## Separate Fume Net Relay

At the same **Fume Bank** dock, **X**, controller **LT**, or the Net Relay button opens this unranked job. **F8/View still opens Wing Run.** Ordinary **Enter/A** remains ranked Rescue. The relay uses the stock Inlet Runner and the original Fume swell, four physical gulls, native drops and home finish. Retry with **R** or result **A**; return to the same dock and selected hull with **Esc** or result **B**.

Keep braced and carry speed through the gull's commitment. When an actual drop splashes, throttle back and track the hot float, not its splash coordinate. **E** or the controller's top face deploys or retracts the net. It mounts at the end of the hull facing the float when deployed; if the float is behind you, approach slowly astern with the stern net. To switch ends, stow and redeploy. New floats refresh the side selection. Match the float's motion and wait for the 15-tick contact ring. No pickup can be earned if the native hull touches the float: the hot float ruptures and a subsequent gull can supply a fresh one. The longer tether and current make Fume's floats less stationary than Cinder's. Going on to the dock without both samples is still a viable crew rescue, not a relay delivery.

The matching native dock witness kept both crew aboard in both lines. The net line recovered actual gulls 0 and 3 at ticks 918 and 3814, after the middle two floats ruptured, and delivered both crew and samples at tick 4216. The alongside control instead put the hull into the first float without the net, ruptured it, left the three later floats astern and still brought both crew home at 2326, with zero samples. Default hull physics, ranked bytes, retry and Wing Run stayed unchanged. These are scripted ordinary-input cases, not human or physical-controller qualification. Reproduce with `tests/inlet/test_fume_net_relay.gd -- --isolated-fume-net` using a fresh save at fixed 60 Hz.
