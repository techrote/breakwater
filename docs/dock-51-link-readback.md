# Dock 51: read the link

Dock 51 remains course 05 of the standard game. All three original carrier spawns, steering, forces, native bodies, wave progression, Rescue result and records are unchanged. The force tells are now backed by the carrier that is actually doing the pulling: **a dashed sight line means it is charging or searching; a solid tether with endpoints and a lock tone means the hull is actually being pulled**. If the beam never found a valid Rapier line, the field passes without a lock. A natural release cannot be confused with a successful salvage strike. Only real, accepted thrown-salvage contact causes a disabled notice or a cut-link notice; the latter is reserved for hits harvested while the link was still live.

- **No fire:** use W and hold Space through contact. The standard Inlet Runner succeeds without firing, even though it really takes three pulls. Brace reduces the actual force; it does not disable it.
- **Intervene:** left-click to throw at a carrier, allowing for the chunk’s arc and the moving target. A clean early hit prevents that particular carrier from pulling. If already caught, an accurate hit can cut a live tether, but a projectile that lands after natural release only disables the carrier. A click, a near miss, or a faulty trajectory does not count.
- **Experimental fast no-fire line:** the Rescue Runner’s tested W+Space route naturally passes the first two without a lock. In a separate stock Game replay, one brief Shift after the third carrier woke, but before its field caught the stern (hull x≈2390) passed all three with both riders, zero native contacts and zero shots. An earlier jet at x≈2300 got through the fields but lost a rider on landing. Six timings from x2372 through x2425 succeeded on the same driving policy; the window is sampled, not proven continuous. This is a scripted example, not a position displayed to the player or a guarantee across boats and wave phases.

There is no target snap, new trigger, weapon damage adjustment, hidden assistance or new scoring. The chart text, in-world beam, lock tone and short hit receipts all use existing physical state. Advice remains separate from the stock Helm, light/shader options and other courses or side jobs.

## Witnesses

Game starts were all ordinary dock departures, not practice/pose fixtures. Godot 4.7 / Rapier 0.35.2 through standard raw inputs in isolated Windows profiles. Aim prediction belongs only to the harness; in the game it is a normal mouse click freely aimed by the player.

| Inlet Runner line | HOME ticks | Riders | Physical comparison |
|---|---:|---:|---|
| W+Space, no throw | 1579 | 2/2 | Three tractor locks, 61 linked ticks total |
| Same W+Space, one early aimed throw | 1564 | 2/2 | Native carrier #0 hit at t250, before baseline lock t307; two locks, 45 linked ticks |
| W, no brace, no throw | 1500 | 1/2 | Three locks and a hard-landing loss; no time-record eligibility |
| W+Space, one late-impact throw | 1579 | 2/2 | Fired under first lock (t307), native impact t349 after normal release t323; DISABLED and never CUT |

An independent paired run under an easing/trim input policy reached HOME with both riders in both arms. Carrier #0 connected at t395 in both arms; aimed and deliberately mis-aimed clicks were sent at t396. The valid chunk physically touched the original carrier at t401, before harvest severed the tether at t402; the wrong aim left it active until natural release at t436. No contact was inferred from scoring or a scripted area. The integrated final-source regression separately repeated the active-cut control: first lock and shot t395, valid impact/release t401 versus a complete miss and natural release t436. Both HOME with two aboard at t2654 and t2680 respectively. The suite also confirms genuine release, avoided locks, and output isolation on another course.

Reproduce the stock-controlled comparisons using `Breakwater.ps1 -Verify`. No claim of human hands-on handling or completion of the campaign roadmap follows from this single course.
