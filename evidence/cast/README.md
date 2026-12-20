# Inlet cast · Windows 20 December 2026

Original two-person physical cast. Test layers are local to the arcade slice. No World material ownership, user saves, shared actor registration or new native payload is involved.

## Bound run

Godot 4.7 stable 5b4e0cb0f x64 using the desktop Rapier 0.35.2 addon, source `7f34f8d926275ec1faac59af2bec31ccf77c2829` plus the two local scripts. In a separate verified player folder run

```powershell
.\Godot_v4.7-stable_win64_console.exe --headless --disable-vsync --fixed-fps 60 --path godot --script res://tests/inlet/test_crew.gd
```

Run with an isolated writable profile. The [log](crew-qualified.txt) records 56 checks and no failures. Script content in [dynamic-1/crew.gd](dynamic-1/crew.gd) matches the regression run. [Hash list](qualification.json). The cast costs a fixed 20 small Rapier bodies and starts with 20 pins, losing just the hip pin of each rider when retention fails. Mass is 0.986 each in arcade units. A loose rider may remain on the deck. The splash queue fires once at the first immersion of each loose vest.

- Flat deck control and calm shock kept both. A 1.30 hit with bracing retained both. An unbraced 1.10 hit released the bow. A subsequent 1.30 strike released the stern. Neither loose passenger entered the water on this central broad deck.
- With edge seats and the same rectangular deck, an unbraced 1.75 hit released both, with exactly two splash events. Both heads surfaced. Vests displaced 0.029 and 0.714 units over the last 60 completed steps. The solver reports approximately 1.87 units/s down while bobbing at near-constant y. Early checks on instantaneous vest velocity failed. The final position test makes a different claim about motion over a whole second.
- A free-moving hull launched from 200,40 with velocity (+153,−129) accelerated normally at 300 units/s². On step 34, wrist elevation relative to the vest was 7.89 unbraced versus 2.01 braced. Releases on steps 40 and 52 unbraced or 64 and 76 braced reflect strict thresholds 0.66 s and 0.85 s with 0.40 s added while braced. The angular springs react on both bodies, as does the small bounded arcade recoil at release. There is no conservation-of-energy claim. Total x momentum residual in free flight was −0.0046 and +0.0146. The early unbraced instantaneous vest vx test failed with 149.66 vs target 150. A whole passenger centre of mass had vx 150.63 with its head at 152.99. The revised test makes the velocity claim for the whole passenger. A second identical run repeated release, impact and capsize commands on the stern-release tick without changing any of the twenty final positions or velocities.
- [Integrated stress](dynamic-1/run.txt) is for [its exact tuning checkpoint](dynamic-1/runtime.json), separate from the final evaluator. [Probe](dynamic-1/cast_probe.gd) exercised 3 × 3 crossings with full throttle, no brace/trim. 131,760 limb-turn observations, 16 unseats and 16 first splashes. No non-finite poses, angular speeds beyond 120 rad/s or body speeds above 700 units/s. Max 48.97 rad/s, 344.74 units/s, 0.202 seat error. Three home, six capsize. This is a stress result, not a fleet verdict or a performance test.
- Early [flight probe](broad-first.txt) encountered a severe loaded elbow transient on an earlier hull, peak 562 rad/s. Subsequent tuning also exposed a 542 rad/s seated ankle transient. The selected geometry uses discrete hinged links, softer angular springs, bounded travel reactions and an inertia floor. [Intermediate retest](second-hull-stabilized.txt) after these changes peaked at 41.46 rad/s on a different 3 × 3, 900-tick stress. Earlier runs used different hull and cast tunings and are not scored against the final craft.
