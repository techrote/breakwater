# Fume Wing

At **Fume Bank** dock, **F8** or controller **View** opens Wing Run. The job uses the stock Inlet Runner, the ordinary Fume Bank sea and its real gulls. It starts from the dock and ends when the original race would bring you home. It does not write campaign results. Keyboard F4 still opens the older Fowl challenge.

- **Safe rescue:** hold throttle and brace. Take both crew home. You don't have to hit anything.
- **Stunt and rescue:** carry speed across the chop with brace off. Three white advance stakes give time to choose safe brace or the loose stunt line. The tall white marker points out the crest before the third gull; it is not a trigger. A real dry airborne bow hit changes the cue. Brace as soon as that happens, keep moving while the hull settles, and take both riders home. The blue ring marks the point to return to the safer line if you missed.
- A hit by itself doesn't bank the stunt. The landing needs at least twelve supported, upright, braced ticks and twelve cells of forward travel. The miss still lets you finish a safe rescue. A rough landing can cost a rider.
- **Optional jet exit:** after the first landing is banked, keep brace on and fire between the tall mint double diamond and the amber end bars. They mark the actual jet-credit window; a blue diamond indicates the jet is still unavailable. The jet must actually lift the boat, then you must settle another upright, supported landing and bring both crew home. No jet is needed for the normal stunt. Firing into the earlier chop can skip the gull or wreck the landing.
- **R** or result **A** retries; **Esc** or result **B** returns to the same dock and restores your selected boat.

Scripted DevRig inputs from the actual dock verified the stock braced safe line (both home), the unbraced wave line (real hit at tick 806), bracing to bank the landing, and the same hit without bracing (both home but no stunt). Releasing brace late at the white approach failed with a hard landing and one missing rider; the buoy is a cue for the line, not a place to suddenly release brace. There is no new handling, rocket tuning, damage, HUD timing for ranked courses or record format. The test is ordinary injected controller/keyboard input, not human play or a physical pad result.

The optional exit also cleared in rendered DevRig Godot: bow contact tick 806, first landing 842, jet 991, second landing 1056, both crew HOME at 1402. The original wave-only line still cleared at 1528. No boat, rocket, sea, or hazard physics were changed.
