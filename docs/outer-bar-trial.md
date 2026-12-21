# Outer Bar Trial

From the dock, press **Y** or click **Outer Bar Trial**. It opens Squall Line in a longer, heavier **Heavy Barge** and raises the same wave profile by 35%. Normal steering, reserve thrust, jet duration and recharge still apply. This is a separate unranked run; **R** retries and **Esc** restores your original dock selection. It is not a fourth ranked hull and does not update best times, splits, medals or campaign clearances.

The Barge has the workshop profile's 1.4x beam and 57.6 arcade mass vs Rescue Runner's 1.05 beam and 24 mass. The collision outline, support pads, seat spacing and pitch inertia follow the longer hull. Its higher reference draft and slower pitch response change timing; the stock anti-wheelie limit still applies. Expect to trim earlier than on the Rescue Runner, ease off on the approach to an awkward crest, and use **Space** before re-entry rather than after impact. Two independent physical riders are retained in this first prototype. More seats require a separate collision and scoring audit.

This is a test of size, mass, wave scale and control trade-offs, not a score multiplier. The saved game and included stock course selection remain unchanged. The renderer and contact solver share the same sampled sea; there is no visual-only amplitude effect or new water solver.

## Qualification

Godot 4.7 and Rapier 0.35.2 on DevRig, isolated profiles. The 46-check lifecycle test verifies actual dock entry, Retry, stock preference restoration, same surface wave amplitude, Lab isolation, and exact personal-best, split and clearance bytes across an intentionally injected fast HOME. That injected HOME is a scoring guard, not a gameplay result. Native driving measurements are recorded separately.
