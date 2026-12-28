# Outer Bar Trial

From the dock, press **Y** or click **Outer Bar Trial**. It opens Squall Line in a longer, heavier **Heavy Barge** and raises the same wave profile by 35%. Normal steering, reserve thrust, jet duration and recharge still apply. This is a separate unranked run; **R** retries and **Esc** restores your original dock selection. It is not a fourth ranked hull and does not update best times, splits, medals or campaign clearances.

The Barge has the workshop profile's 1.4x beam and 57.6 arcade mass vs Rescue Runner's 1.05 beam and 24 mass. The collision outline, support pads, seat spacing and pitch inertia follow the longer hull. Its higher reference draft and slower pitch response change timing; the stock anti-wheelie limit still applies. Expect to trim earlier than on the Rescue Runner, ease off on the approach to an awkward crest, and use **Space** before re-entry rather than after impact. Two independent physical riders are retained in this first prototype. More seats require a separate collision and scoring audit.

This is a test of size, mass, wave scale and control trade-offs, not a score multiplier. The saved game and included stock course selection remain unchanged. The renderer and contact solver share the same sampled sea; there is no visual-only amplitude effect or new water solver.

## Qualification

Godot 4.7 and Rapier 0.35.2 on DevRig, isolated profiles. The 46-check lifecycle test verifies actual dock entry, Retry, stock preference restoration, same surface wave amplitude, Lab isolation, and exact personal-best, split and clearance bytes across an intentionally injected fast HOME. That injected HOME is a scoring guard, not a gameplay result. Native driving measurements are recorded separately.

## Matched play evidence

All four arms use the native Crossing at ordinary spawn, Godot 4.7 / Rapier 0.35.2. No rocket, no thrown objects, no Lab controls. Both Heavy Barge arms use the same sea, hull and full throttle. The braced line trims toward level (small bow lift) instead of leaving the rudder neutral.

| Craft and input | Finish | Riders | Peak landing severity |
| --- | --- | --- | --- |
| Heavy Barge, Outer Bar, full throttle with brace and trim | Home at tick 2236 | 2/2 | 1.426 |
| Heavy Barge, Outer Bar, full throttle without brace or trim | Home at tick 2704 | 0/2 | 1.772 |
| Rescue Runner, same raised Outer Bar, 70% braced with trim | Home at tick 2297 | 0/2 | 1.645 |
| Rescue Runner, ordinary Squall Line, 70% braced with trim | Home at tick 1902 | 1/2 | 1.371 |

The lower 52/60/70% braced Heavy Barge lines timed out in alternate controls. Raw Ctrl+W+Space with no trim also timed out with one aboard. Throttle reduction alone is not the safe line; active trim and bracing are what worked in the scripted full-power line. This proves a bumpy successful recovery and a failed no-trim approach in the exact engine, not hands-on playfeel or real-time renderer pacing.

## Optional Soft Deck halfway split

On the two-crew Outer Bar Trial, hold both crew and keep the largest measured landing impact at or below 1.50 to the existing halfway marker. Brace and trim early. The live panel shows the worst impact so far, then locks the split's outcome. Keep driving after it: it does not finish a run or award medals. It does not apply to the four-crew trial or campaign.

The DevRig native replay uses the real game input path with synthetic controls and drives from the dock to halfway. Full throttle with brace and active trim reaches halfway with both crew at tick 1123 (peak 1.223); full throttle without brace or trim reaches halfway with neither at tick 1135 (peak 1.429). The result is the halfway split only, not an assertion of a full rescue or human play. Retry resets the split; exiting restores the dock and leaves ranked save bytes untouched.

## Outer Return: the second half

After the halfway split, the two-rider barge gets a sheltered lee followed by a steep travelling return set. Blue stakes mark the lee, amber warns to brace and trim, mint marks the way home. These are cues, not switches: the same sea height and velocity drive the drawing, buoyancy, and landings. The four-rider trial, ranked Squall Line, hull, record rules, and first-half Soft Deck split are unchanged.

Use the lee to settle the hull. Keep brace through the return set and correct the pitch early rather than just pointing straight ahead. The mint mark is not a promise of calm water or permission to boost immediately: one earlier jet near x3305 threw both riders. In the tested alternative, holding brace and waiting until x3600 before a short jet brought both back 0.93 s sooner than the no-jet finish. Treat that as one proven timing, not a universal safe window.

| Same dock and first half | Finish | Crew home | Peak landing severity |
| --- | --- | --- | --- |
| Full power, brace and trim, no jet | 39.85 s | 2/2 | 1.444 |
| Let go of brace and trim for the return set only | 39.53 s | 0/2 | 1.722 |
| Full brace, one jet near the harbor (x3600) | 38.92 s | 2/2 | 1.444 |

These are isolated DevRig Godot 4.7 / Rapier 0.35.2 runs from the ordinary dock via injected gamepad events, not hands-on drives. All had the same halfway clearance and both crew intact entering the return set. The uncontrolled arm's first loss was a hard landing at tick 1473; the finish clock by itself does not imply success. Retry and Back restored the challenge or original dock; ranked save bytes were unchanged. The portable witness is `tests/inlet/test_outer_return.gd -- --isolated-outer-return` with a fresh Godot profile.
## Live rescue after the return set

If one crew member is thrown from the two-rider barge after halfway, the same floating rider gets a mint strobe. Ease off, back up if the rider is astern, and let the hull settle into the water. Hold brace in reach while matching the rider's speed. The little meter fills as the sling secures; the meter then shows line strain. The rope pulls on both the rider and the hull. Cross home with the rider still in tow and one remaining on deck for **Sling Rescue**. Finishing crew-short without the rider in tow does not earn it. Four-crew, ranked Squall Line and other sling runs keep their existing rules.

A standard-input native DevRig run from the default dock hit the early return jet at x2570, rode the wave and took both crew home (34.13 s). Delaying that jet to x2610 gave a hard landing with one rider overboard (tick 1556). The second rider splashed at 1564 and the original vest was secured at 1591. It was still only 16.25 units from the cleat at home (44.62 s). These coordinates identify reproducible inputs, not a guaranteed boost window. The matched press-on-without-brace case sees the same early crossing and genuine landing loss but no sling return. Ranked save bytes stay unchanged.

Run `tests/inlet/test_outer_recover.gd -- --isolated-outer-return` with a fresh profile. It uses normal pad events, not a staged missing passenger, injected forces, or mocked results.

## Reading the return from the water

The tall ice-blue flag rises above the lee on the approach to the amber return buoy. It marks a launch reference, not an automatic jump or a guarantee. Downstream, short striped floats and amber water dashes show the landing stretch; they follow the same travelling wave surface as the hull, and do not act as ramps or collisions. Use the lower line to watch the water coming up to meet the bow.

If a rider falls, chevrons at the cleat point toward the actual vest, including when it goes astern beyond the camera. Amber means the closing speed is too high. The arc appears as the wet pickup comes into reach, and the undivided rope replaces the approach marks once the rider is secured. A more amber rope indicates rising load; ease down if it tightens. The marks do not change contact forces, brace, thrust, pickup distances or finish rules.
