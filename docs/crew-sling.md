# Still Reach: Crew Sling

At the **Still Reach** dock, press **V** or click **Crew Sling / Unranked**. The drill uses the stock Rescue Runner. One of its two robots starts floating under a mint marker; the other is strapped in normally. This is staged at launch, not a scripted fall under way.

Ease up to the marker with the hull in the water and hold **Brace**. The small meter fills while the rescue cleat is close to the vest and their relative motion is low. Once secured, the mint sling visibly takes the rider's weight. The line pulls the original floating body and puts the opposite load on the hull. Ease home without stretching it to breaking point. The rider is never counted as seated. Overshooting an intact rider can be corrected by backing up. If the boat damages the rider beyond recovery, retry rather than treating detached parts as a pickup.

Enter retries the drill from a fresh launch; Tab returns to the previous berth and hull. No leaderboard time, medals, or campaign standing are awarded.

## Focused verification

Run `tests/inlet/test_crew_sling.gd` using a disposable Godot user profile and `-- --isolated-crew-sling`. Godot 4.7/Rapier 0.35.2 in rendered Compatibility on a GTX 1650 Super (real game input events; synthetic pad axes):

- A braced, eased approach attached the original vest at tick 244 and got it home at tick 1047 (17.45 s), with one passenger seated and one in the sling. The line held after the finish until the result card appeared.
- Continuous full trigger reached real pickup range but was too fast to hold there. It got the boat home at tick 717 (11.95 s) without credit for the missed rider.
- Retry restored the initial floating setup; returning to the dock restored the original selection and a full crew. The disposable ranked record fixture was byte-identical.

This does not replace standard Rescue or change stock hull or landing behavior.

## Stern Sling: back up and recover

In the ordinary Crew Sling drill, press **N** before moving, or use **D-pad Right**. The result card also switches between the original bow job and the new Stern Drill. Retry keeps whichever drill you selected, while leaving the dock resets the selection. No extra campaign course or record category is created.

In the Stern Drill the floating vest starts behind the boat, outside the pickup circle. Hold Brace and back up *gently* (left trigger for analogue reverse). Follow the actual stern cleat and the approach chevrons until the pickup meter fills. Then ease forwards, keeping the sling under light tension. The anchor is fixed astern for the whole run; the elastic sling pulls the original vest and puts opposite force on the boat at the stern instead of the bow. A fast forward departure leaves the rider behind. Neither the existing bow drill nor the live overboard recoveries use the new stern cleat.

Native CPU/headless DevRig witness in a new profile (Godot 4.7 / Rapier2D 0.35.2), `tests/inlet/test_crew_sling_stern.gd -- --isolated-crew-sling-stern`: **14/14** checks. Synthetic normal pad input reversed into physical range and braced the original vest at tick **118**, hull vx **-8.48**, gap **27.88** pixels. A light forward trigger kept the actual sling attached and got the same intact vest and one seated passenger home at tick **1880** (31.33 s). The forward-only negative hit home at **746** with no pickup and no credit. Keyboard and pad selection, active-run N rejection, retry, dock restoration, and byte-identical ranked record fixture passed. No existing route was replayed; no GPU, rendered screenshot or human gamepad qualification is claimed.

WIP journal, 2027-01-01 02:50: first explored passing the original bow-side vest then reversing. Full throttle genuinely broke it; slow throttle pushed it ahead without passing. Rather than relax collision or fake success, authored an explicit astern-start drill. A short cleat still put the vest in the hull envelope on reverse; a transom-length cleat, farther initial rider, and gentle tow gave a real catch and home witness without changing collision or line limits. The final default bow setup and live recovery use the original cleat. The failed probes are not release evidence.
