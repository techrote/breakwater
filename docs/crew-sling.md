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
