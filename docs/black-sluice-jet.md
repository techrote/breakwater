# Black Sluice: jet dive and recovery

Start **F9 Black Sluice** from the normal dock (Start on a pad). The rocket line is optional. The standard trim-under and call-the-lock alternatives still work. This is unranked; it changes neither the Rescue route nor the powered-dive rules outside Black Sluice.

- Approach the **mint** marker at precision speed while braced. Fire a normal jet there and release it. Keep both riders braced on the splashdown.
- At the low dive triangle, remove precision throttle and hold forward throttle with bow-down trim. After splashdown and once the jet has rearmed, fire a **downward** jet at the **amber** marker (**G+Shift**, or hold the top face button and use the jet shoulder on a pad).
- Hold the dive through the closed lock. Once the stern is clear and depth is returning, ease power and lift the bow. Bring both riders to the far dock. A shallow crossing may still deliver them but doesn't bank the stunt.

The badge means a real airborne hop, braced wet re-entry, separately ignited downward burn, complete hull-and-crew clearance of the closed door, and a stable return to the waterline. A touching or shallow crossing cannot award it. The same boat and crew remain in live physics throughout. The approach marks guide timing; they do not trigger thrust or change collision.

## DevRig replay

From the real dock using keyboard input, the early pair lit at ticks **140 / 207**, reached **0.58 s** airborne, crossed with **55** qualifying ticks and **14.47** minimum full-envelope clearance beneath the local surface, and brought both riders home at tick **1222** without door or bed contact. The later pair fired at **176 / 243**, reached **0.25 s** airborne, had **12.35** minimum clearance and brought both home at tick **1225**. The no-jet dive still clears normally without the badge. In the exploratory late input run, the crew still arrived but the hull only made a shallow crossing. Controller bindings use the existing Survey gesture; the drive evidence is keyboard, not hardware pad play.

Run `tests/inlet/test_black_sluice_jet.gd` with `--isolated-bow-sluice` in a disposable Godot user profile with no time records. The same harness can capture the launch, splashdown, second ignition, gate and resurfacing at normal game scale with `BREAKWATER_PROOF` set to an existing private output directory. Do not put player profiles or captures in Git.
